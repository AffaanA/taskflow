import assert from 'node:assert/strict';
import { after, beforeEach, describe, it } from 'node:test';
import request from 'supertest';
import { createApp } from '../src/app';
import { pool } from '../src/db';
import { registerAndLogin, resetDatabase } from './helpers';

const app = createApp();

beforeEach(resetDatabase);
after(async () => {
  await pool.end();
});

describe('projects and tasks', () => {
  it('creates and lists projects', async () => {
    const token = await registerAndLogin(app, 'owner@example.com');
    const auth = { Authorization: `Bearer ${token}` };

    const created = await request(app).post('/projects').set(auth).send({ name: 'Portfolio' });
    assert.equal(created.status, 201);

    const list = await request(app).get('/projects').set(auth);
    assert.equal(list.status, 200);
    assert.equal(list.body.length, 1);
  });

  it('creates and updates a task', async () => {
    const token = await registerAndLogin(app, 'owner@example.com');
    const auth = { Authorization: `Bearer ${token}` };
    const project = await request(app).post('/projects').set(auth).send({ name: 'Portfolio' });

    const task = await request(app)
      .post(`/projects/${project.body.id}/tasks`)
      .set(auth)
      .send({ title: 'Write Dockerfile' });
    assert.equal(task.status, 201);
    assert.equal(task.body.status, 'todo');

    const updated = await request(app)
      .patch(`/tasks/${task.body.id}`)
      .set(auth)
      .send({ status: 'done' });
    assert.equal(updated.status, 200);
    assert.equal(updated.body.status, 'done');
  });

  it("prevents users from accessing other users' data (IDOR)", async () => {
    const ownerToken = await registerAndLogin(app, 'owner@example.com');
    const attackerToken = await registerAndLogin(app, 'attacker@example.com');
    const project = await request(app)
      .post('/projects')
      .set('Authorization', `Bearer ${ownerToken}`)
      .send({ name: 'Secret project' });

    const res = await request(app)
      .get(`/projects/${project.body.id}`)
      .set('Authorization', `Bearer ${attackerToken}`);
    assert.equal(res.status, 404);
  });

  it('rejects invalid ids', async () => {
    const token = await registerAndLogin(app, 'owner@example.com');
    const res = await request(app)
      .get('/projects/not-a-uuid')
      .set('Authorization', `Bearer ${token}`);
    assert.equal(res.status, 400);
  });

  it('requires authentication', async () => {
    const res = await request(app).get('/projects');
    assert.equal(res.status, 401);
  });
});
