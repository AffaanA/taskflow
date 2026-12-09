import assert from 'node:assert/strict';
import { after, beforeEach, describe, it } from 'node:test';
import request from 'supertest';
import { createApp } from '../src/app';
import { pool } from '../src/db';
import { resetDatabase } from './helpers';

const app = createApp();
const user = { email: 'test@example.com', password: 'TestPass123' };

beforeEach(resetDatabase);
after(async () => {
  await pool.end();
});

describe('authentication', () => {
  it('registers a new user', async () => {
    const res = await request(app).post('/auth/register').send(user);
    assert.equal(res.status, 201);
    assert.equal(res.body.email, user.email);
    assert.equal(res.body.password_hash, undefined); // never leak the hash
  });

  it('rejects a duplicate email', async () => {
    await request(app).post('/auth/register').send(user);
    const res = await request(app).post('/auth/register').send(user);
    assert.equal(res.status, 409);
  });

  it('rejects invalid input', async () => {
    const res = await request(app)
      .post('/auth/register')
      .send({ email: 'not-an-email', password: '123' });
    assert.equal(res.status, 400);
  });

  it('logs in and returns a token', async () => {
    await request(app).post('/auth/register').send(user);
    const res = await request(app).post('/auth/login').send(user);
    assert.equal(res.status, 200);
    assert.equal(typeof res.body.accessToken, 'string');
  });

  it('rejects a wrong password', async () => {
    await request(app).post('/auth/register').send(user);
    const res = await request(app)
      .post('/auth/login')
      .send({ ...user, password: 'WrongPass123' });
    assert.equal(res.status, 401);
  });

  it('protects /auth/me', async () => {
    await request(app).post('/auth/register').send(user);
    const login = await request(app).post('/auth/login').send(user);

    const withToken = await request(app)
      .get('/auth/me')
      .set('Authorization', `Bearer ${login.body.accessToken}`);
    assert.equal(withToken.status, 200);

    const withoutToken = await request(app).get('/auth/me');
    assert.equal(withoutToken.status, 401);
  });
});
