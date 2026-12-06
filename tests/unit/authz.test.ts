import { describe, expect, it, vi } from "vitest";
import { requirePermission, resolveContext, type AuthzClient } from "../../apps/web/src/server/auth/permissions";
import { ApiError, errorResponse, fromRpcCode } from "../../apps/web/src/server/http/errors";
import { redact } from "../../apps/web/src/server/http/logger";

const ORG = "0a000000-0000-0000-0000-000000000000";
const PROJECT = "9a000000-0000-0000-0000-000000000001";

function fakeClient(user: { id: string } | null, allowed: unknown, rpcError: unknown = null) {
  const rpc = vi.fn(async () => ({ data: allowed, error: rpcError }));
  const client: AuthzClient = { auth: { getUser: async () => ({ data: { user }, error: null }) }, rpc };
  return { client, rpc };
}

describe("resolveContext", () => {
  it("rejects missing configuration and missing session", async () => {
    await expect(resolveContext(null, "r")).rejects.toMatchObject({ code: "NOT_CONFIGURED" });
    await expect(resolveContext(fakeClient(null, true).client, "r")).rejects.toMatchObject({ code: "UNAUTHENTICATED", status: 401 });
  });
});

describe("requirePermission", () => {
  it("asks the database about the session user only (no actor argument)", async () => {
    const { client, rpc } = fakeClient({ id: "u1" }, true);
    const ctx = await resolveContext(client, "r");
    await requirePermission(ctx, { organizationId: ORG, projectId: PROJECT }, "project.update");
    expect(rpc).toHaveBeenCalledWith("check_permission", { p_organization_id: ORG, p_permission: "project.update", p_project_id: PROJECT });
    expect(JSON.stringify(rpc.mock.calls)).not.toContain("u1");
  });

  it("denies by default: false, null or errors never grant access", async () => {
    for (const [allowed, err] of [[false, null], [null, null], ["true", null], [true, { message: "x" }]] as const) {
      const ctx = await resolveContext(fakeClient({ id: "u1" }, allowed, err).client, "r");
      await expect(requirePermission(ctx, { organizationId: ORG }, "project.create")).rejects.toBeInstanceOf(ApiError);
    }
  });

  it("hides project existence with 404 and rejects malformed ids before querying", async () => {
    const { client, rpc } = fakeClient({ id: "u1" }, false);
    const ctx = await resolveContext(client, "r");
    await expect(requirePermission(ctx, { organizationId: ORG, projectId: PROJECT }, "project.read")).rejects.toMatchObject({ status: 404 });
    rpc.mockClear();
    await expect(requirePermission(ctx, { organizationId: "1 OR 1=1" }, "project.read")).rejects.toMatchObject({ status: 422 });
    expect(rpc).not.toHaveBeenCalled();
  });
});

describe("error contract", () => {
  it("maps RPC codes to HTTP statuses", () => {
    expect(fromRpcCode("VERSION_CONFLICT").status).toBe(409);
    expect(fromRpcCode("NOT_FOUND").status).toBe(404);
    expect(fromRpcCode("SELF_ASSIGNMENT_DENIED").status).toBe(403);
    expect(fromRpcCode("INVALID_TRANSITION").status).toBe(422);
    expect(fromRpcCode("something unexpected").status).toBe(500);
  });

  it("never leaks internal details", async () => {
    const res = errorResponse(new Error('relation "x" violates constraint SELECT * FROM secret'), "req-1");
    const body = await res.json();
    expect(res.status).toBe(500);
    expect(body).toEqual({ error: { code: "INTERNAL_ERROR", message: "Ocurrió un error interno.", request_id: "req-1" } });
  });
});

describe("log redaction", () => {
  it("removes secrets, tokens and emails", () => {
    const out = JSON.stringify(redact({ access_token: "abc", nested: { email: "a@b.c" }, note: "Bearer eyJa.eyJb.sig" }));
    expect(out).not.toContain("abc");
    expect(out).not.toContain("a@b.c");
    expect(out).not.toContain("eyJa.eyJb.sig");
  });
});
