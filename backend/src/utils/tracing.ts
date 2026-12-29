import crypto from 'node:crypto';
import { CircuitBreaker } from './circuit-breaker.js';

export interface TraceContext {
  traceId: string;
  spanId: string;
  parentSpanId?: string;
  sampled: boolean;
}

export interface SpanRecord {
  traceId: string;
  spanId: string;
  parentSpanId?: string;
  name: string;
  startTimeUnixNano: string;
  endTimeUnixNano: string;
  statusCode: 'OK' | 'ERROR';
  attributes: Record<string, string | number | boolean>;
}

const TRACEPARENT_RE = /^00-([0-9a-f]{32})-([0-9a-f]{16})-([0-9a-f]{2})$/i;

export function parseOrCreateTraceContext(headerValue?: string | string[]): TraceContext {
  const raw = Array.isArray(headerValue) ? headerValue[0] : headerValue;
  if (raw) {
    const match = TRACEPARENT_RE.exec(raw.trim());
    if (match) {
      const traceId = match[1].toLowerCase();
      const parentSpanId = match[2].toLowerCase();
      const flags = parseInt(match[3], 16);
      if (traceId !== '0'.repeat(32) && parentSpanId !== '0'.repeat(16)) {
        return {
          traceId,
          spanId: crypto.randomBytes(8).toString('hex'),
          parentSpanId,
          sampled: (flags & 0x01) === 1,
        };
      }
    }
  }

  return {
    traceId: crypto.randomBytes(16).toString('hex'),
    spanId: crypto.randomBytes(8).toString('hex'),
    sampled: true,
  };
}

export function formatTraceparent(ctx: TraceContext): string {
  const flags = ctx.sampled ? '01' : '00';
  return `00-${ctx.traceId}-${ctx.spanId}-${flags}`;
}

/**
 * Lightweight OpenTelemetry-compatible span collector with non-blocking OTLP HTTP export.
 * Fails silently via a circuit breaker when no collector is configured or reachable.
 */
export class TraceExporter {
  private readonly otlpEndpoint: string;
  private readonly breaker = new CircuitBreaker({
    name: 'otel-exporter',
    failureThreshold: 3,
    cooldownMs: 60_000,
  });
  private readonly recentSpans: SpanRecord[] = [];
  private readonly maxRecentSpans = 200;

  constructor(otlpEndpoint: string = '') {
    this.otlpEndpoint = otlpEndpoint.trim().replace(/\/$/, '');
  }

  recordSpan(span: SpanRecord): void {
    if (this.recentSpans.length >= this.maxRecentSpans) {
      this.recentSpans.shift();
    }
    this.recentSpans.push(span);

    if (!this.otlpEndpoint) return;
    void this.exportOtlpSpan(span);
  }

  getRecentSpans(): SpanRecord[] {
    return [...this.recentSpans];
  }

  private async exportOtlpSpan(span: SpanRecord): Promise<void> {
    await this.breaker.execute(
      async () => {
        const controller = new AbortController();
        const timer = setTimeout(() => controller.abort(), 3000);
        try {
          const url = this.otlpEndpoint.endsWith('/v1/traces')
            ? this.otlpEndpoint
            : `${this.otlpEndpoint}/v1/traces`;
          await fetch(url, {
            method: 'POST',
            headers: { 'content-type': 'application/json' },
            signal: controller.signal,
            body: JSON.stringify({
              resourceSpans: [
                {
                  resource: {
                    attributes: [
                      { key: 'service.name', value: { stringValue: 'fintrack-backend' } },
                    ],
                  },
                  scopeSpans: [
                    {
                      scope: { name: 'fintrack-http' },
                      spans: [
                        {
                          traceId: span.traceId,
                          spanId: span.spanId,
                          parentSpanId: span.parentSpanId ?? '',
                          name: span.name,
                          kind: 2,
                          startTimeUnixNano: span.startTimeUnixNano,
                          endTimeUnixNano: span.endTimeUnixNano,
                          status: { code: span.statusCode === 'ERROR' ? 2 : 1 },
                          attributes: Object.entries(span.attributes).map(([key, val]) => ({
                            key,
                            value:
                              typeof val === 'number'
                                ? { doubleValue: val }
                                : typeof val === 'boolean'
                                  ? { boolValue: val }
                                  : { stringValue: val },
                          })),
                        },
                      ],
                    },
                  ],
                },
              ],
            }),
          });
        } finally {
          clearTimeout(timer);
        }
      },
      () => undefined,
    );
  }
}
