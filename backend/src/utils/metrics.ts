export interface RouteLatencySummary {
  route: string;
  count: number;
  errorCount: number;
  errorRate: number;
  avgMs: number;
  p50Ms: number;
  p95Ms: number;
  p99Ms: number;
}

const DEFAULT_WINDOW_SIZE = 500;

class RouteLatencyBucket {
  private readonly samples: number[] = [];
  private count = 0;
  private errorCount = 0;

  record(durationMs: number, isError: boolean, windowSize: number): void {
    this.count += 1;
    if (isError) this.errorCount += 1;
    if (this.samples.length >= windowSize) {
      this.samples.shift();
    }
    this.samples.push(durationMs);
  }

  summarize(route: string): RouteLatencySummary {
    const sorted = [...this.samples].sort((a, b) => a - b);
    const len = sorted.length;
    const sum = sorted.reduce((acc, v) => acc + v, 0);
    const percentile = (p: number): number => {
      if (len === 0) return 0;
      const idx = Math.min(len - 1, Math.max(0, Math.ceil((p / 100) * len) - 1));
      return Number(sorted[idx].toFixed(2));
    };

    return {
      route,
      count: this.count,
      errorCount: this.errorCount,
      errorRate: this.count === 0 ? 0 : Number((this.errorCount / this.count).toFixed(4)),
      avgMs: len === 0 ? 0 : Number((sum / len).toFixed(2)),
      p50Ms: percentile(50),
      p95Ms: percentile(95),
      p99Ms: percentile(99),
    };
  }
}

export class LatencyMetricsCollector {
  private readonly buckets = new Map<string, RouteLatencyBucket>();

  constructor(private readonly windowSize: number = DEFAULT_WINDOW_SIZE) {}

  record(routeKey: string, durationMs: number, statusCode: number): void {
    let bucket = this.buckets.get(routeKey);
    if (!bucket) {
      bucket = new RouteLatencyBucket();
      this.buckets.set(routeKey, bucket);
    }
    bucket.record(durationMs, statusCode >= 500, this.windowSize);
  }

  snapshot(): {
    windowSize: number;
    generatedAt: string;
    routes: RouteLatencySummary[];
  } {
    const routes = Array.from(this.buckets.entries())
      .map(([route, bucket]) => bucket.summarize(route))
      .sort((a, b) => b.p95Ms - a.p95Ms);

    return {
      windowSize: this.windowSize,
      generatedAt: new Date().toISOString(),
      routes,
    };
  }
}
