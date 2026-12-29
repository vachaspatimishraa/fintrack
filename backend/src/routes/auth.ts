import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import type { AppEnv } from '../config/env.js';
import { createRequireAuth } from '../middleware/auth.js';
import type { GoogleTokenVerifier } from '../services/google-verifier.js';
import type { ImportantEmailEvent, OtpDeliveryService } from '../services/otp-delivery.js';
import type { ReceiptStorageService } from '../services/receipt-storage.js';
import type { FinTrackStore } from '../store/data-store.js';
import {
  toPublicUser,
  type OtpChannel,
  type OtpPurpose,
  type UserRecord,
} from '../types/models.js';
import {
  constantTimeEqualStrings,
  generateOpaqueToken,
  generateOtpCode,
  hashOtp,
  hashPassword,
  hashRefreshToken,
  isEmailLike,
  normalizeEmail,
  normalizePhone,
  signAccessToken,
  verifyAccessToken,
  verifyPassword,
} from '../utils/crypto.js';
import { LoginAttemptGuard } from '../utils/login-guard.js';

const MAX_OTP_ATTEMPTS = 5;
const OTP_TTL_MS = 10 * 60 * 1000;
const OTP_RESEND_COOLDOWN_SECONDS = 150;
const OTP_RESEND_COOLDOWN_MS = OTP_RESEND_COOLDOWN_SECONDS * 1000;

export interface AuthRouteDeps {
  env: AppEnv;
  store: FinTrackStore;
  googleVerifier: GoogleTokenVerifier;
  otpDelivery: OtpDeliveryService;
  receiptStorage: ReceiptStorageService;
}

function normalizeTarget(channel: OtpChannel, rawTarget: string): string {
  return channel === 'email' ? normalizeEmail(rawTarget) : normalizePhone(rawTarget);
}

async function issueSessionTokens(
  store: FinTrackStore,
  env: AppEnv,
  user: UserRecord,
) {
  const accessToken = signAccessToken(
    { sub: user.id, email: user.email, phone: user.phone },
    env.JWT_ACCESS_SECRET,
    env.ACCESS_TOKEN_TTL_SECONDS,
  );
  const refreshToken = generateOpaqueToken();
  const refreshExpiresAt = new Date(
    Date.now() + env.REFRESH_TOKEN_TTL_DAYS * 24 * 60 * 60 * 1000,
  );
  await store.createRefreshToken(user.id, hashRefreshToken(refreshToken), refreshExpiresAt);

  return {
    accessToken,
    refreshToken,
    expiresIn: env.ACCESS_TOKEN_TTL_SECONDS,
    expiresAt: new Date(Date.now() + env.ACCESS_TOKEN_TTL_SECONDS * 1000).toISOString(),
    user: toPublicUser(user),
  };
}

async function verifyAndConsumeOtp(
  store: FinTrackStore,
  env: AppEnv,
  channel: OtpChannel,
  target: string,
  purpose: OtpPurpose,
  code: string,
): Promise<{ ok: true } | { ok: false; status: number; message: string }> {
  const activeOtp = await store.findLatestActiveOtp(channel, target, purpose);
  if (!activeOtp) {
    return { ok: false, status: 400, message: 'No active OTP found. Please request a new code.' };
  }
  if (Date.now() > Date.parse(activeOtp.expiresAt)) {
    return { ok: false, status: 400, message: 'OTP code expired. Please request a new code.' };
  }
  if (activeOtp.attempts >= MAX_OTP_ATTEMPTS) {
    return { ok: false, status: 429, message: 'Too many invalid OTP attempts. Request a new code.' };
  }

  const incomingHash = hashOtp(env.JWT_ACCESS_SECRET, channel, target, purpose, code.trim());
  if (!constantTimeEqualStrings(incomingHash, activeOtp.codeHash)) {
    await store.incrementOtpAttempts(activeOtp.id);
    return { ok: false, status: 400, message: 'Invalid OTP code.' };
  }

  await store.markOtpConsumed(activeOtp.id);
  return { ok: true };
}

/** Checks 2.5-minute resend cooldown, dispatches OTP, then persists OTP record. */
async function dispatchAndStoreOtp(params: {
  app: FastifyInstance;
  store: FinTrackStore;
  env: AppEnv;
  otpDelivery: OtpDeliveryService;
  channel: OtpChannel;
  target: string;
  purpose: OtpPurpose;
}): Promise<
  | { ok: true; deliveredVia: string; devCode?: string }
  | { ok: false; status: number; error: string; message: string; retryAfterSeconds?: number }
> {
  const { app, store, env, otpDelivery, channel, target, purpose } = params;
  const activeOtp = await store.findLatestActiveOtp(channel, target, purpose);
  if (activeOtp && Date.now() <= Date.parse(activeOtp.expiresAt)) {
    const elapsedMs = Date.now() - Date.parse(activeOtp.createdAt);
    if (elapsedMs < OTP_RESEND_COOLDOWN_MS) {
      const retryAfterSeconds = Math.max(
        1,
        Math.ceil((OTP_RESEND_COOLDOWN_MS - elapsedMs) / 1000),
      );
      const mins = Math.floor(retryAfterSeconds / 60);
      const secs = retryAfterSeconds % 60;
      const waitLabel = mins > 0 ? `${mins}m ${secs}s` : `${secs}s`;
      return {
        ok: false,
        status: 429,
        error: 'OTP_COOLDOWN',
        retryAfterSeconds,
        message: `Please wait ${waitLabel} before requesting another OTP.`,
      };
    }
  }

  const code = generateOtpCode();
  const codeHash = hashOtp(env.JWT_ACCESS_SECRET, channel, target, purpose, code);

  let dispatch;
  try {
    dispatch = await otpDelivery.sendOtp(channel, target, purpose, code);
  } catch (err) {
    app.log.error({ err, purpose }, 'OTP delivery failed.');
    return {
      ok: false,
      status: 503,
      error: 'EMAIL_DELIVERY_FAILED',
      message: 'Could not send verification email right now. Please try again shortly.',
    };
  }

  await store.createOtp({
    channel,
    target,
    purpose,
    codeHash,
    expiresAt: new Date(Date.now() + OTP_TTL_MS),
  });

  return {
    ok: true,
    deliveredVia: dispatch.deliveredVia,
    devCode: dispatch.devCode,
  };
}

export async function registerAuthRoutes(
  app: FastifyInstance,
  deps: AuthRouteDeps,
): Promise<void> {
  const { env, store, googleVerifier, otpDelivery, receiptStorage } = deps;
  const requireAuth = createRequireAuth(env);
  const loginGuard = new LoginAttemptGuard(5, 5 * 60 * 1000);

  const notifyImportantEmail = (
    user: Pick<UserRecord, 'email' | 'displayName'>,
    event: ImportantEmailEvent,
    detail?: string,
  ): void => {
    if (!user.email) return;
    void otpDelivery
      .sendImportantEmail({
        to: user.email,
        displayName: user.displayName,
        event,
        detail,
      })
      .catch((err) => {
        app.log.warn({ err, event }, 'Important email notification failed.');
      });
  };

  // 1. Google Sign-In
  app.post('/v1/auth/google', async (request, reply) => {
    const schema = z.object({ idToken: z.string().min(10) });
    const parsed = schema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Missing idToken.' });
    }

    try {
      const identity = await googleVerifier.verifyIdToken(parsed.data.idToken);
      let user = await store.findUserByGoogleSub(identity.sub);

      if (!user && identity.email) {
        const existingByEmail = await store.findUserByEmail(identity.email);
        if (existingByEmail) {
          user = await store.updateUser(existingByEmail.id, {
            googleSub: identity.sub,
            emailVerified: existingByEmail.emailVerified || identity.emailVerified,
            avatarUrl: existingByEmail.avatarUrl ?? identity.picture,
            displayName:
              existingByEmail.displayName === 'FinTrack User' && identity.name
                ? identity.name
                : existingByEmail.displayName,
          });
        }
      }

      let isNewUser = false;
      if (!user) {
        isNewUser = true;
        user = await store.createUser({
          email: identity.email,
          googleSub: identity.sub,
          displayName: identity.name ?? 'FinTrack User',
          avatarUrl: identity.picture,
          emailVerified: identity.emailVerified,
        });
      }

      notifyImportantEmail(
        user,
        isNewUser ? 'welcome' : 'login_alert',
        'Method: Google Sign-In',
      );

      return reply.send(await issueSessionTokens(store, env, user));
    } catch (err) {
      return reply.code(401).send({
        error: 'GOOGLE_AUTH_FAILED',
        message: err instanceof Error ? err.message : 'Google token verification failed.',
      });
    }
  });

  // 1b. Browser OAuth fragment relay for desktop and mobile fallback Google Sign-In
  app.get('/v1/auth/google/callback', async (_request, reply) => {
    reply.header(
      'Content-Security-Policy',
      "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline';",
    );
    reply.type('text/html; charset=utf-8');
    return reply.send(`<!DOCTYPE html>
<html>
  <head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>FinTrack Google Sign-In</title></head>
  <body style="font-family:sans-serif;text-align:center;padding:48px;color:#0f172a;">
    <h2>Completing FinTrack Sign-In...</h2>
    <p id="status">Redirecting back to FinTrack.</p>
    <p style="margin-top:24px;">
      <a id="returnLink" href="#" style="display:none;padding:12px 24px;border-radius:10px;background:#0f172a;color:#ffffff;text-decoration:none;font-weight:600;">Return to FinTrack</a>
    </p>
    <script>
      (function () {
        var params = new URLSearchParams(window.location.hash.replace(/^#/, ''));
        var query = new URLSearchParams(window.location.search);
        var stateRaw = params.get('state') || query.get('state') || '';
        var port = 0;
        var mode = '';
        try {
          var padded = stateRaw.replace(/-/g, '+').replace(/_/g, '/');
          while (padded.length % 4) padded += '=';
          var parsed = JSON.parse(atob(padded));
          port = Number(parsed.port || 0);
          mode = String(parsed.mode || '');
        } catch (e) {}
        var target = null;
        if (mode === 'app') {
          target = new URL('fintrack://auth/callback');
        } else if (Number.isInteger(port) && port >= 1024 && port <= 65535) {
          target = new URL('http://127.0.0.1:' + port + '/callback');
        }
        if (!target) {
          document.getElementById('status').textContent = 'Invalid OAuth callback state. You may close this tab.';
          return;
        }
        var idToken = params.get('id_token');
        var err = params.get('error') || query.get('error');
        var errDesc = params.get('error_description') || query.get('error_description');
        if (idToken) target.searchParams.set('id_token', idToken);
        if (stateRaw) target.searchParams.set('state', stateRaw);
        if (err) target.searchParams.set('error', errDesc || err);
        var returnLink = document.getElementById('returnLink');
        if (returnLink) {
          returnLink.href = target.toString();
          returnLink.style.display = 'inline-block';
        }
        window.location.replace(target.toString());
      })();
    </script>
  </body>
</html>`);
  });

  // 2. Request OTP (Email only)
  app.post(
    '/v1/auth/otp/request',
    { config: { rateLimit: { max: 5, timeWindow: '1 minute' } } },
    async (request, reply) => {
    const schema = z.object({
      channel: z.literal('email'),
      target: z.string().min(3),
      purpose: z.enum(['signup', 'reset_password', 'verify_contact']),
    });
    const parsed = schema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Invalid OTP request.' });
    }

    const { channel, purpose } = parsed.data;
    let normalizedTarget: string;
    try {
      normalizedTarget = normalizeTarget(channel, parsed.data.target);
    } catch (err) {
      return reply.code(400).send({
        error: 'INVALID_TARGET',
        message: err instanceof Error ? err.message : 'Invalid email address.',
      });
    }

    if (!z.string().email().safeParse(normalizedTarget).success) {
      return reply.code(400).send({ error: 'INVALID_EMAIL', message: 'Enter a valid email address.' });
    }

    const existingUser = await store.findUserByEmail(normalizedTarget);

    if (purpose === 'signup' && existingUser) {
      return reply.code(409).send({
        error: 'ACCOUNT_EXISTS',
        message: 'An account with this email already exists.',
      });
    }

    if (purpose === 'reset_password' && !existingUser) {
      return reply.code(200).send({
        ok: true,
        channel,
        target: normalizedTarget,
        expiresInSeconds: 600,
        resendCooldownSeconds: OTP_RESEND_COOLDOWN_SECONDS,
        message: 'If an account exists, a verification code has been sent.',
      });
    }

    const result = await dispatchAndStoreOtp({
      app,
      store,
      env,
      otpDelivery,
      channel,
      target: normalizedTarget,
      purpose,
    });
    if (!result.ok) {
      return reply.code(result.status).send({
        error: result.error,
        message: result.message,
        ...(result.retryAfterSeconds != null ? { retryAfterSeconds: result.retryAfterSeconds } : {}),
      });
    }

    return reply.send({
      ok: true,
      channel,
      target: normalizedTarget,
      expiresInSeconds: 600,
      resendCooldownSeconds: OTP_RESEND_COOLDOWN_SECONDS,
      deliveredVia: result.deliveredVia,
      ...(result.devCode ? { devCode: result.devCode } : {}),
    });
  });

  // 3. Create account using OTP (supports Email + Phone + Password + OTP in one step, or OTP-only signup)
  app.post('/v1/auth/register', async (request, reply) => {
    const schema = z
      .object({
        displayName: z.string().trim().min(1).max(80).default('FinTrack User'),
        email: z.string().email().optional(),
        phone: z.string().min(8).optional(),
        password: z.string().min(8).max(128).optional(),
        otpChannel: z.literal('email'),
        otpCode: z.string().length(6),
      })
      .refine((v) => Boolean(v.email || v.phone), {
        message: 'Provide at least an email address or phone number.',
      });

    const parsed = schema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: 'VALIDATION_ERROR',
        message: parsed.error.issues[0]?.message ?? 'Invalid registration payload.',
      });
    }

    const { displayName, password, otpChannel, otpCode } = parsed.data;
    const email = parsed.data.email ? normalizeEmail(parsed.data.email) : null;
    let phone: string | null = null;
    if (parsed.data.phone) {
      try {
        phone = normalizePhone(parsed.data.phone);
      } catch (err) {
        return reply.code(400).send({
          error: 'INVALID_PHONE',
          message: err instanceof Error ? err.message : 'Invalid phone number.',
        });
      }
    }

    const otpTarget = email;
    if (!otpTarget) {
      return reply.code(400).send({
        error: 'MISSING_OTP_TARGET',
        message: 'Provide a valid email address for OTP verification.',
      });
    }

    if (email && (await store.findUserByEmail(email))) {
      return reply.code(409).send({ error: 'EMAIL_EXISTS', message: 'Email is already registered.' });
    }
    if (phone && (await store.findUserByPhone(phone))) {
      return reply.code(409).send({ error: 'PHONE_EXISTS', message: 'Phone number is already registered.' });
    }

    const otpCheck = await verifyAndConsumeOtp(store, env, otpChannel, otpTarget, 'signup', otpCode);
    if (!otpCheck.ok) {
      return reply.code(otpCheck.status).send({ error: 'OTP_INVALID', message: otpCheck.message });
    }

    const passwordHash = password ? await hashPassword(password) : null;
    const user = await store.createUser({
      displayName,
      email,
      phone,
      passwordHash,
      emailVerified: true,
      phoneVerified: false,
    });

    notifyImportantEmail(user, 'welcome');

    return reply.code(201).send(await issueSessionTokens(store, env, user));
  });

  // 4. Direct OTP verify endpoint (email signup / authenticated contact verify)
  app.post(
    '/v1/auth/otp/verify',
    { config: { rateLimit: { max: 5, timeWindow: '1 minute' } } },
    async (request, reply) => {
      const schema = z.object({
        channel: z.literal('email'),
        target: z.string().min(3),
        purpose: z.enum(['signup', 'verify_contact']),
        otpCode: z.string().length(6),
        displayName: z.string().trim().min(1).max(80).optional(),
        email: z.string().email().optional(),
        phone: z.string().min(8).optional(),
        password: z.string().min(8).max(128).optional(),
      });
      const parsed = schema.safeParse(request.body);
      if (!parsed.success) {
        return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Invalid OTP verification payload.' });
      }

      let authedUserId: string | null = null;
      if (parsed.data.purpose === 'verify_contact') {
        const header = request.headers.authorization;
        if (!header || !header.startsWith('Bearer ')) {
          return reply.code(401).send({
            error: 'UNAUTHORIZED',
            message: 'Authentication is required to verify a contact.',
          });
        }
        try {
          const decoded = verifyAccessToken(header.slice('Bearer '.length).trim(), env.JWT_ACCESS_SECRET);
          authedUserId = decoded.sub;
        } catch {
          return reply.code(401).send({ error: 'UNAUTHORIZED', message: 'Invalid or expired token.' });
        }
      }

      let normalizedTarget: string;
      try {
        normalizedTarget = normalizeTarget(parsed.data.channel, parsed.data.target);
      } catch (err) {
        return reply.code(400).send({
          error: 'INVALID_TARGET',
          message: err instanceof Error ? err.message : 'Invalid contact target.',
        });
      }

      let phone: string | null = null;
      if (parsed.data.phone) {
        try {
          phone = normalizePhone(parsed.data.phone);
        } catch (err) {
          return reply.code(400).send({
            error: 'INVALID_PHONE',
            message: err instanceof Error ? err.message : 'Invalid phone number.',
          });
        }
      }

      const existingByEmail = await store.findUserByEmail(normalizedTarget);
      if (parsed.data.purpose === 'signup') {
        if (existingByEmail) {
          return reply.code(409).send({
            error: 'ACCOUNT_EXISTS',
            message: 'An account with this email already exists.',
          });
        }
        if (phone && (await store.findUserByPhone(phone))) {
          return reply.code(409).send({
            error: 'PHONE_EXISTS',
            message: 'Phone number is already registered.',
          });
        }
      } else if (existingByEmail && existingByEmail.id !== authedUserId) {
        return reply.code(409).send({
          error: 'EMAIL_EXISTS',
          message: 'This email is already associated with another account.',
        });
      }

      const otpCheck = await verifyAndConsumeOtp(
        store,
        env,
        parsed.data.channel,
        normalizedTarget,
        parsed.data.purpose,
        parsed.data.otpCode,
      );
      if (!otpCheck.ok) {
        return reply.code(otpCheck.status).send({ error: 'OTP_INVALID', message: otpCheck.message });
      }

      let user: UserRecord | null = null;
      if (parsed.data.purpose === 'verify_contact') {
        const current = await store.findUserById(authedUserId!);
        if (!current) {
          return reply.code(404).send({ error: 'USER_NOT_FOUND', message: 'Account not found.' });
        }
        user =
          (await store.updateUser(current.id, {
            email: normalizedTarget,
            emailVerified: true,
          })) ?? current;
      } else {
        user = await store.createUser({
          displayName: parsed.data.displayName ?? 'FinTrack User',
          email: normalizedTarget,
          phone,
          passwordHash: parsed.data.password ? await hashPassword(parsed.data.password) : null,
          emailVerified: true,
          phoneVerified: false,
        });
        notifyImportantEmail(user, 'welcome');
      }

      return reply.send(await issueSessionTokens(store, env, user));
    },
  );

  // 5. Email or Phone + Password Login
  app.post(
    '/v1/auth/login',
    { config: { rateLimit: { max: 5, timeWindow: '1 minute' } } },
    async (request, reply) => {
      const schema = z.object({
        identifier: z.string().trim().min(3).max(254),
        password: z.string().min(1).max(128),
      });
      const parsed = schema.safeParse(request.body);
      if (!parsed.success) {
        return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Email/phone and password required.' });
      }

      const { identifier, password } = parsed.data;
      const guardKey = `${request.ip}:${identifier.toLowerCase()}`;
      const lockState = loginGuard.checkBlocked(guardKey);
      if (lockState.blocked) {
        reply.header('Retry-After', String(lockState.retryAfterSeconds));
        return reply.code(429).send({
          error: 'ACCOUNT_LOCKED',
          retryAfterSeconds: lockState.retryAfterSeconds,
          message: `Too many failed login attempts. Try again in ${lockState.retryAfterSeconds} seconds.`,
        });
      }

      let user: UserRecord | null = null;
      if (isEmailLike(identifier)) {
        user = await store.findUserByEmail(normalizeEmail(identifier));
      } else {
        try {
          user = await store.findUserByPhone(normalizePhone(identifier));
        } catch {
          loginGuard.recordFailure(guardKey);
          return reply.code(401).send({ error: 'INVALID_CREDENTIALS', message: 'Invalid credentials.' });
        }
      }

      if (!user || !user.passwordHash) {
        loginGuard.recordFailure(guardKey);
        return reply.code(401).send({
          error: 'INVALID_CREDENTIALS',
          message: 'Invalid credentials or account uses Google/OTP login.',
        });
      }

      const valid = await verifyPassword(password, user.passwordHash);
      if (!valid) {
        loginGuard.recordFailure(guardKey);
        return reply.code(401).send({ error: 'INVALID_CREDENTIALS', message: 'Invalid credentials.' });
      }

      loginGuard.clear(guardKey);
      notifyImportantEmail(user, 'login_alert', 'Method: Email/Phone & Password');

      return reply.send(await issueSessionTokens(store, env, user));
    },
  );

  // 6. Forgot Password (request reset OTP)
  app.post(
    '/v1/auth/password/forgot',
    { config: { rateLimit: { max: 5, timeWindow: '1 minute' } } },
    async (request, reply) => {
    const schema = z.object({
      channel: z.literal('email'),
      target: z.string().min(3),
    });
    const parsed = schema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Invalid target.' });
    }

    let normalizedTarget: string;
    try {
      normalizedTarget = normalizeTarget(parsed.data.channel, parsed.data.target);
    } catch (err) {
      return reply.code(400).send({
        error: 'INVALID_TARGET',
        message: err instanceof Error ? err.message : 'Invalid target.',
      });
    }

    const user = await store.findUserByEmail(normalizedTarget);

    if (!user) {
      return reply.send({
        ok: true,
        resendCooldownSeconds: OTP_RESEND_COOLDOWN_SECONDS,
        message: 'If an account matches, a password reset OTP has been sent.',
      });
    }

    const result = await dispatchAndStoreOtp({
      app,
      store,
      env,
      otpDelivery,
      channel: parsed.data.channel,
      target: normalizedTarget,
      purpose: 'reset_password',
    });
    if (!result.ok) {
      return reply.code(result.status).send({
        error: result.error,
        message: result.message,
        ...(result.retryAfterSeconds != null ? { retryAfterSeconds: result.retryAfterSeconds } : {}),
      });
    }

    return reply.send({
      ok: true,
      resendCooldownSeconds: OTP_RESEND_COOLDOWN_SECONDS,
      deliveredVia: result.deliveredVia,
      ...(result.devCode ? { devCode: result.devCode } : {}),
      message: 'Password reset OTP sent.',
    });
  });

  // 7. Reset Password with OTP
  app.post(
    '/v1/auth/password/reset',
    { config: { rateLimit: { max: 5, timeWindow: '1 minute' } } },
    async (request, reply) => {
    const schema = z.object({
      channel: z.literal('email'),
      target: z.string().min(3),
      otpCode: z.string().length(6),
      newPassword: z.string().min(8).max(128),
    });
    const parsed = schema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: 'VALIDATION_ERROR',
        message: 'Provide channel, target, 6-digit OTP code, and an 8+ character new password.',
      });
    }

    let normalizedTarget: string;
    try {
      normalizedTarget = normalizeTarget(parsed.data.channel, parsed.data.target);
    } catch (err) {
      return reply.code(400).send({
        error: 'INVALID_TARGET',
        message: err instanceof Error ? err.message : 'Invalid target.',
      });
    }

    const otpCheck = await verifyAndConsumeOtp(
      store,
      env,
      parsed.data.channel,
      normalizedTarget,
      'reset_password',
      parsed.data.otpCode,
    );
    if (!otpCheck.ok) {
      return reply.code(otpCheck.status).send({ error: 'OTP_INVALID', message: otpCheck.message });
    }

    const user = await store.findUserByEmail(normalizedTarget);

    if (!user) {
      return reply.code(404).send({ error: 'USER_NOT_FOUND', message: 'User not found.' });
    }

    const passwordHash = await hashPassword(parsed.data.newPassword);
    await store.updateUser(user.id, { passwordHash });
    await store.revokeAllUserRefreshTokens(user.id);

    notifyImportantEmail(user, 'password_changed');

    return reply.send({ ok: true, message: 'Password updated successfully.' });
  });

  // 8. Refresh Token Rotation
  app.post('/v1/auth/refresh', async (request, reply) => {
    const schema = z.object({ refreshToken: z.string().min(16) });
    const parsed = schema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Missing refreshToken.' });
    }

    const tokenHash = hashRefreshToken(parsed.data.refreshToken);
    const existing = await store.findRefreshTokenByHash(tokenHash);
    if (!existing) {
      return reply.code(401).send({ error: 'INVALID_REFRESH', message: 'Invalid refresh token.' });
    }

    if (existing.revokedAt) {
      const revokedAgoMs = Date.now() - Date.parse(existing.revokedAt);
      if (revokedAgoMs >= 0 && revokedAgoMs < 60_000) {
        // Recent rotation retry (e.g., dropped mobile response) — do not wipe all active sessions.
        return reply.code(401).send({
          error: 'REFRESH_ALREADY_ROTATED',
          message: 'Session token was just rotated. Please retry.',
        });
      }
      // Genuine stale reuse detection: revoke all tokens for safety
      await store.revokeAllUserRefreshTokens(existing.userId);
      return reply.code(401).send({ error: 'REFRESH_REVOKED', message: 'Refresh token revoked.' });
    }

    if (Date.now() > Date.parse(existing.expiresAt)) {
      return reply.code(401).send({ error: 'REFRESH_EXPIRED', message: 'Refresh token expired.' });
    }

    const user = await store.findUserById(existing.userId);
    if (!user) {
      return reply.code(401).send({ error: 'USER_NOT_FOUND', message: 'Account not found.' });
    }

    await store.revokeRefreshTokenById(existing.id);
    return reply.send(await issueSessionTokens(store, env, user));
  });

  // 9. Logout (only invalidates this device's refresh session)
  app.post('/v1/auth/logout', async (request, reply) => {
    const schema = z.object({ refreshToken: z.string().optional() });
    const parsed = schema.safeParse(request.body ?? {});
    if (parsed.success && parsed.data.refreshToken) {
      const existing = await store.findRefreshTokenByHash(
        hashRefreshToken(parsed.data.refreshToken),
      );
      if (existing) {
        // Delete rather than marking revoked so a stale post-logout refresh attempt on this
        // device does not trip rotated-token reuse detection and revoke other signed-in devices.
        await store.deleteRefreshTokenById(existing.id);
      }
    }
    return reply.send({ ok: true });
  });

  // 10. Current User
  app.get('/v1/auth/me', { preHandler: requireAuth }, async (request, reply) => {
    const user = await store.findUserById(request.authUser!.sub);
    if (!user) {
      return reply.code(404).send({ error: 'USER_NOT_FOUND', message: 'Account not found.' });
    }
    return reply.send({ user: toPublicUser(user) });
  });

  // 11. Full Account & Cloud Data Deletion (Play Store compliance)
  app.delete('/v1/account', { preHandler: requireAuth }, async (request, reply) => {
    const userId = request.authUser!.sub;
    const user = await store.findUserById(userId);
    await receiptStorage.deleteAllForUser(userId);
    await store.deleteUserCascade(userId);
    if (user) {
      notifyImportantEmail(user, 'account_deleted');
    }
    return reply.send({ ok: true });
  });
}
