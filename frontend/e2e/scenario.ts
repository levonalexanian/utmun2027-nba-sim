import { copyFile, mkdtemp } from "node:fs/promises";
import { join } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { expect, test as base, type Page } from "@playwright/test";
import { button, officeToken } from "./office";

type Seed = (db: DatabaseSync) => void;
interface Scenario {
  database: string;
  prepare: () => Promise<string>;
}
interface ServerModule {
  launchServer: (
    executable: string,
    env: NodeJS.ProcessEnv,
    cwd: string,
  ) => Promise<{ origin: string; stop: () => Promise<string> }>;
}

export const test = base.extend<{ scenario: Scenario; seed: { apply: Seed } }>({
  seed: [{ apply: () => undefined }, { option: true }],
  scenario: async ({ seed }, use, testInfo) => {
    const root = process.env.E2E_RUN_DIR;
    if (!root)
      throw new Error("The browser suite requires a scratch directory.");
    const repo = join(import.meta.dirname, "../..");
    const directory = await mkdtemp(join(root, "scenario-"));
    const database = join(directory, "league.db");
    let stop: (() => Promise<void>) | undefined;
    let log = "";

    try {
      await use({
        database,
        async prepare() {
          await copyFile(join(root, "opening.db"), database);
          const db = new DatabaseSync(database);
          try {
            seed.apply(db);
          } finally {
            db.close();
          }
          const module = join(repo, "backend/bin/test/server.mjs");
          const { launchServer } = (await import(module)) as ServerModule;
          const env = { ...process.env };
          delete env.PORT;
          const server = await launchServer(
            join(repo, "backend/_build/default/bin/main.exe"),
            {
              ...env,
              APP_ENV: "production",
              ADMIN_TOKEN: officeToken(),
              CREDENTIALS_DIRECTORY: "",
              BIND_ADDRESS: "127.0.0.1",
              DB_PATH: database,
              STATIC_DIR: join(repo, "frontend/dist"),
              MIGRATIONS_DIR: join(repo, "prisma/migrations"),
              SNAPSHOT_DIR: join(directory, "snapshots"),
              REQUEST_LOG: "0",
            },
            repo,
          );
          stop = async () => {
            log = await server.stop();
          };
          return server.origin;
        },
      });
    } finally {
      try {
        await stop?.();
      } finally {
        if (testInfo.status !== testInfo.expectedStatus) {
          await testInfo.attach("scratch server", {
            body: log,
            contentType: "text/plain",
          });
        }
      }
    }
  },
  baseURL: async ({ scenario }, use) => {
    await use(await scenario.prepare());
  },
});

export function seedSeason(
  db: DatabaseSync,
  phase: "OFFSEASON" | "DRAFT" | "FREE_AGENCY",
) {
  const year = phase === "DRAFT" ? 2026 : 2027;
  db.exec("UPDATE LeagueSettings SET rosterMax=28");
  db.prepare(
    "UPDATE LeagueSettings SET currentSeasonId=(SELECT id FROM SimSeason WHERE startYear=?)",
  ).run(year);
  db.prepare("UPDATE SimSeason SET phase=? WHERE startYear=?").run(phase, year);
}

export async function unlock(page: Page, route = "/office") {
  await page.goto(route);
  await page.getByLabel("Access token").fill(officeToken());
  await button(page, "Unlock League Office").click();
  await expect(button(page, "Lock")).toBeVisible();
}
