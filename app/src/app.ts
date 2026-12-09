import express, { type NextFunction, type Request, type Response } from 'express';
import { randomUUID } from 'node:crypto';
import { pinoHttp } from 'pino-http';
import { logger } from './logger';
import { isDatabaseReady } from './db';
import { authRouter } from './auth/routes';
import { projectsRouter, tasksRouter } from './projects/routes';

export function createApp() {
  const app = express();

  app.disable('x-powered-by'); // don't advertise the framework to attackers
  app.use(express.json({ limit: '100kb' }));

  // Request logging with a request ID on every request
  app.use(
    pinoHttp({
      logger,
      genReqId: (req, res) => {
        const incoming = req.headers['x-request-id'];
        const id = typeof incoming === 'string' && incoming ? incoming : randomUUID();
        res.setHeader('x-request-id', id);
        return id;
      },
      // Health checks run every few seconds; don't flood the logs
      autoLogging: { ignore: (req) => req.url === '/health' || req.url === '/ready' },
    }),
  );

  // Liveness: is the process alive? (Kubernetes restarts the container if this fails)
  app.get('/health', (_req, res) => {
    res.status(200).json({ status: 'ok' });
  });

  // Readiness: can it serve traffic? Not ready if the database is unreachable.
  app.get('/ready', async (_req, res) => {
    if (await isDatabaseReady()) {
      res.status(200).json({ status: 'ready', database: 'up' });
    } else {
      res.status(503).json({ status: 'not ready', database: 'down' });
    }
  });
  app.use('/auth', authRouter);
  app.use('/auth', authRouter);
  app.use('/projects', projectsRouter);
  app.use('/tasks', tasksRouter);
  // 404 for unknown routes
  app.use((_req, res) => {
    res.status(404).json({ error: 'Not Found' });
  });

  // Central error handler: log the details, never leak them to the user
  // eslint-disable-next-line @typescript-eslint/no-unused-vars
  app.use((err: Error, req: Request, res: Response, _next: NextFunction) => {
    req.log.error({ err }, 'Unhandled error');
    res.status(500).json({ error: 'Internal Server Error' });
  });

  return app;
}
