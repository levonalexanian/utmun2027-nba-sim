import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { existsSync } from "node:fs";
import { createServer } from "node:net";
import { join, resolve } from "node:path";
import { setTimeout as sleep } from "node:timers/promises";

const migrations = resolve("prisma/migrations");
const token = "nba-api-rehearsal-fixture-token-for-http";

async function pickPort() {
  const listener = createServer();
  listener.listen(0, "127.0.0.1");
  await once(listener, "listening");
  const { port } = listener.address();
  await new Promise((done) => listener.close(done));
  return port;
}

export async function serve({ executable, dbPath, snapshotDir }) {
  let log = "";
  const start = async () => {
    const port = await pickPort();
    const origin = `http://127.0.0.1:${port}`;
    const app = spawn(executable, [], {
      env: {
        ...process.env,
        ADMIN_TOKEN: `  ${token}  `,
        CREDENTIALS_DIRECTORY: "",
        BIND_ADDRESS: "127.0.0.1",
        DB_PATH: dbPath,
        MIGRATIONS_DIR: migrations,
        SNAPSHOT_DIR: snapshotDir,
        SNAPSHOT_LIMIT: "8",
        APP_ENV: "development",
        TRUST_CLOUDFLARE: "1",
        PORT: String(port),
        TMPDIR: join(dbPath, ".."),
        REQUEST_LOG: "0",
      },
      stdio: ["ignore", "pipe", "pipe"],
    });
    const exited = once(app, "close");
    for (const stream of [app.stdout, app.stderr]) {
      stream.on("data", (chunk) => { log = (log + chunk).slice(-24_000); });
    }
    const stop = async () => {
      app.kill("SIGTERM");
      await exited;
    };
    const deadline = performance.now() + 5000;
    while (performance.now() < deadline && app.exitCode === null) {
      if (log.includes("Running at")) {
        try {
          const health = await fetch(`${origin}/api/health`, { signal: AbortSignal.timeout(250) });
          if (health.ok && (await health.json()).status === "ok") return { origin, stop };
        } catch {}
      }
      await sleep(25);
    }
    await stop();
    if (/address already in use|EADDRINUSE/i.test(log)) return null;
    throw new Error(`API server did not start\n${log}`);
  };

  let running;
  for (let attempt = 0; attempt < 3 && !running; attempt++) {
    log = "";
    running = await start();
  }
  if (!running) throw new Error(`API could not bind an available port\n${log}`);
  const { origin, stop } = running;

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

  let nextWrite = 0;
  const write = async (path, body = {}, code = 200, method) => {
    const sendAt = Math.max(nextWrite, performance.now());
    nextWrite = sendAt + 120;
    if (sendAt > performance.now()) await sleep(sendAt - performance.now());
    return (await call(`/admin${path}`, { admin: true, body, code, method })).value;
  };

  return {
    call,
    get: async (path) => (await call(path)).value,
    admin: async (path) => (await call(`/admin${path}`, { admin: true })).value,
    write,
    advance: (phase, code = 200) => write("/phase/advance", { confirmation: "ADVANCE", expectedPhase: phase }, code),
    dump: (options = {}) => fetch(`${origin}/api/admin/dump`, { headers: { Authorization: `Bearer ${token}` }, ...options }),
    stop,
    log: () => log,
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
        BIND_ADDRESS: address, DB_PATH: dbPath, MIGRATIONS_DIR: migrations, PORT: String(await pickPort()) },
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
