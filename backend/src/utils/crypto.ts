import crypto from 'node:crypto';
import { promisify } from 'node:util';
import jwt from 'jsonwebtoken';

const scryptAsync = promisify(crypto.scrypt);
const SCRYPT_KEY_LENGTH = 64;

export interface AccessTokenPayload {
  sub: string;
  email: string | null;
  phone: string | null;
  type: 'access';
}

export interface AdminTokenPayload {
  sub: string;
  email: string;
  role: 'admin';
  type: 'admin';
}

export function normalizeEmail(raw: string): string {
  return raw.trim().toLowerCase();
}

export function normalizePhone(raw: string): string {
  const cleaned = raw.trim().replace(/[\s\-().]/g, '');
  if (!/^\+?[1-9]\d{7,14}$/.test(cleaned)) {
    throw new Error('Invalid phone number format. Use 8 to 15 digits (optionally prefixed with +).');
  }
  return cleaned.startsWith('+') ? cleaned : `+${cleaned}`;
}

export function isEmailLike(identifier: string): boolean {
  return identifier.includes('@');
}

export async function hashPassword(password: string): Promise<string> {
  const salt = crypto.randomBytes(16).toString('hex');
  const derived = (await scryptAsync(password, salt, SCRYPT_KEY_LENGTH)) as Buffer;
  return `scrypt$${salt}$${derived.toString('hex')}`;
}

export async function verifyPassword(password: string, storedHash: string): Promise<boolean> {
  const parts = storedHash.split('$');
  if (parts.length !== 3 || parts[0] !== 'scrypt') {
    return false;
  }
  const [, salt, hashHex] = parts;
  const expected = Buffer.from(hashHex, 'hex');
  const actual = (await scryptAsync(password, salt, expected.length)) as Buffer;
  if (actual.length !== expected.length) return false;
  return crypto.timingSafeEqual(actual, expected);
}

export function generateOtpCode(): string {
  return crypto.randomInt(100000, 1000000).toString();
}

export function hashOtp(
  secret: string,
  channel: string,
  target: string,
  purpose: string,
  code: string,
): string {
  return crypto
    .createHmac('sha256', secret)
    .update(`${channel}:${target}:${purpose}:${code}`)
    .digest('hex');
}

export function hashRefreshToken(token: string): string {
  return crypto.createHash('sha256').update(token).digest('hex');
}

export function generateOpaqueToken(): string {
  return crypto.randomBytes(48).toString('base64url');
}

export function signAccessToken(
  payload: Omit<AccessTokenPayload, 'type'>,
  secret: string,
  ttlSeconds: number,
): string {
  return jwt.sign({ ...payload, type: 'access' }, secret, {
    expiresIn: ttlSeconds,
    issuer: 'fintrack-api',
    audience: 'fintrack-app',
  });
}

export function verifyAccessToken(token: string, secret: string): AccessTokenPayload {
  const decoded = jwt.verify(token, secret, {
    issuer: 'fintrack-api',
    audience: 'fintrack-app',
  }) as AccessTokenPayload;
  if (decoded.type !== 'access' || !decoded.sub) {
    throw new Error('Invalid access token');
  }
  return decoded;
}

export function signReceiptDownloadSignature(
  secret: string,
  key: string,
  expiresAtUnix: number,
): string {
  return crypto
    .createHmac('sha256', secret)
    .update(`${key}:${expiresAtUnix}`)
    .digest('hex');
}

export function verifyReceiptDownloadSignature(
  secret: string,
  key: string,
  expiresAtUnix: number,
  signature: string,
): boolean {
  const expected = signReceiptDownloadSignature(secret, key, expiresAtUnix);
  const a = Buffer.from(expected, 'hex');
  const b = Buffer.from(signature, 'hex');
  if (a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
}

export function constantTimeEqualStrings(a: string, b: string): boolean {
  const digestA = crypto.createHash('sha256').update(a).digest();
  const digestB = crypto.createHash('sha256').update(b).digest();
  return crypto.timingSafeEqual(digestA, digestB);
}

export function signAdminToken(
  email: string,
  secret: string,
  ttlSeconds: number = 3600,
): string {
  return jwt.sign({ sub: email, email, role: 'admin', type: 'admin' }, secret, {
    expiresIn: ttlSeconds,
    issuer: 'fintrack-admin',
    audience: 'fintrack-admin-panel',
  });
}

export function verifyAdminToken(token: string, secret: string): AdminTokenPayload {
  const decoded = jwt.verify(token, secret, {
    issuer: 'fintrack-admin',
    audience: 'fintrack-admin-panel',
  }) as AdminTokenPayload;
  if (decoded.type !== 'admin' || decoded.role !== 'admin' || !decoded.email) {
    throw new Error('Invalid admin token');
  }
  return decoded;
}
