import { spawn } from "node:child_process";
import { once } from "node:events";
import { copyFile, mkdtemp } from "node:fs/promises";
import { createServer } from "node:net";
import { join } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { expect, test as base, type Page } from "@playwright/test";
import { button } from "./office";

type Seed = (db: DatabaseSync) => void;
type Scenario = { database: string; prepare: (seed: Seed) => Promise<string> };

export const test = base.extend<{ scenario: Scenario; seed: { apply: Seed } }>({
  seed: [{ apply: () => {} }, { option: true }],
  scenario: async ({}, use, testInfo) => {
    const root = process.env.E2E_RUN_DIR!;
    const repo = join(import.meta.dirname, "../..");
    const directory = await mkdtemp(join(root, "scenario-"));
    const database = join(directory, "league.db");
    let stop: (() => Promise<void>) | undefined;
    let log = "";

    try {
      await use({
        database,
        async prepare(seed) {
          await copyFile(join(root, "opening.db"), database);
          const db = new DatabaseSync(database);
          try {
            seed(db);
          } finally {
            db.close();
          }
          const listener = createServer();
          listener.listen(0, "127.0.0.1");
          await once(listener, "listening");
          const address = listener.address();
          if (address === null || typeof address === "string") throw new Error("No loopback address for the scratch server.");
          await new Promise<void>((resolve, reject) => listener.close((error) => error ? reject(error) : resolve()));
          const origin = "http://127.0.0.1:" + address.port;
          const child = spawn(join(repo, "backend/_build/default/bin/main.exe"), [], {
            cwd: repo,
            env: {
              ...process.env,
              APP_ENV: "production", ADMIN_TOKEN: process.env.E2E_ADMIN_TOKEN,
              CREDENTIALS_DIRECTORY: "", BIND_ADDRESS: "127.0.0.1", PORT: String(address.port),
              DB_PATH: database, STATIC_DIR: join(repo, "frontend/dist"),
              MIGRATIONS_DIR: join(repo, "prisma/migrations"), SNAPSHOT_DIR: join(directory, "snapshots"),
              REQUEST_LOG: "0",
            },
            stdio: ["ignore", "pipe", "pipe"],
          });
          const closed = new Promise<void>((resolve) => child.once("close", () => resolve()));
          let launchError: Error | undefined;
          child.once("error", (error) => { launchError = error; });
          child.stdout.on("data", (chunk) => { log = (log + chunk).slice(-20_000); });
          child.stderr.on("data", (chunk) => { log = (log + chunk).slice(-20_000); });
          stop = async () => {
            child.kill("SIGTERM");
            await closed;
          };
          await expect.poll(async () => {
            if (launchError) throw launchError;
            if (child.exitCode !== null) throw new Error(`Scratch server exited with ${child.exitCode}. ${log}`);
            const response = await fetch(origin + "/api/health").catch(() => null);
            return response?.status;
          }, { message: "Wait for the scratch league", timeout: 10_000 }).toBe(200);
          return origin;
        },
      });
    } finally {
      try {
        await stop?.();
      } finally {
        if (testInfo.status !== testInfo.expectedStatus) {
          await testInfo.attach("scratch server", { body: log, contentType: "text/plain" });
        }
      }
    }
  },
  baseURL: async ({ scenario, seed }, use) => {
    await use(await scenario.prepare(seed.apply));
  },
});

export function seedSeason(db: DatabaseSync, phase: "OFFSEASON" | "DRAFT" | "FREE_AGENCY") {
  const year = phase === "DRAFT" ? 2026 : 2027;
  db.exec("UPDATE LeagueSettings SET rosterMax=28");
  db.prepare("UPDATE LeagueSettings SET currentSeasonId=(SELECT id FROM SimSeason WHERE startYear=?)").run(year);
  db.prepare("UPDATE SimSeason SET phase=? WHERE startYear=?").run(phase, year);
}

export async function unlock(page: Page, route = "/office") {
  await page.goto(route);
  await page.getByLabel("Access token").fill(process.env.E2E_ADMIN_TOKEN!);
  await button(page, "Unlock League Office").click();
  await expect(button(page, "Lock")).toBeVisible();
}
