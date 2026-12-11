import { join } from "node:path";
import { defineConfig } from "@playwright/test";

const port = process.env.E2E_PORT ?? "18180";
const baseURL = "http://127.0.0.1:" + port;
const scratch = process.env.E2E_RUN_DIR;
if (!scratch) throw new Error("Use make e2e to build and seed an isolated league.");

export default defineConfig({
  testDir: "./e2e",
  testMatch: "*.e2e.ts",
  outputDir: join(scratch, "results"),
  timeout: 360_000,
  expect: { timeout: 10_000 },
  workers: 1,
  reporter: "list",
  use: {
    baseURL,
    viewport: { width: 1440, height: 900 },
    colorScheme: "dark",
    reducedMotion: "reduce",
    screenshot: "only-on-failure",
    trace: "retain-on-failure",
    actionTimeout: 10_000,
  },
  webServer: {
    command: "exec ./backend/_build/default/bin/main.exe",
    cwd: "..",
    env: {
      PORT: port,
      BIND_ADDRESS: "127.0.0.1",
      REQUEST_LOG: "0",
      APP_ENV: "production",
      STATIC_DIR: join(import.meta.dirname, "dist"),
      MIGRATIONS_DIR: join(import.meta.dirname, "../prisma/migrations"),
      DB_PATH: join(scratch, "league.db"),
      SNAPSHOT_DIR: join(scratch, "snapshots"),
      ADMIN_TOKEN: process.env.E2E_ADMIN_TOKEN!,
    },
    url: baseURL + "/api/health",
    reuseExistingServer: false,
    stdout: "ignore",
    stderr: "pipe",
  },
});
