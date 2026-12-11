import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { createServer } from "node:net";
import { join, relative, resolve } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { setTimeout as sleep } from "node:timers/promises";

const scratch = resolve(process.argv[2]);
const executable = resolve(process.argv[3]);
const migrations = resolve("prisma/migrations");
const migrationNames = readdirSync(migrations, { withFileTypes: true })
  .filter((entry) => entry.isDirectory())
  .map((entry) => entry.name)
  .sort();
const openingData = readFileSync("prisma/seed/00_league.sql", "utf8");
const token = "startup-fixture-admin-token";

function database(path, use) {
  const db = new DatabaseSync(path);
  try {
    return use(db);
  } finally {
    db.close();
  }
}

async function launch(path, overrides = {}, cwd = process.cwd()) {
  const socket = createServer().listen(0, "127.0.0.1");
  await once(socket, "listening");
  const { port } = socket.address();
  await new Promise((resolve) => socket.close(resolve));
  let stderr = "";
  const app = spawn(executable, [], {
    cwd,
    env: {
      ...process.env,
      DB_PATH: path,
      MIGRATIONS_DIR: migrations,
      ADMIN_TOKEN: token,
      APP_ENV: "development",
      CREDENTIALS_DIRECTORY: "",
      BIND_ADDRESS: undefined,
      SNAPSHOT_DIR: undefined,
      REQUEST_LOG: "0",
      STATIC_DIR: "",
      PORT: String(port),
      ...overrides,
    },
    stdio: ["ignore", "ignore", "pipe"],
  });
  app.stderr.setEncoding("utf8").on("data", (data) => { stderr += data; });
  const closed = once(app, "close");
  const origin = `http://127.0.0.1:${port}`;
  return {
    origin,
    async ready() {
      for (let attempt = 0; attempt < 100; attempt++) {
        assert.equal(app.exitCode, null, stderr);
        try {
          const response = await fetch(`${origin}/api/health`, { signal: AbortSignal.timeout(500) });
          if (response.ok) return;
        } catch (error) {
          if (!(error instanceof TypeError || error.name === "TimeoutError")) throw error;
        }
        await sleep(50);
      }
      assert.fail(`Backend did not become ready: ${stderr}`);
    },
    async failed(pattern) {
      const timeout = setTimeout(() => app.kill(), 5_000);
      try {
        const [code] = await closed;
        assert.equal(code, 1, stderr);
        assert.match(stderr, pattern);
      } finally {
        clearTimeout(timeout);
      }
    },
    async stop() {
      app.kill();
      await closed;
      return stderr;
    },
  };
}

async function withApp(path, overrides, use, cwd) {
  const app = await launch(path, overrides, cwd);
  try {
    await app.ready();
    await use(app.origin);
  } finally {
    await app.stop();
  }
}

function migrationHistory(db) {
  return db.prepare(
    "SELECT migration_name AS name FROM _prisma_migrations WHERE rolled_back_at IS NULL ORDER BY migration_name",
  ).all().map(({ name }) => name);
}

function writeMigration(directory, name, sql) {
  const path = join(directory, name);
  mkdirSync(path, { recursive: true });
  writeFileSync(join(path, "migration.sql"), sql);
}

async function failedStartup(path, env, pattern) {
  const app = await launch(path, env);
  await app.failed(pattern);
}

async function dumpDatabase(origin, directory) {
  let stderr = "";
  const dump = spawn("make", ["--no-print-directory", "db-dump"], {
    env: { ...process.env, MAKEFLAGS: "", APP_URL: origin, ADMIN_TOKEN: token, DUMP_DIR: directory },
    stdio: ["ignore", "ignore", "pipe"],
  });
  dump.stderr.setEncoding("utf8").on("data", (data) => { stderr += data; });
  const [code] = await once(dump, "close");
  return { code, stderr };
}

async function testPopulatedUpgrade() {
  const oldMigrations = join(scratch, "pre-audit");
  mkdirSync(oldMigrations);
  const auditIndex = migrationNames.indexOf("20261211153000_league_office_audit");
  assert.ok(auditIndex > 0);
  const oldNames = migrationNames.slice(0, auditIndex);
  for (const name of oldNames) {
    cpSync(join(migrations, name), join(oldMigrations, name), { recursive: true });
  }
  const populated = join(scratch, "populated.db");
  await withApp(populated, { MIGRATIONS_DIR: oldMigrations }, async () => {
    database(populated, (db) => {
      db.exec(openingData);
      assert.deepEqual(migrationHistory(db), oldNames);
    });
  });
  await withApp(populated, {}, async (origin) => {
    const response = await fetch(`${origin}/api/teams`);
    assert.equal(response.status, 200);
    assert.equal((await response.json()).teams.length, 32);
    database(populated, (db) => {
      assert.deepEqual(migrationHistory(db), migrationNames);
      assert.deepEqual(db.prepare("PRAGMA foreign_key_check").all(), []);
    });
  });
  const rerun = await launch(populated);
  try {
    await rerun.ready();
  } finally {
    const log = await rerun.stop();
    assert.match(log, new RegExp(`is up to date at ${migrationNames.at(-1)}`));
  }
}

async function testRejectedMigrations() {
  const fixture = join(scratch, "migration-fixture");
  const candidate = join(scratch, "candidate.db");
  const overrides = { MIGRATIONS_DIR: fixture };
  const initial = [
    "CREATE TABLE Parent (id INTEGER PRIMARY KEY);",
    "CREATE TABLE Child (id INTEGER PRIMARY KEY, parent_id INTEGER REFERENCES Parent(id));",
    "CREATE TABLE Events (label TEXT);",
    "CREATE TRIGGER log_child AFTER INSERT ON Child BEGIN",
    "  INSERT INTO Events VALUES ('child; COMMIT;');",
    "END;",
    "INSERT INTO Parent VALUES (1);",
    "INSERT INTO Child VALUES (1, 1);",
  ].join("\n");
  writeMigration(fixture, "01_first", initial);
  const noSchema = () => database(candidate, (db) => {
    assert.deepEqual(db.prepare("SELECT name FROM sqlite_schema WHERE type='table'").all(), []);
  });

  writeMigration(fixture, "02_second", "CREATE TABLE Uncommitted (id); INSERT INTO Missing VALUES (1);");
  await failedStartup(candidate, overrides, /apply 02_second:.*no such table: Missing/);
  noSchema();

  writeMigration(fixture, "02_second", "PRAGMA foreign_keys=OFF; INSERT INTO Child VALUES (2, 99); PRAGMA foreign_keys=ON;");
  await failedStartup(candidate, overrides, /Child row 2 references missing parent in Parent/);
  noSchema();

  for (const control of ["BEGIN", "COMMIT", "END", "ROLLBACK", "ROLLBACK TRANSACTION"]) {
    writeMigration(fixture, "02_second",
      "CREATE TABLE Uncommitted (id); -- ignore;\n/* skipped */ \uFEFF " + control.toLowerCase());
    await failedStartup(candidate, overrides, new RegExp("top-level " + control.split(" ")[0] + " is not allowed"));
    noSchema();
  }

  writeMigration(fixture, "01_first", initial + "\nSAVEPOINT leaked;");
  writeMigration(fixture, "02_second", "ROLLBACK TO leaked;");
  await failedStartup(candidate, overrides, /apply 02_second:.*no such savepoint: leaked/);
  noSchema();

  writeMigration(fixture, "01_first", initial);
  writeMigration(fixture, "02_second", [
    "SAVEPOINT nested;",
    "INSERT INTO Parent VALUES (99);",
    "ROLLBACK TRANSACTION TO SAVEPOINT nested;",
    "INSERT INTO Parent VALUES (2);",
    "RELEASE nested;",
  ].join("\n"));
  await withApp(candidate, overrides, async () => {});
  database(candidate, (db) => {
    assert.deepEqual(migrationHistory(db), ["01_first", "02_second"]);
    assert.equal(db.prepare("SELECT label FROM Events").get().label, "child; COMMIT;");
    assert.deepEqual(db.prepare("SELECT id FROM Parent ORDER BY id").all().map(({ id }) => id), [1, 2]);
    const entries = db.prepare(
      "SELECT id, typeof(started_at) AS started, typeof(finished_at) AS finished FROM _prisma_migrations",
    ).all();
    for (const { id, started, finished } of entries) {
      assert.match(id, /^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$/);
      assert.equal(started, "integer");
      assert.equal(finished, "integer");
    }
  });

  writeMigration(fixture, "01_first", initial + "\n-- changed");
  await failedStartup(candidate, overrides, /01_first changed after the database applied it/);
  writeMigration(fixture, "01_first", initial);

  database(candidate, (db) => db.exec(
    "INSERT INTO _prisma_migrations (id, checksum, migration_name) VALUES ('failed', '', '02_second')",
  ));
  await failedStartup(candidate, overrides, /02_second failed in the database and is not resolved/);
  database(candidate, (db) => db.exec("UPDATE _prisma_migrations SET rolled_back_at=1 WHERE id='failed'"));
  await withApp(candidate, overrides, async () => {
    database(candidate, (db) => assert.deepEqual(migrationHistory(db), ["01_first", "02_second"]));
  });

  database(candidate, (db) => db.exec(
    "INSERT INTO _prisma_migrations (id, checksum, migration_name, finished_at) " +
    "SELECT 'duplicate', checksum, migration_name, finished_at FROM _prisma_migrations " +
    "WHERE migration_name = '02_second' AND rolled_back_at IS NULL",
  ));
  await failedStartup(candidate, overrides, /02_second has duplicate successful history entries/);
  database(candidate, (db) => db.exec(
    "DELETE FROM _prisma_migrations WHERE id='duplicate' OR migration_name='01_first'",
  ));
  await failedStartup(candidate, overrides, /01_first is missing before the applied migration 02_second/);

  const unreadable = join(scratch, "unreadable-migrations");
  mkdirSync(join(unreadable, "01_missing_file"), { recursive: true });
  await failedStartup(candidate, { MIGRATIONS_DIR: unreadable }, /Cannot migrate the database: read migration .*01_missing_file\/migration.sql/);
  await failedStartup(join(scratch, "no-parent", "refused.db"), {}, /Cannot migrate the database: SQLite .*refused.db/);
}

async function testConcurrentStartup(filename, lock) {
  const path = join(scratch, filename);
  const reader = new DatabaseSync(path);
  reader.exec("CREATE TABLE StartupLock (id)");
  reader.exec(lock);
  reader.exec("SELECT * FROM StartupLock");
  const left = await launch(path);
  const right = await launch(path);
  try {
    await sleep(250);
    reader.exec("COMMIT");
    await Promise.all([left.ready(), right.ready()]);
    database(path, (db) => {
      assert.equal(db.prepare("PRAGMA journal_mode").get().journal_mode, "wal");
      assert.deepEqual(migrationHistory(db), migrationNames);
    });
  } finally {
    reader.close();
    await Promise.all([left.stop(), right.stop()]);
  }
}

async function testServing() {
  const staticDir = join(scratch, "static");
  mkdirSync(join(staticDir, "assets"), { recursive: true });
  mkdirSync(join(staticDir, "fonts"));
  writeFileSync(join(staticDir, "index.html"), "<!doctype html><title>NBA Sim</title>");
  writeFileSync(join(staticDir, "assets", "app-abc.js"), "console.log('sim');");
  writeFileSync(join(staticDir, "fonts", "fixture.woff2"), "font fixture bytes");
  writeFileSync(join(staticDir, "ordinary.txt"), "a static file");

  const unused = join(scratch, "unused.db");
  for (const value of ["", "bad", "0", "65536"]) {
    await failedStartup(unused, { PORT: value }, /PORT: must be an integer between 1 and 65535/);
  }
  await failedStartup(unused, { STATIC_DIR: scratch }, /STATIC_DIR:.*index.html/);
  await failedStartup(unused, { STATIC_DIR: join(staticDir, "index.html") }, /STATIC_DIR:.*not a directory/);
  for (const value of [undefined, "", "dev"]) {
    await failedStartup(unused, { BIND_ADDRESS: "0.0.0.0", ADMIN_TOKEN: value }, /non-loopback listener requires an explicit ADMIN_TOKEN/);
  }
  assert.equal(existsSync(unused), false);

  const path = join(scratch, "league space ?#%2F&=.db");
  await withApp(relative(process.cwd(), path), { STATIC_DIR: staticDir }, async (origin) => {
    database(path, (db) => {
      assert.deepEqual(migrationHistory(db), migrationNames);
      db.exec(openingData);
    });
    const teams = await fetch(origin + "/api/teams");
    assert.equal(teams.status, 200);
    assert.equal((await teams.json()).teams.length, 32);

    const created = await fetch(origin + "/api/admin/snapshots", {
      method: "POST",
      headers: { Authorization: "Bearer " + token, "Content-Type": "application/json" },
      body: JSON.stringify({ reason: "Startup smoke" }),
    });
    assert.equal(created.status, 201);
    const { auditId } = await created.json();
    const { snapshotFile } = database(path, (db) => db.prepare(
      "SELECT snapshotFile FROM LeagueTransaction WHERE id = ?",
    ).get(auditId));
    const snapshot = join(scratch, ".nba-snapshots", snapshotFile);
    assert.ok(existsSync(snapshot));
    database(snapshot, (db) => {
      assert.deepEqual(migrationHistory(db), migrationNames);
      assert.equal(db.prepare("SELECT COUNT(*) AS total FROM Team").get().total, 32);
    });
    assert.equal(existsSync(join(scratch, "league space ")), false);

    const dumpDir = join(scratch, "dump");
    const refused = await dumpDatabase("http://example.invalid", dumpDir);
    assert.notEqual(refused.code, 0);
    assert.match(refused.stderr, /requires HTTPS for remote downloads/);
    assert.equal(existsSync(dumpDir), false);
    const dumped = await dumpDatabase(origin, dumpDir);
    assert.equal(dumped.code, 0, dumped.stderr);
    assert.equal(statSync(dumpDir).mode & 0o777, 0o700);
    const [dump] = readdirSync(dumpDir);
    assert.match(dump, /^nba-sim-.+\.db$/);
    const dumpPath = join(dumpDir, dump);
    assert.equal(statSync(dumpPath).mode & 0o777, 0o600);
    database(dumpPath, (db) => {
      assert.equal(db.prepare("PRAGMA quick_check").get().quick_check, "ok");
      assert.equal(db.prepare("SELECT snapshotFile FROM LeagueTransaction WHERE id = ?").get(auditId).snapshotFile, snapshotFile);
    });

    for (const [route, status, cache] of [
      ["/", 200, "no-cache"],
      ["/assets/app-abc.js", 200, "public, max-age=31536000, immutable"],
      ["/fonts/fixture.woff2", 200, "no-cache"],
      ["/ordinary.txt", 200, "no-cache"],
      ["/players/lebron-james/", 200, "no-cache"],
      ["/screen/results", 200, "no-cache"],
      ["/office/audit", 200, "no-cache"],
      ["/missing.js", 404, null],
      ["/assets/missing.js", 404, null],
      ["/office/missing.js", 404, null],
    ]) {
      const get = await fetch(origin + route);
      const head = await fetch(origin + route, { method: "HEAD" });
      assert.equal(get.status, status, route);
      assert.equal(head.status, status, route);
      for (const header of ["cache-control", "content-type", "content-length"]) {
        assert.equal(head.headers.get(header), get.headers.get(header), route);
      }
      if (status === 200) {
        assert.equal(get.headers.get("cache-control"), cache, route);
        assert.equal((await get.arrayBuffer()).byteLength, Number(get.headers.get("content-length")), route);
      }
      assert.equal(await head.text(), "", route);
    }

    const unknown = await fetch(origin + "/api/missing");
    const root = await fetch(origin + "/api");
    assert.equal(root.status, 404);
    assert.match(root.headers.get("content-type"), /application\/json/);
    assert.deepEqual(await root.json(), await unknown.json());
  });

  await withApp(path, { STATIC_DIR: "", BIND_ADDRESS: "0.0.0.0" }, async (origin) => {
    assert.equal((await fetch(origin + "/")).status, 404);
    assert.equal((await fetch(origin + "/ordinary.txt")).status, 404);
  }, staticDir);
}

await testPopulatedUpgrade();
await testRejectedMigrations();
await testConcurrentStartup("backend.db", "BEGIN");
await testConcurrentStartup("backend-exclusive.db", "BEGIN EXCLUSIVE");
await testServing();
console.log("Backend migration and startup smoke passed");
