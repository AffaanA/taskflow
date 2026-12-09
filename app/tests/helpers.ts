import request from 'supertest';
import type { Express } from 'express';
import { pool } from '../src/db';

// Wipe all data so every test starts from a clean, predictable state
export async function resetDatabase() {
  await pool.query('TRUNCATE users, projects, tasks CASCADE');
}

export async function registerAndLogin(app: Express, email: string, password = 'TestPass123') {
  await request(app).post('/auth/register').send({ email, password }).expect(201);
  const res = await request(app).post('/auth/login').send({ email, password }).expect(200);
  return res.body.accessToken as string;
}
