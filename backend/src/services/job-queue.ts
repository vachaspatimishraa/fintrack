import crypto from 'node:crypto';

export type JobStatus = 'pending' | 'running' | 'completed' | 'failed';

export interface BackgroundJobRecord {
  id: string;
  name: string;
  status: JobStatus;
  attempts: number;
  maxRetries: number;
  lastError?: string;
  createdAt: string;
  updatedAt: string;
}

interface InternalJob extends BackgroundJobRecord {
  handler: () => Promise<void>;
}

/**
 * Lightweight background job queue with retry cap, backoff, and status summary
 * so non-critical heavy work (receipt cleanup, notifications) never blocks API responses.
 */
export class BackgroundJobQueue {
  private readonly jobs: InternalJob[] = [];
  private readonly maxHistory = 200;
  private isDraining = false;

  enqueue(name: string, handler: () => Promise<void>, options?: { maxRetries?: number }): string {
    const now = new Date().toISOString();
    const id = crypto.randomUUID();
    const job: InternalJob = {
      id,
      name,
      status: 'pending',
      attempts: 0,
      maxRetries: options?.maxRetries ?? 3,
      createdAt: now,
      updatedAt: now,
      handler,
    };
    if (this.jobs.length >= this.maxHistory) {
      const completedIdx = this.jobs.findIndex((j) => j.status === 'completed' || j.status === 'failed');
      if (completedIdx >= 0) this.jobs.splice(completedIdx, 1);
    }
    this.jobs.push(job);
    queueMicrotask(() => {
      void this.drain();
    });
    return id;
  }

  async drain(): Promise<void> {
    if (this.isDraining) return;
    this.isDraining = true;
    try {
      while (true) {
        const next = this.jobs.find((j) => j.status === 'pending');
        if (!next) break;
        next.status = 'running';
        next.attempts += 1;
        next.updatedAt = new Date().toISOString();
        try {
          await next.handler();
          next.status = 'completed';
          next.lastError = undefined;
          next.updatedAt = new Date().toISOString();
        } catch (err) {
          next.lastError = err instanceof Error ? err.message : String(err);
          next.updatedAt = new Date().toISOString();
          if (next.attempts < next.maxRetries) {
            next.status = 'pending';
            await new Promise((r) => setTimeout(r, 20 * next.attempts));
          } else {
            next.status = 'failed';
          }
        }
      }
    } finally {
      this.isDraining = false;
    }
  }

  summary(): {
    pending: number;
    running: number;
    completed: number;
    failed: number;
    recent: BackgroundJobRecord[];
  } {
    let pending = 0;
    let running = 0;
    let completed = 0;
    let failed = 0;
    for (const j of this.jobs) {
      if (j.status === 'pending') pending += 1;
      else if (j.status === 'running') running += 1;
      else if (j.status === 'completed') completed += 1;
      else failed += 1;
    }
    return {
      pending,
      running,
      completed,
      failed,
      recent: this.jobs.slice(-25).map(({ handler: _h, ...meta }) => meta),
    };
  }
}
