export type OtpChannel = 'email' | 'phone';
export type OtpPurpose = 'signup' | 'login' | 'reset_password' | 'verify_contact';

export interface UserRecord {
  id: string;
  email: string | null;
  phone: string | null;
  passwordHash: string | null;
  googleSub: string | null;
  displayName: string;
  avatarUrl: string | null;
  emailVerified: boolean;
  phoneVerified: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface PublicUser {
  id: string;
  email: string | null;
  phone: string | null;
  displayName: string;
  avatarUrl: string | null;
  emailVerified: boolean;
  phoneVerified: boolean;
}

export interface AdminUserSummary extends PublicUser {
  hasPassword: boolean;
  hasGoogle: boolean;
  createdAt: string;
  updatedAt: string;
  accountsCount: number;
  transactionsCount: number;
  budgetsCount: number;
  goalsCount: number;
  activeSessionsCount: number;
}

export interface AdminStats {
  totalUsers: number;
  verifiedEmails: number;
  googleUsers: number;
  totalAccounts: number;
  totalTransactions: number;
  totalBudgets: number;
  totalGoals: number;
}

export interface OtpCodeRecord {
  id: string;
  channel: OtpChannel;
  target: string;
  purpose: OtpPurpose;
  codeHash: string;
  expiresAt: string;
  attempts: number;
  consumedAt: string | null;
  createdAt: string;
}

export interface RefreshTokenRecord {
  id: string;
  userId: string;
  tokenHash: string;
  expiresAt: string;
  revokedAt: string | null;
  createdAt: string;
}

export type SyncEntityTable =
  | 'accounts'
  | 'categories'
  | 'budgets'
  | 'goals'
  | 'transactions';

export interface SyncBatchPayload {
  accounts?: Array<Record<string, unknown>>;
  categories?: Array<Record<string, unknown>>;
  budgets?: Array<Record<string, unknown>>;
  goals?: Array<Record<string, unknown>>;
  transactions?: Array<Record<string, unknown>>;
  deletes?: Array<{ table: SyncEntityTable; id: string }>;
}

export interface SyncPullResult {
  serverTime: string;
  accounts: Array<Record<string, unknown>>;
  categories: Array<Record<string, unknown>>;
  budgets: Array<Record<string, unknown>>;
  goals: Array<Record<string, unknown>>;
  transactions: Array<Record<string, unknown>>;
  hasMore?: boolean;
  nextCursor?: string | null;
}

export function toPublicUser(user: UserRecord): PublicUser {
  return {
    id: user.id,
    email: user.email,
    phone: user.phone,
    displayName: user.displayName,
    avatarUrl: user.avatarUrl,
    emailVerified: user.emailVerified,
    phoneVerified: user.phoneVerified,
  };
}
