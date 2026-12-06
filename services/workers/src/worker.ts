import type { Pool } from "pg";
import { HANDLERS, JobError } from "./handlers.ts";

export interface WorkerOptions {
  workerId: string;
  leaseSeconds: number;
  maxConcurrency: number;
  pollMs: number;
  log?: (event: string, fields: Record<string, unknown>) => void;
}

interface ClaimedJob {
  id: string;
  job_type: string;
  payload: Record<string, unknown>;
  attempt: number;
  lease_token: string;
}

/** Claims and runs at most one job. Returns the final status reported by the database, or null if idle. */
export async function runOnce(pool: Pool, opts: WorkerOptions): Promise<string | null> {
  const log = opts.log ?? (() => {});
  const claim = await pool.query<{ job: ClaimedJob | null }>("SELECT private.claim_job($1, $2) AS job", [opts.workerId, opts.leaseSeconds]);
  const job = claim.rows[0]?.job;
  if (!job) return null;
  log("job.started", { job_id: job.id, job_type: job.job_type, attempt: job.attempt });

  const handler = HANDLERS[job.job_type];
  let cancelRequested = false;
  const heartbeat = setInterval(async () => {
    const r = await pool.query<{ s: string }>("SELECT private.heartbeat_job($1, $2, $3) AS s", [job.id, job.lease_token, opts.leaseSeconds]).catch(() => null);
    if (r?.rows[0]?.s === "cancel_requested") cancelRequested = true;
  }, Math.max(1000, (opts.leaseSeconds * 1000) / 3));

  let outcome: { status: "completed" | "failed" | "cancelled"; result?: Record<string, unknown>; code?: string; retryable?: boolean };
  try {
    if (!handler) throw new JobError("UNKNOWN_JOB_TYPE", false);
    const result = await handler(job.payload, { attempt: job.attempt, ping: async () => { await pool.query("SELECT 1"); } });
    outcome = cancelRequested ? { status: "cancelled" } : { status: "completed", result };
  } catch (error) {
    const e = error instanceof JobError ? error : new JobError("HANDLER_ERROR", true);
    outcome = { status: "failed", code: e.code, retryable: e.retryable };
  } finally {
    clearInterval(heartbeat);
  }
  const fin = await pool.query<{ s: string }>("SELECT private.finish_job($1, $2, $3, $4, $5, $6) AS s", [
    job.id, job.lease_token, outcome.status, outcome.result ?? null, outcome.code ?? null, outcome.retryable ?? false,
  ]);
  const status = fin.rows[0]?.s ?? "lease_lost";
  log("job.finished", { job_id: job.id, job_type: job.job_type, attempt: job.attempt, result: status, error_code: outcome.code });
  return status;
}

/** Polling loop with bounded concurrency; stops cleanly on signal. */
export async function runLoop(pool: Pool, opts: WorkerOptions, signal: AbortSignal): Promise<void> {
  const running = new Set<Promise<unknown>>();
  while (!signal.aborted) {
    await pool.query("SELECT private.worker_heartbeat($1)", [opts.workerId]);
    while (running.size < opts.maxConcurrency && !signal.aborted) {
      const p = runOnce(pool, opts);
      running.add(p);
      const status = await p.finally(() => running.delete(p)).catch((e: unknown) => {
        opts.log?.("job.error", { message: e instanceof Error ? e.message.slice(0, 200) : "unknown" });
        return null;
      });
      if (status === null) break;
    }
    await new Promise((r) => setTimeout(r, opts.pollMs));
  }
  await Promise.allSettled(running);
  await pool.query("SELECT private.worker_stop($1)", [opts.workerId]).catch(() => {});
}
