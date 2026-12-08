import type { FastifyReply, FastifyRequest } from 'fastify';
import type { AppEnv } from '../config/env.js';
import { verifyAccessToken, type AccessTokenPayload } from '../utils/crypto.js';

declare module 'fastify' {
  interface FastifyRequest {
    authUser?: AccessTokenPayload;
  }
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
