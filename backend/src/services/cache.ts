import net from 'node:net';
import tls from 'node:tls';
import { CircuitBreaker } from '../utils/circuit-breaker.js';

interface MemoryEntry {
  value: string;
  expiresAtMs: number;
}

/** Minimal zero-dependency RESP2 command sender for Redis/Valkey/Upstash. */
function encodeRespCommand(args: string[]): string {
  let out = `*${args.length}\r\n`;
  for (const arg of args) {
    const byteLen = Buffer.byteLength(arg, 'utf8');
    out += `$${byteLen}\r\n${arg}\r\n`;
  }
  return out;
}

function sendRedisCommand(redisUrl: string, args: string[], timeoutMs = 1500): Promise<string | null> {
  return new Promise((resolve, reject) => {
    let parsed: URL;
    try {
      parsed = new URL(redisUrl);
    } catch (err) {
      reject(err);
      return;
    }

    const useTls = parsed.protocol === 'rediss:';
    const port = parsed.port ? Number(parsed.port) : 6379;
    const host = parsed.hostname;
    const password = parsed.password ? decodeURIComponent(parsed.password) : '';
    const db = parsed.pathname && parsed.pathname.length > 1 ? parsed.pathname.slice(1) : '';

    const socket = useTls
      ? tls.connect({ host, port, servername: host })
      : net.createConnection({ host, port });

    const queue: string[][] = [];
    if (password) {
      queue.push(parsed.username ? ['AUTH', decodeURIComponent(parsed.username), password] : ['AUTH', password]);
    }
    if (db && /^\d+$/.test(db) && db !== '0') {
      queue.push(['SELECT', db]);
    }
    queue.push(args);

    let settled = false;
    let buffer = '';
    let responses = 0;

    const finish = (err: Error | null, value: string | null = null) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      socket.destroy();
      if (err) reject(err);
      else resolve(value);
    };

    const timer = setTimeout(() => finish(new Error('Redis command timeout')), timeoutMs);

    socket.on('error', (err) => finish(err));
    socket.on('connect', () => {
      socket.write(queue.map(encodeRespCommand).join(''));
    });

    socket.on('data', (chunk) => {
      buffer += chunk.toString('utf8');
      while (responses < queue.length) {
        const parsedLine = readRespValue(buffer);
        if (!parsedLine) break;
        buffer = parsedLine.rest;
        responses += 1;
        if (parsedLine.isError) {
          finish(new Error(parsedLine.value ?? 'Redis error'));
          return;
        }
        if (responses === queue.length) {
          finish(null, parsedLine.value);
          return;
        }
      }
    });
  });
}

function readRespValue(input: string): { value: string | null; rest: string; isError?: boolean } | null {
  const nlIdx = input.indexOf('\r\n');
  if (nlIdx === -1) return null;
  const prefix = input[0];
  const line = input.slice(1, nlIdx);
  const afterLine = input.slice(nlIdx + 2);

  if (prefix === '+' || prefix === ':') {
    return { value: line, rest: afterLine };
  }
  if (prefix === '-') {
    return { value: line, rest: afterLine, isError: true };
  }
  if (prefix === '$') {
    const len = Number(line);
    if (len === -1) return { value: null, rest: afterLine };
    if (Buffer.byteLength(afterLine, 'utf8') < len + 2) return null;
    const buf = Buffer.from(afterLine, 'utf8');
    const val = buf.subarray(0, len).toString('utf8');
    const rest = buf.subarray(len + 2).toString('utf8');
    return { value: val, rest };
  }
  if (prefix === '*') {
    return { value: line, rest: afterLine };
  }
  return { value: line, rest: afterLine };
}

/**
 * Cache layer backed by Redis when REDIS_URL is configured (protected by a
 * CircuitBreaker), with bounded in-memory TTL fallback so downtime never breaks reads.
 */
export class CacheService {
  private readonly redisUrl: string;
  private readonly memory = new Map<string, MemoryEntry>();
  private readonly maxMemoryEntries = 500;
  private readonly breaker = new CircuitBreaker({
    name: 'redis-cache',
    failureThreshold: 3,
    cooldownMs: 30_000,
  });

  constructor(redisUrl: string = '') {
    this.redisUrl = redisUrl.trim();
  }

  get isRedisEnabled(): boolean {
    return this.redisUrl.length > 0;
  }

  get circuitState() {
    return this.breaker.currentState;
  }

  async getJson<T>(key: string): Promise<T | null> {
    if (this.redisUrl) {
      const raw = await this.breaker.execute(
        () => sendRedisCommand(this.redisUrl, ['GET', key]),
        () => this.getMemory(key),
      );
      if (!raw) return null;
      try {
        return JSON.parse(raw) as T;
      } catch {
        return null;
      }
    }

    const raw = this.getMemory(key);
    if (!raw) return null;
    try {
      return JSON.parse(raw) as T;
    } catch {
      return null;
    }
  }

  async setJson(key: string, value: unknown, ttlSeconds: number): Promise<void> {
    const encoded = JSON.stringify(value);
    this.setMemory(key, encoded, ttlSeconds);
    if (!this.redisUrl) return;
    await this.breaker.execute(
      () => sendRedisCommand(this.redisUrl, ['SET', key, encoded, 'EX', String(Math.max(1, Math.floor(ttlSeconds)))]),
      () => null,
    );
  }

  async del(key: string): Promise<void> {
    this.memory.delete(key);
    if (!this.redisUrl) return;
    await this.breaker.execute(
      () => sendRedisCommand(this.redisUrl, ['DEL', key]),
      () => null,
    );
  }

  async delByPrefix(prefix: string): Promise<void> {
    for (const key of this.memory.keys()) {
      if (key.startsWith(prefix)) {
        this.memory.delete(key);
      }
    }
    if (!this.redisUrl) return;
    await this.breaker.execute(
      async () => {
        await sendRedisCommand(this.redisUrl, ['DEL', prefix]);
        return null;
      },
      () => null,
    );
  }

  private getMemory(key: string): string | null {
    const entry = this.memory.get(key);
    if (!entry) return null;
    if (Date.now() > entry.expiresAtMs) {
      this.memory.delete(key);
      return null;
    }
    return entry.value;
  }

  private setMemory(key: string, value: string, ttlSeconds: number): void {
    if (this.memory.size >= this.maxMemoryEntries && !this.memory.has(key)) {
      const oldest = this.memory.keys().next().value;
      if (oldest !== undefined) this.memory.delete(oldest);
    }
    this.memory.set(key, {
      value,
      expiresAtMs: Date.now() + ttlSeconds * 1000,
    });
  }
}
