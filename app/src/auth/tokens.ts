import jwt from 'jsonwebtoken';
import { config } from '../config';

export interface TokenPayload {
  sub: string; // user id
  email: string;
}

export function signAccessToken(payload: TokenPayload): string {
  return jwt.sign(payload, config.JWT_SECRET, {
    algorithm: 'HS256',
    expiresIn: config.JWT_EXPIRES_IN_SECONDS,
    issuer: 'taskflow-api',
  });
}

export function verifyAccessToken(token: string): TokenPayload {
  const decoded = jwt.verify(token, config.JWT_SECRET, {
    algorithms: ['HS256'], // only accept the algorithm we use
    issuer: 'taskflow-api',
  });
  if (
    typeof decoded === 'string' ||
    typeof decoded.sub !== 'string' ||
    typeof decoded.email !== 'string'
  ) {
    throw new Error('Invalid token payload');
  }
  return { sub: decoded.sub, email: decoded.email };
}
