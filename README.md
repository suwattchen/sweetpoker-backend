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
