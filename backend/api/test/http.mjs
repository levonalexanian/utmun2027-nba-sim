import assert from "node:assert/strict";
import { join, resolve } from "node:path";

import { launchServer } from "../../bin/test/server.mjs";

const migrations = resolve("prisma/migrations");
const token = "nba-api-rehearsal-fixture-token-for-http";

const environment = { ...process.env };
delete environment.PORT;

export async function serve({ executable, dbPath, snapshotDir, migrationsDir = migrations }) {
  const { origin, stop, log } = await launchServer(executable, {
    ...environment,
    STATIC_DIR: "",
    ADMIN_TOKEN: `  ${token}  `,
    CREDENTIALS_DIRECTORY: "",
    BIND_ADDRESS: "127.0.0.1",
    DB_PATH: dbPath,
    MIGRATIONS_DIR: migrationsDir,
    SNAPSHOT_DIR: snapshotDir,
    SNAPSHOT_LIMIT: "8",
    APP_ENV: "development",
    TRUST_CLOUDFLARE: "1",
    TMPDIR: join(dbPath, ".."),
    REQUEST_LOG: "0",
  });

  async function call(path, { method, body, raw, admin = false, code = 200, headers = {} } = {}) {
    const payload = raw ?? (body === undefined ? undefined : JSON.stringify(body));
    const response = await fetch(`${origin}/api${path}`, {
      method: method ?? (payload === undefined ? "GET" : "POST"),
      headers: {
        ...(admin ? { Authorization: `Bearer ${token}` } : {}),
        ...(payload === undefined ? {} : { "Content-Type": "application/json" }),
        ...headers,
      },
      body: payload,
      duplex: "half",
      signal: AbortSignal.timeout(20_000),
    });
    const text = await response.text();
    assert.equal(response.status, code, `${method ?? "request"} ${path} expected ${code}, got ${response.status} ${text.slice(0, 1200)}`);
    if (text) assert.match(response.headers.get("content-type"), /^application\/json(?:;|$)/i);
    const value = text ? JSON.parse(text) : null;
    if (code >= 400) {
      const { error } = value;
      assert.equal(typeof error.message, "string");
      assert.equal(typeof error.code, "string");
      assert.ok(typeof error.details === "object" && !Array.isArray(error.details));
    }
    if (path.startsWith("/admin/") || code >= 400 || path === "/health") {
      assert.equal(response.headers.get("cache-control"), "private, no-store");
    } else {
      assert.equal(response.headers.get("cache-control"), "public, max-age=0, s-maxage=5, must-revalidate");
      assert.match(response.headers.get("etag"), /^"[0-9a-f]{64}"$/);
    }
    return { value, status: response.status, headers: response.headers };
  }

  let operator = 0;
  const write = async (path, body = {}, code = 200, method = "POST") => {
    const headers = { "CF-Connecting-IP": `198.51.100.${1 + (operator++ % 16)}` };
    return (await call(`/admin${path}`, { admin: true, body, code, method, headers })).value;
  };

  return {
    call,
    get: async (path) => (await call(path)).value,
    admin: async (path) => (await call(`/admin${path}`, { admin: true })).value,
    write,
    advance: async (phase, code = 200) => write("/phase/advance", {
      confirmation: "ADVANCE", expectedPhase: phase, expectedSeasonYear: (await call("/status")).value.seasonYear,
    }, code),
    dump: (options = {}) => fetch(`${origin}/api/admin/dump`, { headers: { Authorization: `Bearer ${token}` }, signal: AbortSignal.timeout(40_000), ...options }),
    stop,
    log,
  };
}
