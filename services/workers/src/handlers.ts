/**
 * Allow-listed handlers for phase 01. No AI, no external calls, payloads are data only.
 * Handlers must be idempotent: the queue is at-least-once.
 */
export class JobError extends Error {
  readonly code: string;
  readonly retryable: boolean;
  constructor(code: string, retryable: boolean) {
    super(code);
    this.code = code;
    this.retryable = retryable;
  }
}

export interface JobContext {
  attempt: number;
  ping(): Promise<void>;
}

export type Handler = (payload: Record<string, unknown>, ctx: JobContext) => Promise<Record<string, unknown>>;

export const HANDLERS: Record<string, Handler> = {
  "system.health_check": async (_payload, ctx) => {
    await ctx.ping();
    return { database: "available" };
  },
  "system.test_execution": async (payload) => {
    const value = typeof payload.value === "number" ? payload.value : 0;
    return { echoed: value, doubled: value * 2 };
  },
  "system.test_failure": async () => {
    throw new JobError("TEST_FAILURE", false);
  },
  "system.test_retry": async (payload, ctx) => {
    const succeedOn = typeof payload.succeed_on_attempt === "number" ? payload.succeed_on_attempt : 2;
    if (ctx.attempt < succeedOn) throw new JobError("TEST_RETRYABLE", true);
    return { succeeded_on_attempt: ctx.attempt };
  },
};
