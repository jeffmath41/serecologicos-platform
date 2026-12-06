import { execFileSync } from "node:child_process";
import { createClient } from "@supabase/supabase-js";
import { expect, test, type Page } from "@playwright/test";

const PASSWORD = "dev-only-Synthetic-1!";

async function devLogin(page: Page, email: string) {
  await page.goto("/login");
  await page.getByText("Acceso DEV con identidades sintéticas").click();
  await page.getByLabel("Correo").fill(email);
  await page.getByLabel("Contraseña").fill(PASSWORD);
  await page.getByRole("button", { name: "Entrar (DEV)" }).click();
}

async function createSyntheticUser(email: string) {
  const env = Object.fromEntries(
    execFileSync("pnpm", ["exec", "supabase", "status", "-o", "env"], { encoding: "utf8" })
      .split("\n").filter((l) => l.includes("="))
      .map((l) => [l.slice(0, l.indexOf("=")), l.slice(l.indexOf("=") + 1).replace(/^"|"$/g, "")]),
  );
  const admin = createClient("http://127.0.0.1:54321", env.SECRET_KEY ?? "", { auth: { persistSession: false } });
  const { error } = await admin.auth.admin.createUser({ email, password: PASSWORD, email_confirm: true });
  if (error && !/already/i.test(error.message)) throw error;
}

test("admin: create project, invite, accept, assign, change status, archive, suspend (G3)", async ({ browser }) => {
  const admin = await browser.newPage();
  await devLogin(admin, "admin.e2e@test.invalid");
  await expect(admin.getByRole("heading", { name: "Panel" })).toBeVisible();

  // Create project
  await admin.goto("/projects/new");
  await admin.getByLabel("Código").fill("PRUEBA-G3");
  await admin.getByLabel("Nombre").fill("Proyecto de prueba G3");
  await admin.getByRole("button", { name: "Crear proyecto" }).click();
  await expect(admin.getByText(/Proyecto creado y registrado en auditoría/)).toBeVisible();
  await admin.goto("/projects?q=PRUEBA");
  await admin.getByRole("link", { name: "PRUEBA-G3" }).click();
  await expect(admin.getByRole("heading", { name: /PRUEBA-G3/ })).toBeVisible();
  const projectUrl = admin.url();

  // Invite a project manager; the code is shown once
  await admin.goto("/settings/users");
  await admin.getByLabel("Correo corporativo").fill("pm.e2e@test.invalid");
  await admin.getByLabel("Rol").first().selectOption("PROJECT_MANAGER");
  await admin.getByRole("button", { name: "Crear invitación" }).click();
  const token = (await admin.locator("code.token").textContent())?.trim() ?? "";
  expect(token).toMatch(/^[0-9a-f]{64}$/);

  // Invitee accepts
  await createSyntheticUser("pm.e2e@test.invalid");
  const pm = await browser.newPage();
  await devLogin(pm, "pm.e2e@test.invalid");
  await expect(pm).toHaveURL(/access-denied/);
  await pm.goto("/invitations/accept");
  await pm.getByLabel("Código").fill(token);
  await pm.getByRole("button", { name: "Aceptar" }).click();
  await expect(pm.getByRole("heading", { name: "Panel" })).toBeVisible();
  await expect(pm.getByText("No tienes proyectos asignados.")).toBeVisible();

  // Reuse of the same code is rejected (T05)
  await pm.goto("/invitations/accept");
  await pm.getByLabel("Código").fill(token);
  await pm.getByRole("button", { name: "Aceptar" }).click();
  await expect(pm).toHaveURL(/access-denied/);

  // Assign PM to the project, change status with reason
  await admin.goto(projectUrl);
  await admin.getByLabel("Miembro de la organización").selectOption({ label: "pm.e2e" });
  await admin.getByRole("button", { name: "Asignar al proyecto" }).click();
  await expect(admin.getByText("Miembro asignado.")).toBeVisible();
  await admin.reload();
  await admin.getByLabel("Nuevo estado").selectOption("planning");
  await admin.getByLabel("Motivo (obligatorio)").first().fill("Inicio de planificación (prueba)");
  await admin.getByRole("button", { name: "Cambiar estado" }).click();
  await expect(admin.getByText("Estado actualizado y auditado.")).toBeVisible();

  await pm.goto(projectUrl);
  await expect(pm.getByText("Planificación").first()).toBeVisible();
  await expect(pm.getByRole("heading", { name: "Archivar" })).toHaveCount(0); // PM lacks project.archive

  // Archive requires typed confirmation
  await admin.reload();
  const archive = admin.locator("section", { has: admin.getByRole("heading", { name: "Archivar" }) });
  await archive.getByLabel("Motivo (obligatorio)").fill("Proyecto de prueba retirado");
  await archive.getByLabel("Escribe ARCHIVAR para confirmar").fill("archivar");
  await archive.getByRole("button", { name: "Archivar proyecto" }).click();
  await expect(archive.getByText("Escribe ARCHIVAR para confirmar.")).toBeVisible();
  // React resets the form after each submission: fill both fields again.
  await archive.getByLabel("Motivo (obligatorio)").fill("Proyecto de prueba retirado");
  await archive.getByLabel("Escribe ARCHIVAR para confirmar").fill("ARCHIVAR");
  await archive.getByRole("button", { name: "Archivar proyecto" }).click();
  // On success the archive form disappears (project becomes read-only).
  await expect(admin.getByRole("heading", { name: "Archivar" })).toHaveCount(0);
  await expect(admin.getByText("Archivado").first()).toBeVisible();
  await admin.reload();
  await expect(admin.getByText("PROJECT.ARCHIVED").first()).toBeVisible();

  // Suspend PM: existing session loses access (T03)
  await admin.goto("/settings/users");
  const status = admin.locator("section", { has: admin.getByRole("heading", { name: "Suspender / revocar / reactivar" }) });
  await status.getByLabel("Usuario").selectOption({ label: "pm.e2e" });
  await status.getByLabel("Motivo (obligatorio)").fill("Suspensión de prueba");
  await status.getByRole("button", { name: "Aplicar" }).click();
  await expect(status.getByText("Estado actualizado y auditado.")).toBeVisible();
  const res = await pm.goto(projectUrl);
  expect(res?.status()).toBe(404);

  // Self-suspension and self role change are denied in the UI flow too
  const roles = admin.locator("section", { has: admin.getByRole("heading", { name: "Roles" }) });
  await expect(roles.getByLabel("Usuario").locator("option", { hasText: "(tú)" })).toHaveCount(0);
});

test("ORG_ADMIN cannot export audit CSV (SPEC §9, T37)", async ({ page }) => {
  await devLogin(page, "admin.e2e@test.invalid");
  await expect(page.getByRole("heading", { name: "Panel" })).toBeVisible();
  const me = await (await page.request.get("/api/v1/me")).json();
  const org = me.data.memberships[0].organization_id;
  const from = new Date(Date.now() - 86_400_000).toISOString();
  const to = new Date(Date.now() + 60_000).toISOString();
  const res = await page.request.get(`/api/v1/audit/export?organization_id=${org}&from=${encodeURIComponent(from)}&to=${encodeURIComponent(to)}`);
  expect(res.status()).toBe(403);
  expect((await res.json()).error.code).toBe("PERMISSION_DENIED");
});

test("system page shows real worker state and offers no unrunnable jobs (T38)", async ({ page }) => {
  await devLogin(page, "admin.e2e@test.invalid");
  await expect(page.getByRole("heading", { name: "Panel" })).toBeVisible();
  await page.goto("/system");
  await expect(page.getByText("Worker no habilitado")).toBeVisible();
  await expect(page.getByRole("button", { name: "Ejecutar comprobación de salud" })).toHaveCount(0);
  await expect(page.getByText("No habilitado en Fase 01")).toBeVisible();
});
