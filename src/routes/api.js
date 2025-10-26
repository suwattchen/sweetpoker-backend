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
