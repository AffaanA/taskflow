import assert from 'node:assert/strict';
import { after, describe, it } from 'node:test';
import request from 'supertest';
import { createApp } from '../src/app';
import { pool } from '../src/db';

const app = createApp();

after(async () => {
  await pool.end();
});

describe('health and operational endpoints', () => {
  it('GET /health returns 200', async () => {
    const res = await request(app).get('/health');
    assert.equal(res.status, 200);
    assert.deepEqual(res.body, { status: 'ok', version: '2' });
  });

  it('GET /ready returns 200 when the database is reachable', async () => {
    const res = await request(app).get('/ready');
    assert.equal(res.status, 200);
    assert.equal(res.body.database, 'up');
  });

  it('returns 404 with a request id for unknown routes', async () => {
    const res = await request(app).get('/does-not-exist');
    assert.equal(res.status, 404);
    assert.ok(res.headers['x-request-id']);
  });

  it('reuses an incoming x-request-id for tracing', async () => {
    const res = await request(app).get('/health').set('x-request-id', 'trace-123');
    assert.equal(res.headers['x-request-id'], 'trace-123');
  });
});
