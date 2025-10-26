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
