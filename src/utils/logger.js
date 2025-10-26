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
