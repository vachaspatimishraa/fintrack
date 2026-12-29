import type { FastifyReply, FastifyRequest } from 'fastify';
import type { AppEnv } from '../config/env.js';
import {
  constantTimeEqualStrings,
  verifyAccessToken,
  verifyAdminToken,
  type AccessTokenPayload,
  type AdminTokenPayload,
} from '../utils/crypto.js';

declare module 'fastify' {
  interface FastifyRequest {
    authUser?: AccessTokenPayload;
    adminUser?: AdminTokenPayload;
  }
}

export function getAdminSigningSecret(env: AppEnv): string {
  return env.ADMIN_JWT_SECRET || `${env.JWT_ACCESS_SECRET}:admin`;
}

export function createRequireAuth(env: AppEnv) {
  return async function requireAuth(
    request: FastifyRequest,
    reply: FastifyReply,
  ): Promise<void> {
    const header = request.headers.authorization;
    if (!header || !header.startsWith('Bearer ')) {
      reply.code(401).send({ error: 'UNAUTHORIZED', message: 'Missing Bearer token.' });
      return;
    }

    const token = header.slice('Bearer '.length).trim();
    try {
      request.authUser = verifyAccessToken(token, env.JWT_ACCESS_SECRET);
    } catch {
      reply.code(401).send({ error: 'UNAUTHORIZED', message: 'Invalid or expired token.' });
      return;
    }
  };
}

export function createRequireAdmin(env: AppEnv) {
  const secret = getAdminSigningSecret(env);
  return async function requireAdmin(
    request: FastifyRequest,
    reply: FastifyReply,
  ): Promise<void> {
    if (!env.ADMIN_EMAIL || !env.ADMIN_PASSWORD) {
      reply.code(503).send({
        error: 'ADMIN_NOT_CONFIGURED',
        message: 'Admin panel credentials are not configured on the server.',
      });
      return;
    }

    const header = request.headers.authorization;
    if (!header || !header.startsWith('Bearer ')) {
      reply.code(401).send({ error: 'UNAUTHORIZED', message: 'Missing admin Bearer token.' });
      return;
    }

    const token = header.slice('Bearer '.length).trim();
    try {
      const payload = verifyAdminToken(token, secret);
      if (!constantTimeEqualStrings(payload.email.toLowerCase(), env.ADMIN_EMAIL.trim().toLowerCase())) {
        reply.code(403).send({ error: 'FORBIDDEN', message: 'Admin access denied.' });
        return;
      }
      request.adminUser = payload;
    } catch {
      reply.code(401).send({ error: 'UNAUTHORIZED', message: 'Invalid or expired admin token.' });
      return;
    }
  };
}
