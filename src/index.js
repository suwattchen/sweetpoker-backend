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
