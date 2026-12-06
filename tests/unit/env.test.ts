import { describe, expect, it } from "vitest";
import { loadServerEnv } from "../../apps/web/src/lib/env";

describe("loadServerEnv", () => {
  it("applies safe defaults", () => {
    const env = loadServerEnv({});
    expect(env.APP_ENV).toBe("development");
    expect(env.WORKER_ENABLED).toBe("false");
    expect(env.AI_ENABLED).toBe("false");
  });

  it("rejects enabling AI in phase 01", () => {
    expect(() => loadServerEnv({ AI_ENABLED: "true" })).toThrow(/AI_ENABLED/);
  });

  it("rejects unknown environments without echoing values", () => {
    expect(() => loadServerEnv({ APP_ENV: "secret-prod" })).toThrow(/^Invalid server environment: APP_ENV$/);
  });
});
