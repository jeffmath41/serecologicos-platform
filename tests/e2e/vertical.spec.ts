import { readFileSync } from "node:fs";
import { expect, test, type Page } from "@playwright/test";

const PASSWORD = "dev-only-Synthetic-1!";
const { ubt } = JSON.parse(readFileSync("tests/e2e/.state.json", "utf8")) as { ubt: string };

async function devLogin(page: Page, email: string) {
  await page.goto("/login");
  await page.getByText("Acceso DEV con identidades sintéticas").click();
  await page.getByLabel("Correo").fill(email);
  await page.getByLabel("Contraseña").fill(PASSWORD);
  await page.getByRole("button", { name: "Entrar (DEV)" }).click();
}

test("unauthenticated access to the app redirects to login", async ({ page }) => {
  await page.goto(`/projects/${ubt}`);
  await expect(page).toHaveURL(/\/login\?next=%2Fprojects%2F/);
});

test("vertical slice: login → UBT → audited edit → audit visible @responsive", async ({ page }) => {
  await devLogin(page, "admin.e2e@test.invalid");
  await expect(page.getByRole("heading", { name: "Panel" })).toBeVisible();
  await expect(page.getByText("Entorno DEVELOPMENT")).toBeVisible();
  await page.getByRole("link", { name: "UBT-EL-TUNAL" }).click();
  await expect(page.getByRole("heading", { name: /UBT-EL-TUNAL/ })).toBeVisible();
  await expect(page.getByText("Borrador (registro inicial)")).toBeVisible();
  await expect(page.getByText("Sin dato confirmado").first()).toBeVisible();
  await expect(page.getByText("Propuesta · no validada").first()).toBeVisible();

  const description = `Descripción E2E ${Date.now()}`;
  await page.getByLabel("Descripción").fill(description);
  await page.getByLabel("Motivo del cambio (obligatorio)").fill("Prueba E2E del flujo vertical");
  await page.getByRole("button", { name: "Guardar cambios" }).click();
  await expect(page.getByText("Cambio guardado y registrado en auditoría.")).toBeVisible();
  await page.reload();
  await expect(page.getByRole("definition").filter({ hasText: description })).toBeVisible();
  await expect(page.getByText(/PROJECT\.UPDATED.*Motivo: Prueba E2E del flujo vertical/).first()).toBeVisible();

  await page.getByRole("link", { name: "Auditoría" }).click();
  await expect(page.getByRole("cell", { name: "PROJECT.UPDATED" }).first()).toBeVisible();
});

test("stale form gets a controlled conflict (T33)", async ({ browser }) => {
  const a = await browser.newPage();
  const b = await browser.newPage();
  await devLogin(a, "admin.e2e@test.invalid");
  await devLogin(b, "admin.e2e@test.invalid");
  await a.goto(`/projects/${ubt}`);
  await b.goto(`/projects/${ubt}`);
  await a.getByLabel("Ubicación").fill("El Tunal (A)");
  await a.getByLabel("Motivo del cambio (obligatorio)").fill("edición concurrente A");
  await a.getByRole("button", { name: "Guardar cambios" }).click();
  await expect(a.getByText("Cambio guardado y registrado en auditoría.")).toBeVisible();
  await b.getByLabel("Ubicación").fill("El Tunal (B)");
  await b.getByLabel("Motivo del cambio (obligatorio)").fill("edición concurrente B");
  await b.getByRole("button", { name: "Guardar cambios" }).click();
  await expect(b.getByText(/Otra persona modificó el proyecto/)).toBeVisible();
});

test("authenticated user without membership is denied, including direct URL (T02/T10)", async ({ page }) => {
  await devLogin(page, "outsider.e2e@test.invalid");
  await expect(page).toHaveURL(/\/access-denied/);
  const res = await page.goto(`/projects/${ubt}`);
  expect(res?.status()).toBe(404);
  const api = await page.request.get("/api/v1/me");
  expect(api.status()).toBe(200);
  expect((await api.json()).data.memberships).toEqual([]);
});

test("open redirect via next parameter is neutralised (T34 partial)", async ({ page }) => {
  await page.goto("/login?next=//evil.example");
  await page.getByText("Acceso DEV con identidades sintéticas").click();
  await page.getByLabel("Correo").fill("admin.e2e@test.invalid");
  await page.getByLabel("Contraseña").fill(PASSWORD);
  await page.getByRole("button", { name: "Entrar (DEV)" }).click();
  await expect(page).toHaveURL(/127\.0\.0\.1:3000\/dashboard/);
});

test("keyboard: skip link reaches main content (T27 partial)", async ({ page }) => {
  await devLogin(page, "admin.e2e@test.invalid");
  await expect(page.getByRole("heading", { name: "Panel" })).toBeVisible();
  await page.keyboard.press("Tab");
  await expect(page.getByRole("link", { name: "Saltar al contenido" })).toBeFocused();
});
