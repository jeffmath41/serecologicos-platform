import { defineConfig, devices } from "@playwright/test";

/** DEV E2E against the local Supabase stack and a production build of the web app. */
export default defineConfig({
  testDir: "tests/e2e",
  fullyParallel: false,
  workers: 1,
  reporter: [["list"]],
  globalSetup: "./tests/e2e/global-setup.ts",
  use: {
    baseURL: "http://127.0.0.1:3000",
    trace: "off",
    launchOptions: process.env.PW_CHROME_PATH ? { executablePath: process.env.PW_CHROME_PATH } : {},
  },
  projects: [
    { name: "desktop", use: { ...devices["Desktop Chrome"], channel: process.env.PW_CHROME_PATH ? undefined : "chrome" } },
    { name: "mobile", use: { ...devices["Pixel 7"], channel: process.env.PW_CHROME_PATH ? undefined : "chrome" }, grep: /@responsive/ },
  ],
  webServer: {
    command: "pnpm --filter @sereco/web start --hostname 127.0.0.1 --port 3000",
    url: "http://127.0.0.1:3000/api/health/live",
    reuseExistingServer: false,
    timeout: 60_000,
  },
});
