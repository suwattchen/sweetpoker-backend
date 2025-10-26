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
