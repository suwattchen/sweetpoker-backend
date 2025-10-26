#!/usr/bin/env bash
set -euo pipefail

# Run from project root (will create files/dirs as needed)
ROOT="$(pwd)"
echo "Generating SweetPoker backend files in: $ROOT"

# Create directories
mkdir -p src src/routes src/utils db

# docker-compose.yml
cat > docker-compose.yml <<'YAML'
version: '3.8'
services:
  db:
    image: postgres:15
    environment:
      POSTGRES_USER: sweetpoker
      POSTGRES_PASSWORD: secretdb
      POSTGRES_DB: sweetpoker
    ports:
      - "5433:5432"
    volumes:
      - ./db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro
      - pgdata:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U sweetpoker"]
      interval: 5s
      timeout: 5s
      retries: 5

  backend:
    build:
      context: .
      dockerfile: Dockerfile
    env_file:
      - .env
    ports:
      - "3500:3500"
    depends_on:
      db:
        condition: service_healthy
    volumes:
      - ./:/usr/src/app
    command: ["node", "src/index.js"]

volumes:
  pgdata:
YAML

# Dockerfile
cat > Dockerfile <<'DOCK'
FROM node:20-alpine

WORKDIR /usr/src/app

COPY package.json package-lock.json* ./

RUN npm install --production || true

COPY . .

EXPOSE 3500

CMD ["node", "src/index.js"]
DOCK

# .dockerignore
cat > .dockerignore <<'D'
node_modules
npm-debug.log
.git
.env
D

# package.json
cat > package.json <<'JSON'
{
  "name": "sweetpoker-backend",
  "version": "0.1.0",
  "description": "SweetPoker prototype backend (Express + Socket.io + Postgres)",
  "main": "src/index.js",
  "scripts": {
    "start": "node src/index.js"
  },
  "dependencies": {
    "cors": "^2.8.5",
    "dotenv": "^16.1.4",
    "express": "^4.18.2",
    "pg": "^8.11.0",
    "socket.io": "^4.8.1"
  }
}
JSON

# .env.example
cat > .env.example <<'ENV'
# Backend
PORT=3500
# Postgres (container uses internal 5432; host maps to 5433)
DATABASE_HOST=db
DATABASE_PORT=5432
DATABASE_USER=sweetpoker
DATABASE_PASSWORD=secretdb
DATABASE_NAME=sweetpoker

# Optional: log level
LOG_LEVEL=info
ENV

# .gitignore
cat > .gitignore <<'G'
node_modules
.env
.env.local
npm-debug.log
dist
G

# src/index.js
cat > src/index.js <<'JS'
const express = require('express');
const http = require('http');
const cors = require('cors');
const dotenv = require('dotenv');
const { Server } = require('socket.io');
const apiRoutes = require('./routes/api');
const { initSocket } = require('./socket');
const logger = require('./utils/logger');

dotenv.config();

const PORT = process.env.PORT || 3500;

const app = express();
app.use(cors());
app.use(express.json());

app.use('/api', apiRoutes);

// basic health
app.get('/health', (req, res) => res.json({ ok: true }));

const server = http.createServer(app);
const io = new Server(server, {
  cors: { origin: '*' }
});

// attach io on app so routes can access it if needed
app.set('io', io);

initSocket(io, app);

server.listen(PORT, () => {
  logger.info(`Backend listening on port ${PORT}`);
});
JS

# src/db.js
cat > src/db.js <<'JS'
const { Pool } = require('pg');
const dotenv = require('dotenv');
dotenv.config();

const pool = new Pool({
  host: process.env.DATABASE_HOST || 'db',
  port: parseInt(process.env.DATABASE_PORT || '5432', 10),
  user: process.env.DATABASE_USER || 'sweetpoker',
  password: process.env.DATABASE_PASSWORD || 'secretdb',
  database: process.env.DATABASE_NAME || 'sweetpoker'
});

async function query(text, params) {
  const res = await pool.query(text, params);
  return res;
}

module.exports = {
  query,
  pool
};
JS

# src/routes/api.js
cat > src/routes/api.js <<'JS'
const express = require('express');
const router = express.Router();
const db = require('../db');

// GET /api/lobby/:player_id
router.get('/lobby/:player_id', async (req, res) => {
  try {
    const playerId = req.params.player_id;
    const { rows } = await db.query('SELECT id, name, bankroll, level, xp FROM players WHERE id = $1', [playerId]);
    if (rows.length === 0) return res.status(404).json({ error: 'player not found' });
    return res.json(rows[0]);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'internal error' });
  }
});

// GET /api/rooms
router.get('/rooms', async (req, res) => {
  try {
    const { rows } = await db.query(`
      SELECT r.id, r.name, r.min_bankroll,
        COALESCE((SELECT COUNT(*) FROM room_players rp WHERE rp.room_id = r.id), 0) AS players_count
      FROM rooms r
      ORDER BY r.id
    `);
    return res.json(rows);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'internal error' });
  }
});

// GET /api/tasks/:player_id
router.get('/tasks/:player_id', async (req, res) => {
  try {
    const playerId = req.params.player_id;
    const { rows } = await db.query(
      'SELECT id, player_id, title, description, category, progress FROM tasks WHERE player_id = $1 ORDER BY id',
      [playerId]
    );
    return res.json(rows);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'internal error' });
  }
});

// GET /api/leaderboard?range=24h
router.get('/leaderboard', async (req, res) => {
  try {
    const range = req.query.range || '24h';
    // For prototype we'll ignore range semantics and return top 10 by score
    const { rows } = await db.query('SELECT player_id as id, name, score FROM leaderboard ORDER BY score DESC LIMIT 10');
    return res.json(rows);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'internal error' });
  }
});

// Optional helper: trigger hand end for testing
router.post('/tables/:tableId/hand_end', async (req, res) => {
  try {
    const tableId = req.params.tableId;
    const io = req.app.get('io');
    if (io) {
      const payload = { tableId, endedAt: new Date().toISOString(), summary: { msg: 'hand ended (manual)' } };
      io.to(`table:${tableId}`).emit('table:handEnd', payload);
    }
    return res.json({ ok: true });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'internal error' });
  }
});

module.exports = router;
JS

# src/socket.js
cat > src/socket.js <<'JS'
const db = require('./db');
const logger = require('./utils/logger');

const tableStates = {}; // in-memory demo state keyed by tableId

function initSocket(io, app) {
  io.on('connection', (socket) => {
    logger.info(`socket connected: ${socket.id}`);

    socket.on('table:join', async (payload = {}) => {
      try {
        const { tableId, playerId } = payload;
        if (!tableId || !playerId) {
          socket.emit('error', { message: 'tableId and playerId required' });
          return;
        }
        const roomName = `table:${tableId}`;
        socket.join(roomName);
        logger.info(`socket ${socket.id} joined ${roomName}`);

        if (!tableStates[tableId]) {
          tableStates[tableId] = {
            id: tableId,
            players: [],
            pot: 0,
            step: 'waiting'
          };
        }

        if (!tableStates[tableId].players.find(p => p.id === playerId)) {
          const r = await db.query('SELECT id, name, bankroll FROM players WHERE id = $1', [playerId]);
          const player = r.rows[0] || { id: playerId, name: playerId, bankroll: 0 };
          tableStates[tableId].players.push({ id: player.id, name: player.name, bankroll: player.bankroll });
        }

        io.to(roomName).emit('table:state', tableStates[tableId]);
      } catch (err) {
        logger.error('table:join error', err);
        socket.emit('error', { message: 'internal server error' });
      }
    });

    socket.on('table:state', (payload = {}) => {
      const { tableId } = payload;
      if (!tableId) return;
      const state = tableStates[tableId] || { id: tableId, players: [], pot: 0 };
      socket.emit('table:state', state);
    });

    socket.on('table:handEnd', (payload = {}) => {
      const { tableId, summary } = payload;
      if (!tableId) return;
      const roomName = `table:${tableId}`;
      const handSummary = {
        tableId,
        endedAt: new Date().toISOString(),
        summary: summary || { note: 'manual hand end' }
      };
      io.to(roomName).emit('table:handEnd', handSummary);
    });

    socket.on('disconnect', (reason) => {
      logger.info(`socket disconnected: ${socket.id} (${reason})`);
    });
  });
}

module.exports = { initSocket };
JS

# src/utils/logger.js
cat > src/utils/logger.js <<'JS'
const LEVEL = process.env.LOG_LEVEL || 'info';
function info(...args) {
  if (['info', 'debug'].includes(LEVEL)) console.log('[INFO]', ...args);
}
function debug(...args) {
  if (LEVEL === 'debug') console.log('[DEBUG]', ...args);
}
function error(...args) {
  console.error('[ERROR]', ...args);
}
module.exports = { info, debug, error };
JS

# db/init.sql
cat > db/init.sql <<'SQL'
-- init.sql: create tables and seed sample data

DROP TABLE IF EXISTS room_players;
DROP TABLE IF EXISTS tasks;
DROP TABLE IF EXISTS leaderboard;
DROP TABLE IF EXISTS rooms;
DROP TABLE IF EXISTS players;
DROP TABLE IF EXISTS tables;

CREATE TABLE players (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  bankroll NUMERIC DEFAULT 0,
  level INTEGER DEFAULT 1,
  xp INTEGER DEFAULT 0
);

CREATE TABLE rooms (
  id SERIAL PRIMARY KEY,
  name TEXT NOT NULL,
  min_bankroll NUMERIC DEFAULT 0
);

CREATE TABLE room_players (
  room_id INTEGER REFERENCES rooms(id) ON DELETE CASCADE,
  player_id TEXT REFERENCES players(id) ON DELETE CASCADE,
  joined_at TIMESTAMP DEFAULT NOW(),
  PRIMARY KEY (room_id, player_id)
);

CREATE TABLE tasks (
  id SERIAL PRIMARY KEY,
  player_id TEXT REFERENCES players(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  category TEXT,
  progress TEXT
);

CREATE TABLE leaderboard (
  id SERIAL PRIMARY KEY,
  player_id TEXT REFERENCES players(id) ON DELETE CASCADE,
  name TEXT,
  score BIGINT DEFAULT 0,
  recorded_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE tables (
  id TEXT PRIMARY KEY,
  metadata JSONB DEFAULT '{}'
);

INSERT INTO players (id, name, bankroll, level, xp) VALUES
('player_demo_1', 'Demo Player', 100.0, 5, 1200),
('player_demo_2', 'Second Player', 50.0, 2, 300),
('player_demo_3', 'High Roller', 10000.0, 20, 50000);

INSERT INTO rooms (name, min_bankroll) VALUES
('Beginners', 10.0),
('Casual', 50.0),
('High Rollers', 1000.0);

INSERT INTO room_players (room_id, player_id) VALUES
(1, 'player_demo_1'),
(2, 'player_demo_2');

INSERT INTO tasks (player_id, title, description, category, progress) VALUES
('player_demo_1', 'Complete Tutorial', 'Finish the basic poker tutorial', 'Tutorial', '0/1'),
('player_demo_1', 'Win 3 Quick Matches', 'Win three quick play matches', 'Daily', '1/3'),
('player_demo_2', 'Deposit Chips', 'Add bankroll to your account', 'Onboarding', '0/1');

INSERT INTO leaderboard (player_id, name, score) VALUES
('player_demo_3', 'High Roller', 500000),
('player_demo_1', 'Demo Player', 1200),
('player_demo_2', 'Second Player', 300);

INSERT INTO tables (id, metadata) VALUES
('table_demo_1', '{"name":"Demo Table 1"}')
ON CONFLICT (id) DO NOTHING;
SQL

# README.md
cat > README.md <<'MD'
````markdown
# SweetPoker Backend (prototype)

Node.js + Express + Socket.io + Postgres prototype for SweetPoker.

Features
- REST endpoints:
  - GET /api/lobby/:player_id
  - GET /api/rooms
  - GET /api/tasks/:player_id
  - GET /api/leaderboard?range=24h
- Socket.io events:
  - Client -> Server: `table:join`  (payload: { tableId, playerId })
  - Server -> Clients: `table:state` (payload: state), `table:handEnd` (payload: summary)
- Postgres DB with seed data for:
  - players (including `player_demo_1`)
  - rooms
  - tasks
  - leaderboard
- docker-compose to run backend and Postgres:
  - Backend exposed on host port 3500
  - Postgres exposed on host port 5433

Quick start (Docker)
1. Ensure files are present and copy `.env.example` -> `.env` if you want to change defaults:
   cp .env.example .env

2. Start services:
   docker-compose up -d

3. Check backend logs:
   docker-compose logs -f backend

Default connection info
- Backend: http://localhost:3500
- Postgres: host=localhost port=5433 user=sweetpoker password=secretdb dbname=sweetpoker

Testing the endpoints
- Lobby:
  curl http://localhost:3500/api/lobby/player_demo_1

- Rooms:
  curl http://localhost:3500/api/rooms

- Tasks:
  curl http://localhost:3500/api/tasks/player_demo_1

- Leaderboard:
  curl "http://localhost:3500/api/leaderboard?range=24h"

Testing Socket.io (simple)
- Example Node.js quick test (requires socket.io-client):
```js
// save as test-socket.js
const { io } = require('socket.io-client');
const socket = io('http://localhost:3500');

socket.on('connect', () => {
  console.log('connected', socket.id);
  socket.emit('table:join', { tableId: 'table_demo_1', playerId: 'player_demo_1' });
});

socket.on('table:state', (s) => {
  console.log('table:state', s);
});

socket.on('table:handEnd', (h) => {
  console.log('table:handEnd', h);
});