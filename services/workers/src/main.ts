import { hostname } from "node:os";
import pg from "pg";
import { runLoop } from "./worker.ts";

function log(event: string, fields: Record<string, unknown>) {
  console.log(JSON.stringify({ timestamp: new Date().toISOString(), level: "info", service: "worker", event, ...fields }));
}

const enabled = process.env.WORKER_ENABLED === "true";
if (!enabled) {
  log("worker.disabled", { reason: "WORKER_ENABLED is not true" });
  process.exit(0);
}
const connectionString = process.env.WORKER_DATABASE_URL;
if (!connectionString) {
  console.error(JSON.stringify({ level: "error", service: "worker", event: "worker.misconfigured", missing: "WORKER_DATABASE_URL" }));
  process.exit(1);
}
const maxConcurrency = Math.min(Math.max(Number(process.env.WORKER_MAX_CONCURRENCY ?? 2), 1), 8);
const pool = new pg.Pool({ connectionString, max: maxConcurrency + 1 });
const controller = new AbortController();
for (const sig of ["SIGINT", "SIGTERM"] as const) process.on(sig, () => controller.abort());

const workerId = `${hostname()}-${process.pid}`;
log("worker.started", { worker_id: workerId, max_concurrency: maxConcurrency });
await runLoop(pool, { workerId, leaseSeconds: 30, maxConcurrency, pollMs: 1000, log }, controller.signal);
await pool.end();
log("worker.stopped", { worker_id: workerId });
