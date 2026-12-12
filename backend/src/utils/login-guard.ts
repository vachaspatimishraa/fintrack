interface AttemptState {
  failures: number;
  lockedUntilMs: number;
}

/**
 * In-memory per-identifier/IP brute-force lockout guard for password login endpoints.
 */
export class LoginAttemptGuard {
  private readonly attempts = new Map<string, AttemptState>();

  constructor(
    private readonly maxAttempts: number = 5,
    private readonly lockoutMs: number = 5 * 60 * 1000,
  ) {}

  checkBlocked(key: string): { blocked: false } | { blocked: true; retryAfterSeconds: number } {
    const state = this.attempts.get(key);
    if (!state) return { blocked: false };
    const now = Date.now();
    if (state.lockedUntilMs > now) {
      return {
        blocked: true,
        retryAfterSeconds: Math.max(1, Math.ceil((state.lockedUntilMs - now) / 1000)),
      };
    }
    if (state.lockedUntilMs > 0 && state.lockedUntilMs <= now) {
      this.attempts.delete(key);
    }
    return { blocked: false };
  }

  recordFailure(key: string): void {
    const now = Date.now();
    const existing = this.attempts.get(key);
    const nextFailures = existing && existing.lockedUntilMs <= now ? existing.failures + 1 : 1;
    if (nextFailures >= this.maxAttempts) {
      this.attempts.set(key, {
        failures: nextFailures,
        lockedUntilMs: now + this.lockoutMs,
      });
    } else {
      this.attempts.set(key, {
        failures: nextFailures,
        lockedUntilMs: 0,
      });
    }
  }

  clear(key: string): void {
    this.attempts.delete(key);
  }
}
