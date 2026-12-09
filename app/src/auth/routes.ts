import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { config } from '../config';
import { pool } from '../db';
import { requireAuth } from './middleware';
import { signAccessToken, type TokenPayload } from './tokens';

const BCRYPT_ROUNDS = 12;
// Used when the email doesn't exist, so the response takes the same time
// either way (attackers can't discover which emails are registered)
const DUMMY_HASH = bcrypt.hashSync('timing-attack-protection', BCRYPT_ROUNDS);

const credentialsSchema = z.object({
  email: z
    .string()
    .email()
    .max(254)
    .transform((e) => e.toLowerCase()),
  password: z.string().min(8).max(72), // bcrypt only uses the first 72 bytes
});

export const authRouter = Router();

authRouter.post('/register', async (req, res) => {
  const parsed = credentialsSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Invalid input', details: parsed.error.issues });
    return;
  }
  const { email, password } = parsed.data;
  const passwordHash = await bcrypt.hash(password, BCRYPT_ROUNDS);

  try {
    const result = await pool.query<{ id: string; email: string }>(
      'INSERT INTO users (email, password_hash) VALUES ($1, $2) RETURNING id, email',
      [email, passwordHash],
    );
    res.status(201).json(result.rows[0]);
  } catch (err) {
    if ((err as { code?: string }).code === '23505') {
      res.status(409).json({ error: 'Email already registered' });
      return;
    }
    throw err; // goes to the central error handler
  }
});

authRouter.post('/login', async (req, res) => {
  const parsed = credentialsSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Invalid input' });
    return;
  }
  const { email, password } = parsed.data;

  const result = await pool.query<{ id: string; email: string; password_hash: string }>(
    'SELECT id, email, password_hash FROM users WHERE email = $1',
    [email],
  );
  const user = result.rows[0];
  const valid = await bcrypt.compare(password, user?.password_hash ?? DUMMY_HASH);

  if (!user || !valid) {
    req.log.warn('Failed login attempt'); // no email or password in logs
    res.status(401).json({ error: 'Invalid email or password' });
    return;
  }

  res.json({
    accessToken: signAccessToken({ sub: user.id, email: user.email }),
    tokenType: 'Bearer',
    expiresIn: config.JWT_EXPIRES_IN_SECONDS,
  });
});

authRouter.get('/me', requireAuth, (_req, res) => {
  const user = res.locals.user as TokenPayload;
  res.json({ id: user.sub, email: user.email });
});
