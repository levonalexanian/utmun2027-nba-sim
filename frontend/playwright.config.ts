import { execFileSync } from "node:child_process";
import { mkdirSync } from "node:fs";
import { join, resolve } from "node:path";
import { defineConfig } from "@playwright/test";

const port = process.env.E2E_PORT ?? "18180";
const baseURL = "http://127.0.0.1:" + port;
const scratch = process.env.E2E_RUN_DIR;
const token = process.env.E2E_ADMIN_TOKEN?.trim();
if (
  !scratch ||
  !token ||
  Buffer.byteLength(token) < 32 ||
  !/^\d+$/.test(port) ||
  Number(port) < 1 ||
  Number(port) > 65_535
) {
  throw new Error(
    "Use make e2e to build and seed an isolated league with a test token.",
  );
}
process.env.E2E_ADMIN_TOKEN = token;
const repo = join(import.meta.dirname, "..");
const database = execFileSync(
  "bash",
  [
    "-eu",
    "-c",
    'source backend/bin/scratch-db.sh; validate_scratch_db "$1"',
    "e2e",
    join(scratch, "league.db"),
  ],
  { cwd: repo, encoding: "utf8" },
).trim();
const results = resolve(
  process.env.E2E_RESULTS_DIR ?? join(scratch, "diagnostics"),
);
mkdirSync(results, { recursive: true });

export default defineConfig({
  testDir: ".",
  forbidOnly: Boolean(process.env.CI),
  projects: [
    { name: "chromium", use: { browserName: "chromium" } },
    {
      name: "firefox",
      use: { browserName: "firefox" },
      testMatch: [
        "**/src/public/*.e2e.ts",
        "**/src/screen/*.e2e.ts",
        "**/e2e/ui*.e2e.ts",
      ],
    },
  ],
  testMatch: [
    "**/e2e/*.e2e.ts",
    "**/src/public/*.e2e.ts",
    "**/src/screen/*.e2e.ts",
  ],
  outputDir: join(results, "playwright"),
  timeout: 480_000,
  expect: { timeout: 10_000 },
  workers: 1,
  fullyParallel: Boolean(process.env.E2E_SHARD),
  reporter: process.env.PLAYWRIGHT_BLOB_OUTPUT_DIR
    ? [["list"], ["blob"]]
    : "list",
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
    command:
      'exec ./backend/_build/default/bin/main.exe > "$E2E_SERVER_LOG" 2>&1',
    cwd: repo,
    env: {
      PORT: port,
      BIND_ADDRESS: "127.0.0.1",
      REQUEST_LOG: "0",
      APP_ENV: "production",
      STATIC_DIR: join(import.meta.dirname, "dist"),
      MIGRATIONS_DIR: join(import.meta.dirname, "../prisma/migrations"),
      DB_PATH: database,
      E2E_SERVER_LOG: join(results, "server.log"),
      SNAPSHOT_DIR: join(scratch, "snapshots"),
      ADMIN_TOKEN: token,
      CREDENTIALS_DIRECTORY: "",
    },
    url: baseURL + "/api/health",
    reuseExistingServer: false,
    stdout: "ignore",
    stderr: "pipe",
  },
});
