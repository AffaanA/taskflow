import { existsSync } from 'node:fs';

// Locally, read TEST_DATABASE_URL from app/.env. In CI it comes from the pipeline.
if (existsSync('.env')) {
  process.loadEnvFile('.env');
}

process.env.NODE_ENV = 'test';
process.env.LOG_LEVEL = 'fatal';
process.env.JWT_SECRET = 'test-only-secret-never-used-outside-tests'; // gitleaks:allow

// Safety: tests ONLY ever use the test database. If TEST_DATABASE_URL is
// missing, DATABASE_URL becomes empty and the app refuses to start,
// so tests can never wipe your development database by accident.
process.env.DATABASE_URL = process.env.TEST_DATABASE_URL ?? '';
