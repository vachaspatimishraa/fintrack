import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import { buildApp } from '../src/app.js';
import { loadEnv } from '../src/config/env.js';
import type { GoogleTokenVerifier, VerifiedGoogleIdentity } from '../src/services/google-verifier.js';
import {
  OtpDeliveryService,
  type ImportantEmailEvent,
  type ImportantEmailInput,
} from '../src/services/otp-delivery.js';
import { MemoryFinTrackStore } from '../src/store/memory-store.js';
import { formatPgDateOnly, formatPgTimeOnly, normalizeSyncRow } from '../src/store/postgres-store.js';
import { CacheService } from '../src/services/cache.js';
import { BackgroundJobQueue } from '../src/services/job-queue.js';
import { CircuitBreaker } from '../src/utils/circuit-breaker.js';
import { hashPassword, verifyPassword } from '../src/utils/crypto.js';
import type { OtpChannel, OtpPurpose } from '../src/types/models.js';
import { LoginAttemptGuard } from '../src/utils/login-guard.js';

class FakeGoogleVerifier implements GoogleTokenVerifier {
  async verifyIdToken(idToken: string): Promise<VerifiedGoogleIdentity> {
    if (idToken === 'valid-google-token') {
      return {
        sub: 'google-sub-12345',
        email: 'tester@elvyntra.com',
        emailVerified: true,
        name: 'Elvyntra Tester',
        picture: 'https://example.com/avatar.png',
      };
    }
    throw new Error('Bad Google token');
  }
}

class CapturingOtpDelivery extends OtpDeliveryService {
  readonly sent: Array<{
    channel: OtpChannel;
    target: string;
    purpose: OtpPurpose;
    code: string;
  }> = [];

  readonly importantEmails: Array<{
    to: string;
    event: ImportantEmailEvent;
    detail?: string;
  }> = [];

  override async sendOtp(
    channel: OtpChannel,
    target: string,
    purpose: OtpPurpose,
    code: string,
  ) {
    this.sent.push({ channel, target, purpose, code });
    return { deliveredVia: 'dev_log' as const };
  }

  override async sendImportantEmail(input: ImportantEmailInput) {
    this.importantEmails.push({
      to: input.to,
      event: input.event,
      detail: input.detail,
    });
    return 'dev_log' as const;
  }
}

async function setupTestApp() {
  const uploadDir = await fs.mkdtemp(path.join(os.tmpdir(), 'fintrack-receipts-'));
  const env = loadEnv({
    NODE_ENV: 'test',
    APP_BASE_URL: 'http://127.0.0.1:8080',
    JWT_ACCESS_SECRET: 'test-access-secret-value-at-least-32-chars',
    JWT_REFRESH_SECRET: 'test-refresh-secret-value-at-least-32-chars',
    RECEIPT_SIGNING_SECRET: 'test-receipt-secret-value-at-least-32-chars',
    STORAGE_MODE: 'local',
    LOCAL_UPLOAD_DIR: uploadDir,
  });
  const store = new MemoryFinTrackStore();
  const otpDelivery = new CapturingOtpDelivery(env);
  const app = await buildApp({
    env,
    store,
    googleVerifier: new FakeGoogleVerifier(),
    otpDelivery,
  });

  return { app, store, otpDelivery, uploadDir };
}

test('Email + Phone + Password registration with Email OTP, Password Login, and Forgot/Reset Password via Email OTP', async () => {
  const { app, otpDelivery } = await setupTestApp();

  // 0. Phone OTP requests and login-purpose OTP requests are rejected
  const rejectedPhoneOtp = await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: {
      channel: 'phone',
      target: '+91 98765 43210',
      purpose: 'signup',
    },
  });
  assert.equal(rejectedPhoneOtp.statusCode, 400);

  const rejectedLoginOtp = await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: {
      channel: 'email',
      target: 'aarav@elvyntra.com',
      purpose: 'login',
    },
  });
  assert.equal(rejectedLoginOtp.statusCode, 400);

  // 1. Request signup OTP on email address
  const otpReq = await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: {
      channel: 'email',
      target: 'Aarav@Elvyntra.com',
      purpose: 'signup',
    },
  });
  assert.equal(otpReq.statusCode, 200);
  const sentSignup = otpDelivery.sent.at(-1)!;
  assert.equal(sentSignup.channel, 'email');
  assert.equal(sentSignup.target, 'aarav@elvyntra.com');

  // 2. Register user with email + phone + password + verified email OTP
  const registerRes = await app.inject({
    method: 'POST',
    url: '/v1/auth/register',
    payload: {
      displayName: 'Aarav Sharma',
      email: 'aarav@elvyntra.com',
      phone: '+919876543210',
      password: 'StrongPassword123!',
      otpChannel: 'email',
      otpCode: sentSignup.code,
    },
  });
  assert.equal(registerRes.statusCode, 201);
  const regJson = registerRes.json();
  assert.equal(regJson.user.email, 'aarav@elvyntra.com');
  assert.equal(regJson.user.phone, '+919876543210');
  assert.equal(regJson.user.emailVerified, true);
  assert.ok(regJson.accessToken);
  assert.ok(regJson.refreshToken);

  // 3. Login with email & password
  const loginRes = await app.inject({
    method: 'POST',
    url: '/v1/auth/login',
    payload: {
      identifier: 'aarav@elvyntra.com',
      password: 'StrongPassword123!',
    },
  });
  assert.equal(loginRes.statusCode, 200);
  const oldRefresh = loginRes.json().refreshToken as string;

  // 4. Forgot password using email OTP -> Reset password
  const forgotRes = await app.inject({
    method: 'POST',
    url: '/v1/auth/password/forgot',
    payload: {
      channel: 'email',
      target: 'aarav@elvyntra.com',
    },
  });
  assert.equal(forgotRes.statusCode, 200);
  const resetOtp = otpDelivery.sent.at(-1)!;
  assert.equal(resetOtp.channel, 'email');
  assert.equal(resetOtp.purpose, 'reset_password');

  const resetRes = await app.inject({
    method: 'POST',
    url: '/v1/auth/password/reset',
    payload: {
      channel: 'email',
      target: 'aarav@elvyntra.com',
      otpCode: resetOtp.code,
      newPassword: 'UpdatedPassword456!',
    },
  });
  assert.equal(resetRes.statusCode, 200);

  // Old refresh token is revoked after password reset
  const staleRefreshRes = await app.inject({
    method: 'POST',
    url: '/v1/auth/refresh',
    payload: { refreshToken: oldRefresh },
  });
  assert.equal(staleRefreshRes.statusCode, 401);

  // New password works
  const newLoginRes = await app.inject({
    method: 'POST',
    url: '/v1/auth/login',
    payload: {
      identifier: '+919876543210',
      password: 'UpdatedPassword456!',
    },
  });
  assert.equal(newLoginRes.statusCode, 200);

  await new Promise((r) => setTimeout(r, 10));
  assert.deepEqual(
    otpDelivery.importantEmails.map((e) => e.event),
    ['welcome', 'login_alert', 'password_changed', 'login_alert'],
  );
  assert.ok(otpDelivery.importantEmails.every((e) => e.to === 'aarav@elvyntra.com'));

  await app.close();
});

test('Passwordless Email OTP signup & login, Google login + account link, Refresh rotation, Delta Sync, Receipt storage, and Account Deletion', async () => {
  const { app, otpDelivery, uploadDir } = await setupTestApp();

  // 1. Passwordless signup with Email OTP
  await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: {
      channel: 'email',
      target: 'tester@elvyntra.com',
      purpose: 'signup',
    },
  });
  const emailSignupCode = otpDelivery.sent.at(-1)!.code;
  const verifySignup = await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/verify',
    payload: {
      channel: 'email',
      target: 'tester@elvyntra.com',
      purpose: 'signup',
      otpCode: emailSignupCode,
      displayName: 'Elvyntra Tester',
    },
  });
  assert.equal(verifySignup.statusCode, 200);
  const originalUserId = verifySignup.json().user.id as string;

  // 2. Google login matches same verified email and preserves original user ID
  const googleLogin = await app.inject({
    method: 'POST',
    url: '/v1/auth/google',
    payload: { idToken: 'valid-google-token' },
  });
  assert.equal(googleLogin.statusCode, 200);
  const { accessToken, refreshToken, user } = googleLogin.json();
  assert.equal(user.id, originalUserId);

  // 3. Refresh token rotation
  const refreshed = await app.inject({
    method: 'POST',
    url: '/v1/auth/refresh',
    payload: { refreshToken },
  });
  assert.equal(refreshed.statusCode, 200);
  const nextAccess = refreshed.json().accessToken as string;
  assert.notEqual(refreshed.json().refreshToken, refreshToken);

  // 4. Push sync batch (account + transaction) then pull delta
  const now = new Date().toISOString();
  const pushRes = await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers: { authorization: `Bearer ${nextAccess}` },
    payload: {
      accounts: [
        {
          id: 'acc-1',
          name: 'Main Wallet',
          type: 'Bank',
          balance: 2500,
          created_at: now,
          updated_at: now,
        },
      ],
      transactions: [
        {
          id: 'tx-1',
          account_id: 'acc-1',
          type: 'expense',
          category_id: 'food',
          category: 'Food',
          amount: 120,
          title: 'Lunch',
          description: '',
          currency: 'INR',
          payment_method: 'UPI',
          transaction_date: '2026-12-08',
          transaction_time: '12:30:00',
          created_at: now,
          updated_at: now,
        },
      ],
    },
  });
  assert.equal(pushRes.statusCode, 200);

  const pullRes = await app.inject({
    method: 'GET',
    url: '/v1/sync/pull',
    headers: { authorization: `Bearer ${nextAccess}` },
  });
  assert.equal(pullRes.statusCode, 200);
  assert.equal(pullRes.json().accounts.length, 1);
  assert.equal(pullRes.json().transactions.length, 1);

  // 5. Receipt presign -> upload binary -> download via signed URL
  const presignRes = await app.inject({
    method: 'POST',
    url: '/v1/receipts/presign-upload',
    headers: { authorization: `Bearer ${nextAccess}` },
    payload: {
      accountId: 'acc-1',
      year: '2026',
      month: 'December',
      transactionUuid: 'tx-1',
      ext: 'jpg',
    },
  });
  assert.equal(presignRes.statusCode, 200);
  const { key, downloadUrl } = presignRes.json();

  const uploadRes = await app.inject({
    method: 'PUT',
    url: `/v1/receipts/upload?key=${encodeURIComponent(key)}`,
    headers: {
      authorization: `Bearer ${nextAccess}`,
      'content-type': 'image/jpeg',
    },
    payload: Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x01, 0x02]),
  });
  assert.equal(uploadRes.statusCode, 200);

  const parsedDownload = new URL(downloadUrl as string);
  const fetchReceipt = await app.inject({
    method: 'GET',
    url: `${parsedDownload.pathname}${parsedDownload.search}`,
  });
  assert.equal(fetchReceipt.statusCode, 200);
  assert.equal(fetchReceipt.headers['content-type'], 'image/jpeg');

  // 5b. Syncing a signed receipt URL normalizes it to durable receipt-key:// in storage
  // and hydrates it into a freshly signed URL on pull & REST reads.
  const txSyncRes = await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers: { authorization: `Bearer ${nextAccess}` },
    payload: {
      transactions: [
        {
          id: 'tx-1',
          account_id: 'acc-1',
          type: 'expense',
          category_id: 'food',
          category: 'Food',
          amount: 120,
          title: 'Lunch',
          description: '',
          currency: 'INR',
          payment_method: 'UPI',
          receipt_url: downloadUrl,
          transaction_date: '2026-12-08',
          transaction_time: '12:30:00',
          created_at: now,
          updated_at: now,
        },
      ],
    },
  });
  assert.equal(txSyncRes.statusCode, 200);

  const listTxRes = await app.inject({
    method: 'GET',
    url: '/v1/data/transactions',
    headers: { authorization: `Bearer ${nextAccess}` },
  });
  assert.equal(listTxRes.statusCode, 200);
  const hydratedUrl = listTxRes.json().items[0].receipt_url as string;
  assert.ok(hydratedUrl.includes('/v1/receipts/file?key='));
  assert.ok(hydratedUrl.includes('sig='));

  const pullTxRes = await app.inject({
    method: 'GET',
    url: '/v1/sync/pull',
    headers: { authorization: `Bearer ${nextAccess}` },
  });
  assert.equal(pullTxRes.statusCode, 200);
  const pulledUrl = pullTxRes.json().transactions[0].receipt_url as string;
  const parsedPulled = new URL(pulledUrl);
  const fetchHydrated = await app.inject({
    method: 'GET',
    url: `${parsedPulled.pathname}${parsedPulled.search}`,
  });
  assert.equal(fetchHydrated.statusCode, 200);

  // 6. Account deletion cascades database records and receipts
  const delRes = await app.inject({
    method: 'DELETE',
    url: '/v1/account',
    headers: { authorization: `Bearer ${nextAccess}` },
  });
  assert.equal(delRes.statusCode, 200);

  await new Promise((r) => setTimeout(r, 10));
  assert.ok(otpDelivery.importantEmails.some((e) => e.event === 'account_deleted' && e.to === 'tester@elvyntra.com'));

  const meAfterDelete = await app.inject({
    method: 'GET',
    url: '/v1/auth/me',
    headers: { authorization: `Bearer ${nextAccess}` },
  });
  assert.equal(meAfterDelete.statusCode, 404);

  await fs.rm(uploadDir, { recursive: true, force: true });
  await app.close();
});

test('MemoryFinTrackStore.open persists users and synced tables across restarts', async () => {
  const dir = await fs.mkdtemp(path.join(os.tmpdir(), 'fintrack-store-'));
  const snapshotPath = path.join(dir, 'local-store.json');

  const first = await MemoryFinTrackStore.open(snapshotPath);
  const createdUser = await first.createUser({
    email: 'persist@elvyntra.com',
    displayName: 'Persist User',
    emailVerified: true,
  });
  await first.pushSyncBatch(createdUser.id, {
    accounts: [{ id: 'acc-p1', name: 'Local Wallet', type: 'Cash', balance: 500 }],
  });

  const reopened = await MemoryFinTrackStore.open(snapshotPath);
  const foundUser = await reopened.findUserByEmail('persist@elvyntra.com');
  assert.ok(foundUser);
  assert.equal(foundUser.id, createdUser.id);
  const pulled = await reopened.pullSyncDelta(createdUser.id, null);
  assert.equal(pulled.accounts.length, 1);
  assert.equal(pulled.accounts[0].name, 'Local Wallet');

  await fs.rm(dir, { recursive: true, force: true });
});

test('OtpDeliveryService formats branded HTML and text for OTP and important emails over SMTP', async () => {
  const env = loadEnv({
    NODE_ENV: 'test',
    SMTP_HOST: 'smtp.elvyntra.test',
    SMTP_PORT: '587',
    SMTP_USER: 'mailer@elvyntra.test',
    SMTP_PASS: 'app-password',
    SMTP_FROM: 'FinTrack <noreply@elvyntra.com>',
  });

  const service = new OtpDeliveryService(env);
  assert.equal(service.isSmtpConfigured, true);

  const sentMails: Array<Record<string, unknown>> = [];
  (service as unknown as { transporter: { sendMail: (m: Record<string, unknown>) => Promise<void> } }).transporter = {
    sendMail: async (mail) => {
      sentMails.push(mail);
    },
  };

  const otpRes = await service.sendOtp('email', 'user@elvyntra.com', 'signup', '482910');
  assert.equal(otpRes.deliveredVia, 'smtp');
  assert.equal(sentMails.length, 1);
  assert.equal(sentMails[0].to, 'user@elvyntra.com');
  assert.ok(String(sentMails[0].subject).includes('482910'));
  assert.ok(String(sentMails[0].html).includes('482910'));
  assert.ok(String(sentMails[0].text).includes('482910'));

  const importantRes = await service.sendImportantEmail({
    to: 'user@elvyntra.com',
    displayName: 'Vachaspati',
    event: 'password_changed',
  });
  assert.equal(importantRes, 'smtp');
  assert.equal(sentMails.length, 2);
  assert.equal(sentMails[1].subject, 'Your FinTrack Password Was Updated');
  assert.ok(String(sentMails[1].html).includes('Hi Vachaspati,'));
  assert.ok(String(sentMails[1].html).includes('Password Changed Successfully'));
});

test('GET /v1/auth/google/callback serves desktop and mobile app OAuth relay page cleanly', async () => {
  const { app } = await setupTestApp();
  const res = await app.inject({
    method: 'GET',
    url: '/v1/auth/google/callback',
  });
  assert.equal(res.statusCode, 200);
  assert.ok(String(res.headers['content-type']).includes('text/html'));
  assert.ok(res.body.includes('window.location.replace'));
  assert.ok(res.body.includes('fintrack://auth/callback'));
  assert.ok(res.body.includes('http://127.0.0.1:'));
  await app.close();
});

test('GET /health and /health/ready report service and dependency readiness', async () => {
  const env = loadEnv({ NODE_ENV: 'test' });
  const store = new MemoryFinTrackStore();

  const healthyApp = await buildApp({
    env,
    store,
    checkReady: async () => true,
  });
  const live = await healthyApp.inject({ method: 'GET', url: '/health' });
  assert.equal(live.statusCode, 200);
  assert.equal(live.json().status, 'ok');

  const ready = await healthyApp.inject({ method: 'GET', url: '/health/ready' });
  assert.equal(ready.statusCode, 200);
  assert.equal(ready.json().status, 'ready');
  await healthyApp.close();

  const failingApp = await buildApp({
    env,
    store,
    checkReady: async () => {
      throw new Error('db asleep');
    },
  });
  const degraded = await failingApp.inject({ method: 'GET', url: '/health/ready' });
  assert.equal(degraded.statusCode, 503);
  assert.equal(degraded.json().status, 'degraded');
  await failingApp.close();
});

test('OTP endpoints enforce a 2.5-minute (150s) resend cooldown', async () => {
  const { app, otpDelivery } = await setupTestApp();

  const first = await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: {
      channel: 'email',
      target: 'cooldown@elvyntra.com',
      purpose: 'signup',
    },
  });
  assert.equal(first.statusCode, 200);
  assert.equal(first.json().resendCooldownSeconds, 150);
  assert.equal(otpDelivery.sent.length, 1);

  const second = await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: {
      channel: 'email',
      target: 'cooldown@elvyntra.com',
      purpose: 'signup',
    },
  });
  assert.equal(second.statusCode, 429);
  assert.equal(second.json().error, 'OTP_COOLDOWN');
  assert.ok(second.json().retryAfterSeconds >= 145 && second.json().retryAfterSeconds <= 150);
  assert.equal(otpDelivery.sent.length, 1);

  await app.close();
});

test('Same user ID can stay signed in across multiple devices, sync changes, and log out one device independently', async () => {
  const { app, otpDelivery } = await setupTestApp();

  await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: {
      channel: 'email',
      target: 'multi@elvyntra.com',
      purpose: 'signup',
    },
  });
  const signupOtp = otpDelivery.sent.at(-1)!.code;
  await app.inject({
    method: 'POST',
    url: '/v1/auth/register',
    payload: {
      displayName: 'Multi Device User',
      email: 'multi@elvyntra.com',
      password: 'Password123!',
      otpChannel: 'email',
      otpCode: signupOtp,
    },
  });

  // Device A & Device B both sign into the exact same account
  const deviceALogin = await app.inject({
    method: 'POST',
    url: '/v1/auth/login',
    payload: { identifier: 'multi@elvyntra.com', password: 'Password123!' },
  });
  const deviceBLogin = await app.inject({
    method: 'POST',
    url: '/v1/auth/login',
    payload: { identifier: 'multi@elvyntra.com', password: 'Password123!' },
  });
  assert.equal(deviceALogin.statusCode, 200);
  assert.equal(deviceBLogin.statusCode, 200);

  const sessionA = deviceALogin.json();
  const sessionB = deviceBLogin.json();
  assert.equal(sessionA.user.id, sessionB.user.id);
  assert.notEqual(sessionA.refreshToken, sessionB.refreshToken);

  // Device A pushes a wallet, Device B pulls it cleanly
  const now = new Date().toISOString();
  const pushA = await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers: { authorization: `Bearer ${sessionA.accessToken}` },
    payload: {
      accounts: [
        {
          id: 'multi-acc-1',
          name: 'Shared Wallet',
          type: 'Bank',
          balance: 4500,
          created_at: now,
          updated_at: now,
        },
      ],
    },
  });
  assert.equal(pushA.statusCode, 200);

  const pullB = await app.inject({
    method: 'GET',
    url: '/v1/sync/pull',
    headers: { authorization: `Bearer ${sessionB.accessToken}` },
  });
  assert.equal(pullB.statusCode, 200);
  assert.equal(pullB.json().accounts.length, 1);
  assert.equal(pullB.json().accounts[0].name, 'Shared Wallet');

  // Device A signs out -> only Device A's refresh token is revoked; Device B still refreshes and reads data
  const logoutA = await app.inject({
    method: 'POST',
    url: '/v1/auth/logout',
    payload: { refreshToken: sessionA.refreshToken },
  });
  assert.equal(logoutA.statusCode, 200);

  const refreshA = await app.inject({
    method: 'POST',
    url: '/v1/auth/refresh',
    payload: { refreshToken: sessionA.refreshToken },
  });
  assert.equal(refreshA.statusCode, 401);

  const refreshB = await app.inject({
    method: 'POST',
    url: '/v1/auth/refresh',
    payload: { refreshToken: sessionB.refreshToken },
  });
  assert.equal(refreshB.statusCode, 200);
  assert.equal(refreshB.json().user.id, sessionB.user.id);

  await app.close();
});

test('Admin Panel login, stats, user CRUD, session revocation, and deletion', async () => {
  const uploadDir = await fs.mkdtemp(path.join(os.tmpdir(), 'fintrack-admin-'));
  const env = loadEnv({
    NODE_ENV: 'test',
    APP_BASE_URL: 'http://127.0.0.1:8080',
    JWT_ACCESS_SECRET: 'test-access-secret-value-at-least-32-chars',
    JWT_REFRESH_SECRET: 'test-refresh-secret-value-at-least-32-chars',
    RECEIPT_SIGNING_SECRET: 'test-receipt-secret-value-at-least-32-chars',
    STORAGE_MODE: 'local',
    LOCAL_UPLOAD_DIR: uploadDir,
    ADMIN_EMAIL: 'admin@example.com',
    ADMIN_PASSWORD: 'test-admin-password-123',
  });
  const store = new MemoryFinTrackStore();
  const app = await buildApp({
    env,
    store,
    googleVerifier: new FakeGoogleVerifier(),
    otpDelivery: new CapturingOtpDelivery(env),
  });

  // 1. Admin UI page serves with CSP headers
  const uiRes = await app.inject({ method: 'GET', url: '/admin' });
  assert.equal(uiRes.statusCode, 200);
  assert.ok(uiRes.headers['content-security-policy']);
  assert.ok(uiRes.body.includes('FinTrack Admin'));

  // 2. Unauthenticated admin API call is rejected
  const unauthUsers = await app.inject({ method: 'GET', url: '/v1/admin/users' });
  assert.equal(unauthUsers.statusCode, 401);

  // 3. Wrong admin credentials rejected
  const badLogin = await app.inject({
    method: 'POST',
    url: '/v1/admin/login',
    payload: { email: 'admin@example.com', password: 'wrong' },
  });
  assert.equal(badLogin.statusCode, 401);

  // 4. Valid admin login returns token
  const loginRes = await app.inject({
    method: 'POST',
    url: '/v1/admin/login',
    payload: { email: 'admin@example.com', password: 'test-admin-password-123' },
  });
  assert.equal(loginRes.statusCode, 200);
  const adminToken = loginRes.json().accessToken as string;
  assert.ok(adminToken);

  // 5. Create user via admin API
  const createRes = await app.inject({
    method: 'POST',
    url: '/v1/admin/users',
    headers: { authorization: `Bearer ${adminToken}` },
    payload: {
      displayName: 'Managed User',
      email: 'managed@elvyntra.com',
      password: 'Password@123',
      emailVerified: true,
    },
  });
  assert.equal(createRes.statusCode, 201);
  const createdId = createRes.json().user.id as string;

  // 6. List & search users + stats
  const listRes = await app.inject({
    method: 'GET',
    url: '/v1/admin/users?search=managed',
    headers: { authorization: `Bearer ${adminToken}` },
  });
  assert.equal(listRes.statusCode, 200);
  assert.equal(listRes.json().total, 1);
  assert.equal(listRes.json().users[0].email, 'managed@elvyntra.com');

  const statsRes = await app.inject({
    method: 'GET',
    url: '/v1/admin/stats',
    headers: { authorization: `Bearer ${adminToken}` },
  });
  assert.equal(statsRes.statusCode, 200);
  assert.equal(statsRes.json().totalUsers, 1);

  // 7. Update user
  const patchRes = await app.inject({
    method: 'PATCH',
    url: `/v1/admin/users/${createdId}`,
    headers: { authorization: `Bearer ${adminToken}` },
    payload: { displayName: 'Updated Managed User', phone: '+919876543210', phoneVerified: true },
  });
  assert.equal(patchRes.statusCode, 200);
  assert.equal(patchRes.json().user.displayName, 'Updated Managed User');
  assert.equal(patchRes.json().user.phone, '+919876543210');

  // 8. Revoke sessions & delete user
  const revokeRes = await app.inject({
    method: 'POST',
    url: `/v1/admin/users/${createdId}/revoke-sessions`,
    headers: { authorization: `Bearer ${adminToken}` },
  });
  assert.equal(revokeRes.statusCode, 200);

  const deleteRes = await app.inject({
    method: 'DELETE',
    url: `/v1/admin/users/${createdId}`,
    headers: { authorization: `Bearer ${adminToken}` },
  });
  assert.equal(deleteRes.statusCode, 200);

  const afterList = await app.inject({
    method: 'GET',
    url: '/v1/admin/users',
    headers: { authorization: `Bearer ${adminToken}` },
  });
  assert.equal(afterList.json().total, 0);

  await app.close();
});

test('Security hardening: login lockout, CORS allowlist, otp/verify auth, sync validation, and receipt magic bytes', async () => {
  const { app, otpDelivery } = await setupTestApp();

  // 1. CORS rejects untrusted cross-origin requests
  const corsRes = await app.inject({
    method: 'GET',
    url: '/health',
    headers: { origin: 'https://evil.example.com' },
  });
  assert.equal(corsRes.statusCode, 200);
  assert.equal(corsRes.headers['access-control-allow-origin'], undefined);

  // 2. Unauthenticated verify_contact is rejected with 401
  const unauthVerify = await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/verify',
    payload: {
      channel: 'email',
      target: 'user@elvyntra.com',
      purpose: 'verify_contact',
      otpCode: '123456',
    },
  });
  assert.equal(unauthVerify.statusCode, 401);

  // 3. Invalid phone in /v1/auth/otp/verify returns 400 (not 500)
  await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: { channel: 'email', target: 'sec@elvyntra.com', purpose: 'signup' },
  });
  const badPhoneVerify = await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/verify',
    payload: {
      channel: 'email',
      target: 'sec@elvyntra.com',
      purpose: 'signup',
      otpCode: otpDelivery.sent.at(-1)!.code,
      phone: 'not-a-phone!',
    },
  });
  assert.equal(badPhoneVerify.statusCode, 400);

  // 4. Create account cleanly then verify login brute-force lockout after 5 failures
  const signupOk = await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/verify',
    payload: {
      channel: 'email',
      target: 'sec@elvyntra.com',
      purpose: 'signup',
      otpCode: otpDelivery.sent.at(-1)!.code,
      password: 'ValidPassword#1',
    },
  });
  assert.equal(signupOk.statusCode, 200);
  const token = signupOk.json().accessToken as string;

  for (let i = 0; i < 5; i++) {
    const fail = await app.inject({
      method: 'POST',
      url: '/v1/auth/login',
      payload: { identifier: 'sec@elvyntra.com', password: 'wrong' },
    });
    assert.equal(fail.statusCode, 401);
  }
  const locked = await app.inject({
    method: 'POST',
    url: '/v1/auth/login',
    payload: { identifier: 'sec@elvyntra.com', password: 'ValidPassword#1' },
  });
  assert.equal(locked.statusCode, 429);
  assert.equal(locked.json().error, 'ACCOUNT_LOCKED');

  // 5. Sync push rejects invalid field types with 400
  const badSync = await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers: { authorization: `Bearer ${token}` },
    payload: {
      transactions: [
        {
          id: 'tx-bad',
          account_id: 'acc-1',
          amount: -50,
          transaction_date: 'not-a-date',
        },
      ],
    },
  });
  assert.equal(badSync.statusCode, 400);

  // 6. Receipt upload generates randomized key and rejects non-image payloads
  const presign = await app.inject({
    method: 'POST',
    url: '/v1/receipts/presign-upload',
    headers: { authorization: `Bearer ${token}` },
    payload: {
      accountId: 'acc-1',
      year: '2026',
      month: 'December',
      transactionUuid: 'tx-rand',
      ext: 'jpg',
    },
  });
  assert.equal(presign.statusCode, 200);
  const key = presign.json().key as string;
  assert.ok(!key.endsWith('/tx-rand.jpg'));
  assert.ok(key.includes('/tx-rand-'));

  const badBytesUpload = await app.inject({
    method: 'PUT',
    url: `/v1/receipts/upload?key=${encodeURIComponent(key)}`,
    headers: { authorization: `Bearer ${token}`, 'content-type': 'image/jpeg' },
    payload: Buffer.from('not-an-image'),
  });
  assert.equal(badBytesUpload.statusCode, 400);
  assert.equal(badBytesUpload.json().error, 'INVALID_IMAGE');

  await app.close();
});

test('Scale & lifecycle: paginated sync pull, expired auth cleanup, bounded LoginAttemptGuard, and persistent refresh TTL', async () => {
  const { app, store } = await setupTestApp();
  const env = loadEnv({ NODE_ENV: 'test' });
  assert.equal(env.REFRESH_TOKEN_TTL_DAYS, 3650);

  const regRes = await app.inject({
    method: 'POST',
    url: '/v1/auth/google',
    payload: {
      idToken: 'valid-google-token',
    },
  });
  assert.equal(regRes.statusCode, 200);
  const { accessToken: token, user } = regRes.json() as {
    accessToken: string;
    user: { id: string };
  };

  // Push 3 accounts with distinct updated_at timestamps
  const pushRes = await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers: { authorization: `Bearer ${token}` },
    payload: {
      accounts: [
        { id: 'acc-1', name: 'Wallet 1', updated_at: '2026-01-01T00:00:01.000Z' },
        { id: 'acc-2', name: 'Wallet 2', updated_at: '2026-01-01T00:00:02.000Z' },
        { id: 'acc-3', name: 'Wallet 3', updated_at: '2026-01-01T00:00:03.000Z' },
      ],
    },
  });
  assert.equal(pushRes.statusCode, 200);

  // Page 1 (?limit=2) returns 2 accounts and hasMore=true
  const page1Res = await app.inject({
    method: 'GET',
    url: '/v1/sync/pull?limit=2',
    headers: { authorization: `Bearer ${token}` },
  });
  assert.equal(page1Res.statusCode, 200);
  const page1 = page1Res.json();
  assert.equal(page1.accounts.length, 2);
  assert.equal(page1.hasMore, true);
  assert.equal(page1.nextCursor, '2026-01-01T00:00:02.000Z');

  // Page 2 (?since=<nextCursor>&limit=2) returns the remaining 1 account and hasMore=false
  const page2Res = await app.inject({
    method: 'GET',
    url: `/v1/sync/pull?since=${encodeURIComponent(page1.nextCursor)}&limit=2`,
    headers: { authorization: `Bearer ${token}` },
  });
  assert.equal(page2Res.statusCode, 200);
  const page2 = page2Res.json();
  assert.equal(page2.accounts.length, 1);
  assert.equal(page2.accounts[0].id, 'acc-3');
  assert.equal(page2.hasMore, false);

  // Expired OTPs and expired/revoked refresh tokens are purged while active ones stay intact
  await store.createOtp({
    channel: 'email',
    target: 'scale@elvyntra.com',
    purpose: 'login',
    codeHash: 'expired-hash',
    expiresAt: new Date(Date.now() - 10_000),
  });
  await store.createRefreshToken(user.id, 'expired-refresh-hash', new Date(Date.now() - 10_000));
  await store.createRefreshToken(user.id, 'active-refresh-hash', new Date(Date.now() + 60_000));

  const purged = await store.purgeExpiredAuthArtifacts();
  assert.equal(purged.deletedOtps, 1);
  assert.equal(purged.deletedRefreshTokens, 1);
  assert.ok(await store.findRefreshTokenByHash('active-refresh-hash'));
  assert.equal(await store.findRefreshTokenByHash('expired-refresh-hash'), null);

  // LoginAttemptGuard bounds in-memory map entries
  const guard = new LoginAttemptGuard(3, 60_000, 2);
  guard.recordFailure('ip:1');
  guard.recordFailure('ip:2');
  guard.recordFailure('ip:3'); // evicts oldest
  guard.recordFailure('ip:3');
  guard.recordFailure('ip:3');
  assert.equal(guard.checkBlocked('ip:3').blocked, true);

  await app.close();
});

test('Sync completeness at limit=1 (ties, cross-table boundary, deletions) and strict input validation', async () => {
  const { app, otpDelivery } = await setupTestApp();

  await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: { channel: 'email', target: 'syncgate@elvyntra.com', purpose: 'signup' },
  });
  const signup = await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/verify',
    payload: {
      channel: 'email',
      target: 'syncgate@elvyntra.com',
      purpose: 'signup',
      otpCode: otpDelivery.sent.at(-1)!.code,
    },
  });
  assert.equal(signup.statusCode, 200);
  const token = signup.json().accessToken as string;

  // 1. Seed transactions at 09:00 and 10:00 (two sharing exact same timestamp),
  //    a deleted transaction at 11:00, an account at 12:00, and leave budgets/goals/categories empty.
  const pushSeed = await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers: { authorization: `Bearer ${token}` },
    payload: {
      accounts: [
        {
          id: 'acc-1200',
          name: 'Main Account',
          type: 'Bank',
          balance: 5000,
          created_at: '2026-12-08T12:00:00.000Z',
          updated_at: '2026-12-08T12:00:00.000Z',
        },
      ],
      transactions: [
        {
          id: 'tx-0900',
          account_id: 'acc-1200',
          type: 'expense',
          amount: 100,
          transaction_date: '2024-02-29', // valid leap day
          created_at: '2026-12-08T09:00:00.000Z',
          updated_at: '2026-12-08T09:00:00.000Z',
        },
        {
          id: 'tx-1000-a',
          account_id: 'acc-1200',
          type: 'expense',
          amount: 200,
          transaction_date: '2026-12-08T10:00:00Z',
          created_at: '2026-12-08T10:00:00.000Z',
          updated_at: '2026-12-08T10:00:00.000Z',
        },
        {
          id: 'tx-1000-b',
          account_id: 'acc-1200',
          type: 'expense',
          amount: 300,
          transaction_date: '2026-12-08',
          created_at: '2026-12-08T10:00:00.000Z',
          updated_at: '2026-12-08T10:00:00.000Z',
        },
        {
          id: 'tx-1100-del',
          account_id: 'acc-1200',
          type: 'expense',
          amount: 50,
          transaction_date: '2026-12-08',
          is_deleted: true,
          created_at: '2026-12-08T11:00:00.000Z',
          updated_at: '2026-12-08T11:00:00.000Z',
        },
      ],
    },
  });
  assert.equal(pushSeed.statusCode, 200);

  // 2. Pull until completion at limit=1
  const collectedTx = new Map<string, Record<string, unknown>>();
  const collectedAcc = new Map<string, Record<string, unknown>>();
  let cursor: string | null = null;
  let pages = 0;
  let hasMore = true;

  while (hasMore) {
    pages++;
    assert.ok(pages <= 10, 'Pagination loop did not terminate');
    const url = cursor
      ? `/v1/sync/pull?limit=1&since=${encodeURIComponent(cursor)}`
      : '/v1/sync/pull?limit=1';
    const res = await app.inject({
      method: 'GET',
      url,
      headers: { authorization: `Bearer ${token}` },
    });
    assert.equal(res.statusCode, 200);
    const body = res.json();
    for (const acc of body.accounts as Array<Record<string, unknown>>) {
      collectedAcc.set(String(acc.id), acc);
    }
    for (const tx of body.transactions as Array<Record<string, unknown>>) {
      collectedTx.set(String(tx.id), tx);
    }
    hasMore = Boolean(body.hasMore);
    if (hasMore) {
      assert.ok(body.nextCursor);
      assert.notEqual(body.nextCursor, cursor, 'Cursor must advance');
      cursor = body.nextCursor as string;
    }
  }

  assert.equal(collectedAcc.size, 1);
  assert.equal(collectedTx.size, 4);
  assert.equal(collectedTx.get('tx-1100-del')?.is_deleted, true);

  // 3. Reject malformed since & limit on /v1/sync/pull
  for (const badUrl of [
    '/v1/sync/pull?since=not-a-date',
    '/v1/sync/pull?limit=10abc',
    '/v1/sync/pull?limit=0',
    '/v1/sync/pull?limit=-5',
    '/v1/sync/pull?limit=5001',
  ]) {
    const res = await app.inject({
      method: 'GET',
      url: badUrl,
      headers: { authorization: `Bearer ${token}` },
    });
    assert.equal(res.statusCode, 400, `Expected 400 for ${badUrl}`);
  }

  // 4. Reject impossible calendar dates & trailing text in transaction_date
  for (const badDate of ['2025-02-30', '2025-01-01oops', '2023-02-29']) {
    const res = await app.inject({
      method: 'POST',
      url: '/v1/sync/push',
      headers: { authorization: `Bearer ${token}` },
      payload: {
        transactions: [
          {
            id: 'tx-bad-date',
            account_id: 'acc-1200',
            transaction_date: badDate,
          },
        ],
      },
    });
    assert.equal(res.statusCode, 400, `Expected 400 for transaction_date=${badDate}`);
  }

  await app.close();
});

test('normalizeSyncRow preserves YYYY-MM-DD transaction_date and HH:MM:SS transaction_time from PG Date objects', () => {
  const nov26 = new Date(2026, 10, 26); // local midnight 2026-11-26
  assert.equal(formatPgDateOnly(nov26), '2026-11-26');
  assert.equal(formatPgDateOnly('2026-11-26T00:00:00.000Z'), '2026-11-26');
  assert.equal(formatPgTimeOnly('14:35:20.123456'), '14:35:20');

  const normalized = normalizeSyncRow('transactions', {
    id: 'tx-nov26',
    amount: '1500.50',
    transaction_date: nov26,
    transaction_time: '09:15:00.000',
  });
  assert.equal(normalized.amount, 1500.5);
  assert.equal(normalized.transaction_date, '2026-11-26');
  assert.equal(normalized.transaction_time, '09:15:00');
});

test('Deleting a wallet or transaction cascades linked transactions and deletes receipts from backend storage', async () => {
  const { app, otpDelivery, uploadDir } = await setupTestApp();

  await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: { channel: 'email', target: 'cascade@elvyntra.com', purpose: 'signup' },
  });
  const code = otpDelivery.sent.at(-1)!.code;
  const reg = await app.inject({
    method: 'POST',
    url: '/v1/auth/register',
    payload: {
      displayName: 'Cascade User',
      email: 'cascade@elvyntra.com',
      password: 'Password123!',
      otpChannel: 'email',
      otpCode: code,
    },
  });
  const token = reg.json().accessToken as string;
  const headers = { authorization: `Bearer ${token}` };

  const now = new Date().toISOString();
  await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers,
    payload: {
      accounts: [
        { id: 'w-keep', name: 'Keep Wallet', type: 'Bank', balance: 1000, created_at: now, updated_at: now },
        { id: 'w-del', name: 'Delete Wallet', type: 'Cash', balance: 500, created_at: now, updated_at: now },
      ],
      transactions: [
        {
          id: 'tx-keep',
          account_id: 'w-keep',
          type: 'income',
          amount: 1000,
          transaction_date: '2026-11-26',
          transaction_time: '10:00:00',
          created_at: now,
          updated_at: now,
        },
        {
          id: 'tx-del-1',
          account_id: 'w-del',
          type: 'expense',
          amount: 200,
          transaction_date: '2026-11-26',
          transaction_time: '11:00:00',
          created_at: now,
          updated_at: now,
        },
        {
          id: 'tx-del-2',
          account_id: 'w-del',
          type: 'income',
          amount: 700,
          transaction_date: '2026-11-27',
          transaction_time: '12:00:00',
          created_at: now,
          updated_at: now,
        },
      ],
    },
  });

  const presign = await app.inject({
    method: 'POST',
    url: '/v1/receipts/presign-upload',
    headers,
    payload: { accountId: 'w-del', year: '2026', month: 'November', transactionUuid: 'tx-del-1', ext: 'jpg' },
  });
  const receiptKey = presign.json().key as string;
  await app.inject({
    method: 'PUT',
    url: `/v1/receipts/upload?key=${encodeURIComponent(receiptKey)}`,
    headers: { ...headers, 'content-type': 'image/jpeg' },
    payload: Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x01, 0x02]),
  });

  const delWallet = await app.inject({
    method: 'DELETE',
    url: '/v1/data/accounts/w-del',
    headers,
  });
  assert.equal(delWallet.statusCode, 200);

  const accList = await app.inject({ method: 'GET', url: '/v1/data/accounts', headers });
  assert.equal(accList.json().items.length, 1);
  assert.equal(accList.json().items[0].id, 'w-keep');

  const txList = await app.inject({ method: 'GET', url: '/v1/data/transactions', headers });
  assert.equal(txList.json().items.length, 1);
  assert.equal(txList.json().items[0].id, 'tx-keep');

  const receiptPath = path.join(uploadDir, receiptKey);
  await assert.rejects(() => fs.stat(receiptPath));

  const pushDel = await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers,
    payload: { deletes: [{ table: 'transactions', id: 'tx-keep' }] },
  });
  assert.equal(pushDel.statusCode, 200);
  const txAfter = await app.inject({ method: 'GET', url: '/v1/data/transactions', headers });
  assert.equal(txAfter.json().items.length, 0);

  await fs.rm(uploadDir, { recursive: true, force: true });
  await app.close();
});

test('GET /v1/data/:table pagination, Brotli compression, x-request-id tracing, and /health/metrics p95', async () => {
  const { app, otpDelivery } = await setupTestApp();

  await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: { channel: 'email', target: 'perf@elvyntra.com', purpose: 'signup' },
  });
  const code = otpDelivery.sent.at(-1)!.code;
  const reg = await app.inject({
    method: 'POST',
    url: '/v1/auth/register',
    payload: {
      displayName: 'Perf User',
      email: 'perf@elvyntra.com',
      password: 'Password123!',
      otpChannel: 'email',
      otpCode: code,
    },
  });
  const token = reg.json().accessToken as string;
  const headers = { authorization: `Bearer ${token}` };

  const now = new Date().toISOString();
  await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers,
    payload: {
      accounts: [{ id: 'acc-p', name: 'Main', type: 'Cash', balance: 0, created_at: now, updated_at: now }],
      transactions: Array.from({ length: 15 }, (_, idx) => ({
        id: `tx-p-${idx}`,
        account_id: 'acc-p',
        type: 'expense',
        amount: 10 + idx,
        title: `Transaction description padding item number ${idx} for compression test`,
        description: 'Repeated descriptive content to ensure JSON payload exceeds 1KB threshold cleanly.',
        transaction_date: '2026-11-26',
        transaction_time: '12:00:00',
        created_at: now,
        updated_at: now,
      })),
    },
  });

  const page1 = await app.inject({
    method: 'GET',
    url: '/v1/data/transactions?limit=5&offset=0',
    headers,
  });
  assert.equal(page1.statusCode, 200);
  assert.equal(page1.json().items.length, 5);
  assert.equal(page1.json().total, 15);
  assert.equal(page1.json().hasMore, true);
  assert.ok(page1.headers['x-request-id']);

  const badPage = await app.inject({
    method: 'GET',
    url: '/v1/data/transactions?limit=10abc',
    headers,
  });
  assert.equal(badPage.statusCode, 400);

  const brRes = await app.inject({
    method: 'GET',
    url: '/v1/data/transactions',
    headers: { ...headers, 'accept-encoding': 'br, gzip' },
  });
  assert.equal(brRes.statusCode, 200);
  assert.equal(brRes.headers['content-encoding'], 'br');

  const metricsRes = await app.inject({ method: 'GET', url: '/health/metrics' });
  assert.equal(metricsRes.statusCode, 200);
  const metricsBody = metricsRes.json();
  assert.ok(Array.isArray(metricsBody.routes));
  assert.ok(metricsBody.routes.length > 0);
  assert.equal(typeof metricsBody.routes[0].p95Ms, 'number');

  await app.close();
});

test('Argon2id hashes passwords and still verifies legacy scrypt hashes', async () => {
  const argonHash = await hashPassword('MySecurePass123!');
  assert.ok(argonHash.startsWith('argon2id$m=19456,t=2,p=1$'));
  assert.equal(await verifyPassword('MySecurePass123!', argonHash), true);
  assert.equal(await verifyPassword('WrongPass', argonHash), false);

  // Legacy scrypt format verification
  const crypto = await import('node:crypto');
  const salt = '0123456789abcdef0123456789abcdef';
  const derived = crypto.scryptSync('LegacyPass!', salt, 64).toString('hex');
  const legacyHash = `scrypt$${salt}$${derived}`;
  assert.equal(await verifyPassword('LegacyPass!', legacyHash), true);
  assert.equal(await verifyPassword('Nope!', legacyHash), false);
});

test('CircuitBreaker trips OPEN, enters HALF_OPEN after cooldown, and recovers to CLOSED', async () => {
  const breaker = new CircuitBreaker({ name: 'test-dep', failureThreshold: 2, cooldownMs: 40 });
  assert.equal(breaker.currentState, 'CLOSED');

  const r1 = await breaker.execute(async () => { throw new Error('boom'); }, () => 'fb1');
  const r2 = await breaker.execute(async () => { throw new Error('boom'); }, () => 'fb2');
  assert.equal(r1, 'fb1');
  assert.equal(r2, 'fb2');
  assert.equal(breaker.currentState, 'OPEN');

  const r3 = await breaker.execute(async () => 'should-not-run', () => 'fb-open');
  assert.equal(r3, 'fb-open');

  await new Promise((r) => setTimeout(r, 55));
  assert.equal(breaker.currentState, 'HALF_OPEN');

  const r4 = await breaker.execute(async () => 'recovered', () => 'fb');
  assert.equal(r4, 'recovered');
  assert.equal(breaker.currentState, 'CLOSED');
});

test('CacheService stores/invalidates JSON and BackgroundJobQueue retries transient failures', async () => {
  const cache = new CacheService('');
  await cache.setJson('user:1:tx', [{ id: 'a' }], 30);
  assert.deepEqual(await cache.getJson('user:1:tx'), [{ id: 'a' }]);
  await cache.del('user:1:tx');
  assert.equal(await cache.getJson('user:1:tx'), null);

  const queue = new BackgroundJobQueue();
  let tries = 0;
  queue.enqueue('flaky-task', async () => {
    tries += 1;
    if (tries < 2) throw new Error('transient');
  }, { maxRetries: 3 });

  await queue.drain();
  assert.equal(tries, 2);
  assert.equal(queue.summary().completed, 1);
});

test('Idempotency-Key replays identical sync pushes, rejects conflicting payloads, and propagates W3C traceparent', async () => {
  const { app, otpDelivery } = await setupTestApp();

  await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/request',
    payload: { channel: 'email', target: 'idem@elvyntra.com', purpose: 'signup' },
  });
  const code = otpDelivery.sent.at(-1)!.code;
  const reg = await app.inject({
    method: 'POST',
    url: '/v1/auth/register',
    payload: {
      displayName: 'Idem User',
      email: 'idem@elvyntra.com',
      password: 'Password123!',
      otpChannel: 'email',
      otpCode: code,
    },
  });
  const token = reg.json().accessToken as string;
  const traceId = '4bf92f3577b34da6a3ce929d0e0e4736';
  const traceparent = `00-${traceId}-00f067aa0ba902b7-01`;

  const payload = {
    accounts: [{ id: 'idem-acc', name: 'Wallet', type: 'Cash', balance: 100 }],
  };

  const first = await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers: {
      authorization: `Bearer ${token}`,
      'idempotency-key': 'sync-key-1',
      traceparent,
    },
    payload,
  });
  assert.equal(first.statusCode, 200);
  assert.equal(first.headers['x-trace-id'], traceId);
  assert.ok(String(first.headers.traceparent).startsWith(`00-${traceId}-`));

  const replay = await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers: {
      authorization: `Bearer ${token}`,
      'idempotency-key': 'sync-key-1',
    },
    payload,
  });
  assert.equal(replay.statusCode, 200);
  assert.equal(replay.headers['x-idempotent-replay'], 'true');
  assert.equal(replay.json().syncedAt, first.json().syncedAt);

  const conflict = await app.inject({
    method: 'POST',
    url: '/v1/sync/push',
    headers: {
      authorization: `Bearer ${token}`,
      'idempotency-key': 'sync-key-1',
    },
    payload: {
      accounts: [{ id: 'idem-acc', name: 'Different Wallet', type: 'Bank', balance: 999 }],
    },
  });
  assert.equal(conflict.statusCode, 409);
  assert.equal(conflict.json().error, 'IDEMPOTENCY_CONFLICT');

  await app.close();
});
