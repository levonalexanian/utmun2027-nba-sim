import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { existsSync } from "node:fs";
import { join, resolve } from "node:path";

import { launchServer } from "../../bin/test/server.mjs";

const migrations = resolve("prisma/migrations");
const token = "nba-api-rehearsal-fixture-token-for-http";

export async function serve({ executable, dbPath, snapshotDir, migrationsDir = migrations }) {
  const { origin, stop, log } = await launchServer(executable, {
    ...process.env,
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

  async function call(path, { method, body, admin = false, code = 200, headers = {} } = {}) {
    const expected = Array.isArray(code) ? code : [code];
    const response = await fetch(`${origin}/api${path}`, {
      method: method ?? (body === undefined ? "GET" : "POST"),
      headers: {
        ...(admin ? { Authorization: `Bearer ${token}` } : {}),
        ...(body === undefined ? {} : { "Content-Type": "application/json" }),
        ...headers,
      },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: AbortSignal.timeout(20_000),
    });
    const text = await response.text();
    assert.ok(expected.includes(response.status), `${method ?? "request"} ${path} expected ${expected}, got ${response.status} ${text.slice(0, 1200)}`);
    const value = text ? JSON.parse(text) : null;
    if (response.status >= 400) assert.equal(typeof value.error.message, "string");
    if (admin) assert.equal(response.headers.get("cache-control"), "private, no-store");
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
    advance: (phase, code = 200) => write("/phase/advance", { confirmation: "ADVANCE", expectedPhase: phase }, code),
    dump: () => fetch(`${origin}/api/admin/dump`, { headers: { Authorization: `Bearer ${token}` }, signal: AbortSignal.timeout(40_000) }),
    stop,
    log,
  };
}

export async function refusesWeakTokens(executable, scratch) {
  for (const [environment, address, expected] of [
    ["production", "127.0.0.1", /Production ADMIN_TOKEN must have at least 32 characters/],
    ["development", "0.0.0.0", /requires an explicit ADMIN_TOKEN|Set ADMIN_TOKEN/],
  ]) {
    const dbPath = join(scratch, `weak-${environment}.db`);
    const processUnderTest = spawn(executable, [], {
      env: { ...process.env, APP_ENV: environment, ADMIN_TOKEN: "dev", CREDENTIALS_DIRECTORY: "",
        BIND_ADDRESS: address, DB_PATH: dbPath, MIGRATIONS_DIR: migrations, PORT: "8080" },
    });
    let stderr = "";
    processUnderTest.stderr.on("data", (chunk) => { stderr += chunk; });
    const timeout = setTimeout(() => processUnderTest.kill("SIGTERM"), 5000);
    try {
      const [code] = await once(processUnderTest, "close");
      assert.ok(code === 1 || code === 2);
      assert.match(stderr, expected);
      assert.equal(existsSync(dbPath), false);
    } finally {
      clearTimeout(timeout);
    }
  }
}
