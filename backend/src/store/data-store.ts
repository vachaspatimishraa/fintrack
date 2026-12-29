import type {
  AdminStats,
  AdminUserSummary,
  OtpChannel,
  OtpCodeRecord,
  OtpPurpose,
  RefreshTokenRecord,
  SyncBatchPayload,
  SyncEntityTable,
  SyncPullResult,
  UserRecord,
} from '../types/models.js';

export interface CreateUserInput {
  email?: string | null;
  phone?: string | null;
  passwordHash?: string | null;
  googleSub?: string | null;
  displayName?: string;
  avatarUrl?: string | null;
  emailVerified?: boolean;
  phoneVerified?: boolean;
}

export interface UpdateUserInput {
  email?: string | null;
  phone?: string | null;
  passwordHash?: string | null;
  googleSub?: string | null;
  displayName?: string;
  avatarUrl?: string | null;
  emailVerified?: boolean;
  phoneVerified?: boolean;
}

export interface CreateOtpInput {
  channel: OtpChannel;
  target: string;
  purpose: OtpPurpose;
  codeHash: string;
  expiresAt: Date;
}

export interface FinTrackStore {
  findUserById(id: string): Promise<UserRecord | null>;
  findUserByEmail(email: string): Promise<UserRecord | null>;
  findUserByPhone(phone: string): Promise<UserRecord | null>;
  findUserByGoogleSub(googleSub: string): Promise<UserRecord | null>;
  createUser(input: CreateUserInput): Promise<UserRecord>;
  updateUser(id: string, patch: UpdateUserInput): Promise<UserRecord | null>;
  deleteUserCascade(id: string): Promise<void>;
  listUsersForAdmin(options?: {
    search?: string;
    limit?: number;
    offset?: number;
  }): Promise<{ users: AdminUserSummary[]; total: number }>;
  getAdminStats(): Promise<AdminStats>;

  createOtp(input: CreateOtpInput): Promise<OtpCodeRecord>;
  findLatestActiveOtp(
    channel: OtpChannel,
    target: string,
    purpose: OtpPurpose,
  ): Promise<OtpCodeRecord | null>;
  incrementOtpAttempts(otpId: string): Promise<number>;
  markOtpConsumed(otpId: string): Promise<void>;

  createRefreshToken(userId: string, tokenHash: string, expiresAt: Date): Promise<RefreshTokenRecord>;
  findRefreshTokenByHash(tokenHash: string): Promise<RefreshTokenRecord | null>;
  revokeRefreshTokenById(id: string): Promise<void>;
  deleteRefreshTokenById(id: string): Promise<void>;
  revokeAllUserRefreshTokens(userId: string): Promise<void>;
  purgeExpiredAuthArtifacts(): Promise<{ deletedOtps: number; deletedRefreshTokens: number }>;

  pushSyncBatch(userId: string, batch: SyncBatchPayload): Promise<void>;
  pullSyncDelta(
    userId: string,
    sinceIso: string | null,
    options?: { limit?: number },
  ): Promise<SyncPullResult>;
  listTable(userId: string, table: SyncEntityTable): Promise<Array<Record<string, unknown>>>;
  upsertTableRow(
    userId: string,
    table: SyncEntityTable,
    payload: Record<string, unknown>,
  ): Promise<Record<string, unknown>>;
  deleteTableRow(userId: string, table: SyncEntityTable, id: string, soft: boolean): Promise<void>;
}
