import { execFile } from "node:child_process";
import { randomUUID } from "node:crypto";
import { once } from "node:events";
import { copyFile, mkdir, mkdtemp, readFile, rm } from "node:fs/promises";
import { createServer, type Server } from "node:http";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { promisify } from "node:util";
import { expect, it } from "vitest";
import playoffs from "./fixtures/playoffs.json";

async function listen(server: Server) {
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  const address = server.address();
  if (!address || typeof address === "string")
    throw new Error("Missing TCP address");
  return "http://127.0.0.1:" + String(address.port);
}

it("refuses unsafe capture sources before any write and leaves all three recordings intact", async () => {
  const root = await mkdtemp(join(tmpdir(), "nba-capture-"));
  let scenario = "";
  const requests: string[] = [];
  const opening = createServer((request, response) => {
    if (request.method && request.url)
      requests.push(request.method + " " + request.url);
    const routes: Record<string, unknown> = {
      "/api/status": {
        seasonYear: 2026,
        phase: "EXPANSION_DRAFT",
        simDay: 0,
        popularity: 50,
        tradeDeadlinePassed: false,
      },
      "/api/admin/expansion": {
        firstTeam: null,
        completedAt: null,
        protectionsLockedAt: null,
        picks: [],
        protections: [
          { playerSlugs: scenario === "protected" ? ["submitted"] : [] },
        ],
      },
      "/api/admin/audit?limit=1": { entries: [{ id: 1 }] },
    };
    response.end(JSON.stringify(routes[request.url ?? ""] ?? {}));
  });
  const postseason = createServer((request, response) => {
    const url = new URL(request.url ?? "/", "http://127.0.0.1");
    const [, , key, game] = url.pathname.split("/");
    const routes: Record<string, unknown> = {
      ...playoffs,
      schedule: Reflect.get(
        playoffs.schedule,
        url.searchParams.get("day") ?? "214",
      ),
      games:
        game && Object.hasOwn(playoffs.gameDetails, game)
          ? Reflect.get(playoffs.gameDetails, game)
          : undefined,
    };
    if (scenario === "unavailable") response.statusCode = 503;
    if (scenario === "wrong day")
      routes.status = { ...playoffs.status, simDay: 215 };
    response.end(JSON.stringify(routes[key ?? ""]));
  });
  try {
    await mkdir(join(root, "fixtures"));
    const files = ["draft", "regular", "playoffs"].map(
      (name) => "fixtures/" + name + ".json",
    );
    for (const file of [...files, "types.ts", "fixtures/capture.mjs"]) {
      await copyFile(join("src/api", file), join(root, file));
    }
    const recordings = () =>
      Promise.all(files.map((file) => readFile(join(root, file), "utf8")));
    const before = await recordings();
    const source = await listen(opening);
    const final = await listen(postseason);
    for (scenario of [
      "same origin",
      "unavailable",
      "wrong day",
      "protected",
      "existing audit",
    ]) {
      requests.length = 0;
      await expect(
        promisify(execFile)(
          process.execPath,
          [
            "fixtures/capture.mjs",
            source,
            scenario === "same origin" ? source : final,
          ],
          {
            cwd: root,
            env: { ...process.env, CAPTURE_ADMIN_TOKEN: randomUUID() },
          },
        ),
      ).rejects.toMatchObject({ code: 1 });
      const reads = ["GET /api/status", "GET /api/admin/expansion"];
      expect(requests).toEqual(
        scenario === "existing audit"
          ? [...reads, "GET /api/admin/audit?limit=1"]
          : scenario === "protected"
            ? reads
            : [],
      );
      expect(await recordings()).toEqual(before);
    }
  } finally {
    opening.close();
    postseason.close();
    await rm(root, { recursive: true, force: true });
  }
}, 15_000);
