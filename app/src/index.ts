import { createApp } from './app';
import { config } from './config';
import { logger } from './logger';
import { pool } from './db';

const app = createApp();

const server = app.listen(config.PORT, () => {
  logger.info({ port: config.PORT }, 'taskflow API listening');
});

function shutdown(signal: string) {
  logger.info({ signal }, 'Shutdown signal received, closing server');

  // Stop accepting new connections; finish in-flight requests
  server.close(async (err) => {
    if (err) {
      logger.error({ err }, 'Error during shutdown');
      process.exit(1);
    }
    await pool.end();
    logger.info('Server and database connections closed cleanly');
    process.exit(0);
  });

  // Safety net: force exit if requests hang
  setTimeout(() => {
    logger.error('Forced shutdown after timeout');
    process.exit(1);
  }, 10_000).unref();
}

process.on('SIGTERM', () => shutdown('SIGTERM')); // sent by Docker / Kubernetes
process.on('SIGINT', () => shutdown('SIGINT')); // Ctrl+C
