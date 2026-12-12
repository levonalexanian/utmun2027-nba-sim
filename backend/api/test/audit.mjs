import assert from "node:assert/strict";
import { connect } from "node:net";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { test } from "node:test";
import { launchServer } from "../../bin/test/server.mjs";
import { prepare, withDatabase } from "./fixture.mjs";

const seed = resolve(process.argv[2]);
const executable = resolve(process.argv[3]);
const token = "api-audit-test-only-local-fixture";

function rehearsal(name, run, { synthetic = true, empty = false } = {}) {
  test(name, async () => {
    const dir = mkdtempSync(join(tmpdir(), "nba-api-audit-"));
    const db = join(dir, "league.db");
    const snapshots = join(dir, "snapshots");
    const fixture = empty ? null : prepare(seed, db, { synthetic });
    const server = await launchServer(executable, {
      ...process.env, ADMIN_TOKEN: token, CREDENTIALS_DIRECTORY: "", APP_ENV: "development",
      BIND_ADDRESS: "127.0.0.1", DB_PATH: db, MIGRATIONS_DIR: resolve("prisma/migrations"),
      SNAPSHOT_DIR: snapshots, REQUEST_LOG: "0",
    });
    const api = server.origin + "/api";
    async function request(path, { status = 200, body, method, headers, admin = path.startsWith("/admin") } = {}) {
      const response = await fetch(api + path, {
        method: method ?? (body === undefined ? "GET" : "POST"),
        headers: { ...(admin && { Authorization: "Bearer " + token }), "Content-Type": "application/json", ...headers },
        body, duplex: "half", signal: AbortSignal.timeout(10000),
      });
      const bytes = await response.arrayBuffer();
      const text = new TextDecoder("utf-8", { fatal: true }).decode(bytes);
      assert.equal(response.status, status, path + " " + text.slice(0, 300));
      if (admin || status >= 400) assert.equal(response.headers.get("cache-control"), "private, no-store");
      return { value: text ? JSON.parse(text) : null, headers: response.headers, length: bytes.byteLength };
    }
    const get = async (path, status) => (await request(path, { status })).value;
    const write = async (path, body = {}, status, method) =>
      (await request("/admin" + path, { body: JSON.stringify(body), status, method })).value;
    try {
      await run({ get, request, write, api, snapshots, fixture, database: (work) => withDatabase(db, work) });
    } catch (error) {
      console.error(server.log());
      throw error;
    } finally {
      await server.stop();
      rmSync(dir, { recursive: true, force: true });
    }
  });
}

rehearsal("Reject malformed writes and protect every admin method", async ({ request, get }) => {
  for (const [method, path] of [["POST", "/popularity"], ["PUT", "/teams/SEA/tactics"],
    ["PATCH", "/settings"], ["GET", "/dump"]]) {
    const result = await request("/admin" + path + "?unexpected=1", { method, admin: false, status: 401 });
    assert.equal(result.headers.get("www-authenticate"), "Bearer");
  }
  await request("/admin/overview", { headers: { Authorization: "bearer   " + token } });
  await request("/admin/overview", { status: 401, headers: { Authorization: "Bearer " + token.toUpperCase() } });
  await get("/health?%FF=1", 400);
  await get("/players?q=%FF", 400);
  assert.equal((await get("/players/bad!", 400)).error.details.field, "slug");
  const path = "/admin/popularity";
  for (const body of ['{value:51,"reason":"test"}', '/*test*/{"value":51,"reason":"ok"}',
    '{"value":51,"reason":"a\nb"}', '{"value":51,"reason":"\\udc00"}', '{"\\udc00":"test"}',
    Buffer.concat([Buffer.from('{"value":51,"reason":"'), Buffer.from([255]), Buffer.from('"}')]),
    ...["\u3000", "\u00a0", "x\0y"].map(reason => JSON.stringify({ reason, value: 51 }))]) {
    assert.equal((await request(path, { body, status: 400 })).value.error.code, "INVALID_REQUEST");
  }
  assert.equal((await request(path, { body: '{"value":51,"value":52,"reason":"ok"}', status: 400 })).value.error.details.field, "value");
  const exact = JSON.stringify({ value: 51, reason: "🏀" });
  const padded = exact + " ".repeat(65536 - Buffer.byteLength(exact));
  async function* chunks() { yield padded; yield " "; }
  for (const body of [padded + " ", chunks()]) {
    assert.equal((await request(path, { body, status: 413 })).value.error.code, "PAYLOAD_TOO_LARGE");
  }
  assert.deepEqual((await get("/admin/audit")).entries, []);
  assert.equal((await get("/status")).popularity, 50);
  await request(path, { body: padded });
  assert.equal((await get("/popularity")).history[0].reason, "🏀");
});

test("Production and network startup enforce the deployment token alphabet", async () => {
  const dir = mkdtempSync(join(tmpdir(), "nba-api-auth-"));
  try {
    for (const address of ["0.0.0.0", "127.0.0.1"]) {
      for (const value of ["weak", "🏀".repeat(8), token + " space", token + "\nline"]) {
        const server = await launchServer(executable, { ...process.env,
          BIND_ADDRESS: address, ADMIN_TOKEN: value, CREDENTIALS_DIRECTORY: "",
          DB_PATH: join(dir, "db"), MIGRATIONS_DIR: resolve("prisma/migrations"),
          APP_ENV: address === "0.0.0.0" ? "development" : "production",
        }, undefined, 1);
        try {
          await server.waitForLog(/32 .*URL-safe ASCII/);
        } catch {
          assert.match(server.log(), /32 .*URL-safe ASCII/);
        } finally {
          await server.stop();
        }
      }
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

rehearsal("Keep validators and HEAD framing consistent on the wire", async ({ request, get, api }) => {
  const { headers, length } = await request("/teams");
  const etag = headers.get("etag");
  await request("/teams", { headers: { "If-None-Match": '"a,*,b"' } });
  for (const condition of ["*", '"a,b", W/' + etag]) {
    const empty = await request("/teams", { headers: { "If-None-Match": condition }, status: 304 });
    assert.equal(empty.length, 0);
    assert.equal(Number(empty.headers.get("content-length")), length);
  }
  assert.equal((await get("/draft?year=2027")).year, 2027);
  assert.deepEqual(await get("/draft?year=2027"), await get("/draft?season=2027"));
  for (const [path, status] of [["teams", 405], ["missing", 404], ["admin/overview", 401]]) {
    const socket = connect(Number(new URL(api).port), "127.0.0.1");
    socket.setTimeout(3000, () => socket.destroy(new Error("HEAD timeout")));
    socket.write("HEAD /api/" + path + " HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n");
    let response = "";
    for await (const chunk of socket) response += chunk;
    assert.ok(response.startsWith("HTTP/1.1 " + status), response);
    assert.match(response, /content-length: [1-9]\d*/i);
    assert.equal(response.slice(response.indexOf("\r\n\r\n") + 4), "");
  }
});

rehearsal("Unseeded lists and opening expansion return uncached errors", async ({ get, database }) => {
  for (const path of ["/players", "/teams", "/admin/expansion"]) await get(path, 503);
  database(db => {
    db.prepare("ATTACH DATABASE ? AS opening").run(seed);
    db.exec("BEGIN; PRAGMA defer_foreign_keys=ON");
    for (const name of ["Team", "Player", "SimSeason", "LeagueSettings", "ExpansionDraft"])
      db.exec("INSERT INTO " + name + " SELECT * FROM opening." + name);
    db.exec("COMMIT");
  });
  assert.ok((await get("/players")).players.length);
  assert.equal((await get("/teams")).teams.length, 32);
  assert.equal((await get("/admin/expansion")).seasonYear, 2026);
}, { empty: true });
