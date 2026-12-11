import { statSync } from "node:fs";
import { isAbsolute, join } from "node:path";
import { defineConfig } from "@playwright/test";

const port = process.env.E2E_PORT ?? "18180";
const baseURL = "http://127.0.0.1:" + port;
const scratch = process.env.E2E_RUN_DIR;
const token = process.env.E2E_ADMIN_TOKEN;
if (!scratch || !isAbsolute(scratch) || !statSync(scratch, { throwIfNoEntry: false })?.isDirectory() ||
    !/^\d+$/.test(port) || Number(port) < 1 || Number(port) > 65535 || !token?.trim()) {
  throw new Error("Use make e2e to set an isolated scratch directory, valid port, and admin token.");
}

export default defineConfig({
  testDir: ".",
  testMatch: ["**/e2e/*.e2e.ts", "**/src/public/*.e2e.ts", "**/src/screen/*.e2e.ts"],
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
      ADMIN_TOKEN: token,
    },
    url: baseURL + "/api/health",
    reuseExistingServer: false,
    stdout: "ignore",
    stderr: "pipe",
  },
});
