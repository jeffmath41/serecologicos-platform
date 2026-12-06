import { expect, test, type Page } from "@playwright/test";

const PASSWORD = "dev-only-Synthetic-1!";

async function devLogin(page: Page, email: string) {
  await page.goto("/login");
  await page.getByText("Acceso DEV con identidades sintéticas").click();
  await page.getByLabel("Correo").fill(email);
  await page.getByLabel("Contraseña").fill(PASSWORD);
  await page.getByRole("button", { name: "Entrar (DEV)" }).click();
  await expect(page.getByRole("heading", { name: "Panel" })).toBeVisible();
}

test("organization, modules (T25), roles matrix, profile and audit filters", async ({ page }) => {
  await devLogin(page, "admin.e2e@test.invalid");

  // Organization update is audited with before/after.
  await page.goto("/settings/organization");
  await page.getByLabel("Razón social").fill("Organización sintética SAS");
  await page.getByLabel("Motivo (obligatorio)").first().fill("Registrar razón social (prueba E2E)");
  await page.getByRole("button", { name: "Guardar cambios" }).click();
  await expect(page.getByText("Organización actualizada y auditada.")).toBeVisible();

  // Future modules are listed as unavailable; the select only offers Phase 01 modules.
  await expect(page.getByText("Base de conocimiento:")).toContainText("no disponible en la Fase 01");
  await expect(page.locator('select[name="key"]').locator("option")).toHaveCount(3);

  // T25: a disabled module is unreachable even by direct URL.
  await page.locator('select[name="key"]').selectOption("user_management");
  await page.locator('select[name="enabled"]').selectOption("false");
  await page.getByLabel("Motivo (obligatorio)").nth(1).fill("Prueba de módulo deshabilitado");
  await page.getByRole("button", { name: "Aplicar" }).click();
  await expect(page.getByText("Módulo actualizado y auditado.")).toBeVisible();
  const disabled = await page.goto("/settings/users");
  expect(disabled?.status()).toBe(404);
  await page.goto("/settings/organization");
  await page.locator('select[name="key"]').selectOption("user_management");
  await page.locator('select[name="enabled"]').selectOption("true");
  await page.getByLabel("Motivo (obligatorio)").nth(1).fill("Rehabilitar tras la prueba");
  await page.getByRole("button", { name: "Aplicar" }).click();
  await expect(page.getByText("Módulo actualizado y auditado.")).toBeVisible();
  expect((await page.goto("/settings/users"))?.status()).toBe(200);

  // Roles matrix is read from the database.
  await page.goto("/settings/roles");
  await expect(page.getByRole("columnheader", { name: /CHIEF_ARCHITECT/ })).toBeVisible();
  await expect(page.getByRole("rowheader", { name: /audit\.export/ })).toBeVisible();

  // Profile.
  await page.goto("/profile");
  await expect(page.getByRole("heading", { name: "Mi perfil" })).toBeVisible();
  await expect(page.getByText("admin.e2e@test.invalid")).toBeVisible();

  // Audit filters: by action, with change detail.
  await page.goto("/audit?action=ORGANIZATION.UPDATED");
  await expect(page.getByRole("cell", { name: "ORGANIZATION.UPDATED" })).toHaveCount(1);
  await page.getByText("Ver cambios").first().click();
  await expect(page.getByText(/Organización sintética SAS/)).toBeVisible();
  await page.goto("/audit?action=SETTINGS.UPDATED");
  await expect(page.getByRole("cell", { name: "SETTINGS.UPDATED" })).toHaveCount(2);
  // ORG_ADMIN cannot export audit (SPEC §9).
  await expect(page.getByText("Tu rol no permite exportar auditoría.")).toBeVisible();
});

test("T36: authenticated pages and API responses are not cacheable by shared caches", async ({ page }) => {
  await devLogin(page, "admin.e2e@test.invalid");
  for (const path of ["/dashboard", "/audit", "/settings/organization", "/api/v1/me"]) {
    const res = await page.goto(path);
    const cc = (res?.headers()["cache-control"] ?? "").toLowerCase();
    expect(cc, `${path} cache-control`).toMatch(/private|no-store/);
    expect(cc, `${path} cache-control`).not.toMatch(/\bpublic\b|s-maxage/);
  }
});

test("S-03: nonce-based CSP is enforced and the app runs without violations", async ({ page }) => {
  const violations: string[] = [];
  page.on("console", (m) => { if (/Content Security Policy|Refused to/i.test(m.text())) violations.push(m.text()); });
  const login = await page.goto("/login");
  const csp = login?.headers()["content-security-policy"] ?? "";
  expect(csp).toMatch(/script-src 'self' 'nonce-[A-Za-z0-9+/=]+' 'strict-dynamic'/);
  expect(csp).toContain("frame-ancestors 'none'");
  expect(csp).not.toContain("unsafe-inline");
  const nonce = /'nonce-([^']+)'/.exec(csp)?.[1];
  const second = (await page.request.get("/login")).headers()["content-security-policy"] ?? "";
  expect(/'nonce-([^']+)'/.exec(second)?.[1]).not.toBe(nonce);
  await devLogin(page, "admin.e2e@test.invalid");
  for (const path of ["/projects", "/audit", "/settings/organization", "/settings/roles", "/profile", "/system"]) {
    await page.goto(path);
    await expect(page.locator("h1")).toBeVisible();
  }
  expect(await page.locator("script[nonce]").count()).toBeGreaterThan(0);
  expect(await page.locator("script:not([nonce])").count()).toBe(0);
  // Client-side navigation still works (scripts loaded under the nonce).
  await page.getByRole("link", { name: "Proyectos" }).click();
  await expect(page.getByRole("heading", { name: "Proyectos" })).toBeVisible();
  expect(violations).toEqual([]);
});
