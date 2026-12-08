import pino from 'pino';
import { config } from './config';

export const logger = pino({
  level: config.LOG_LEVEL,
  base: { service: 'taskflow-api', env: config.NODE_ENV },
  // Never write credentials into logs
  redact: ['req.headers.authorization', 'req.headers.cookie'],
});
