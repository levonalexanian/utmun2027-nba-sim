import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { createHash } from "node:crypto";
import { once } from "node:events";
import { chmodSync, cpSync, linkSync, existsSync, mkdirSync, readdirSync, readFileSync, renameSync, rmSync, statSync, symlinkSync, writeFileSync } from "node:fs";
import { connect } from "node:net";
import { join, relative, resolve } from "node:path";
import { DatabaseSync } from "node:sqlite";

import { withDatabase as database } from "../../api/test/fixture.mjs";
import { availablePorts, launchServer, spawnServer } from "./server.mjs";

const scratch = resolve(process.argv[2]);
const executable = resolve(process.argv[3]);
const migrations = resolve("prisma/migrations");
const migrationNames = readdirSync(migrations, { withFileTypes: true })
  .filter((entry) => entry.isDirectory())
  .map((entry) => entry.name)
  .sort();
const openingData = readFileSync("prisma/seed/00_league.sql", "utf8");
const token = "startup-fixture-admin-token-for-tests";

function environment(path, overrides) {
  return {
    ...process.env,
    DB_PATH: path,
    MIGRATIONS_DIR: migrations,
    ADMIN_TOKEN: token,
    APP_ENV: "development",
    CREDENTIALS_DIRECTORY: "",
    BIND_ADDRESS: undefined,
    SNAPSHOT_DIR: undefined,
    SNAPSHOT_LIMIT: undefined,
    REQUEST_LOG: "0",
    STATIC_DIR: "",
    ...overrides,
  };
}

async function withApp(path, overrides, use, cwd) {
  const app = await launchServer(executable, environment(path, overrides), cwd);
  try {
    await use(app.origin, app.log);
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
  const app = await spawnServer(executable, environment(path, env), undefined, env.PORT);
  try {
    const result = await app.waitForExit(5000);
    assert.ok(result, `Startup timed out: ${app.log()}`);
    const [code] = result;
    assert.equal(code, 1, app.log());
    assert.match(app.log(), pattern);
  } finally {
    await app.stop();
  }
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
      db.exec(`
        INSERT INTO Player(id,slug,name,position,openingSalaryCost)
          VALUES (11,'legacy','Legacy','SF',3), (12,'agent','Agent','C',1);
        INSERT INTO PlayerContract(playerId,status,salaryCost,startSeasonYear) VALUES (11,'ACTIVE',3,2026);
        INSERT INTO FreeAgent(id,seasonId,playerId) VALUES (21,1,12);
        INSERT INTO FreeAgentBid(id,freeAgentId,teamId,attempt,salaryCost) VALUES (31,21,1,1,2);
        INSERT INTO LeagueTransaction(id,seasonId,kind,notes,simDay,playerId,freeAgentBidId)
          VALUES (41,1,'FREE_AGENT_LISTED','Offer',0,12,31);
        INSERT INTO LeagueTransactionTeam(transactionId,teamId) VALUES (41,1);
        INSERT INTO HistoricalSeasonStat(playerId,seasonYear,teamCode,teamId,games,starts,minutes,points,
          rebounds,offensiveRebounds,defensiveRebounds,assists,steals,blocks,turnovers,fouls,
          fieldGoalsMade,fieldGoalsAttempted,threesMade,threesAttempted,freeThrowsMade,freeThrowsAttempted)
          VALUES (11,2025,'BOS',1,1,1,30,10,4,1,3,2,0,0,2,0,5,10,0,1,0,0);
        INSERT INTO Game(id,seasonId,stage,day,homeTeamId,awayTeamId,seed)
          VALUES (51,1,'REGULAR_SEASON',1,1,2,17);
        INSERT INTO BoxScoreLine(gameId,playerId,teamId,minutes,points,rebounds,
          offensiveRebounds,defensiveRebounds,assists,steals,blocks,turnovers,fouls,fieldGoalsMade,
          fieldGoalsAttempted,threesMade,threesAttempted,freeThrowsMade,freeThrowsAttempted,plusMinus)
          VALUES (51,11,1,32,12,4,1,3,2,0,0,2,0,6,10,0,1,0,0,7);
      `);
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
      const offer = db.prepare(`
        SELECT x.id,x.kind,x.notes,x.playerId,b.id,b.salaryCost,b.bidRound,f.id,f.bidRound,b.teamId
        FROM LeagueTransaction x JOIN FreeAgentBid b ON b.id=x.freeAgentBidId
        JOIN FreeAgent f ON f.id=b.freeAgentId AND f.playerId=x.playerId
        JOIN LeagueTransactionTeam t ON t.transactionId=x.id AND t.teamId=b.teamId
      `);
      offer.setReturnArrays(true);
      assert.deepEqual(offer.all(), [[41,"FREE_AGENT_BID","Offer",12,31,2,1,21,1,1]]);
      const stats = db.prepare(`
        SELECT c.playerId,c.salaryCost,h.seasonYear,h.points,b.gameId,b.teamId,b.points,b.plusMinus
        FROM PlayerContract c JOIN HistoricalSeasonStat h USING(playerId) JOIN BoxScoreLine b USING(playerId)
      `);
      stats.setReturnArrays(true);
      assert.deepEqual(stats.all(), [[11,3,2025,10,51,1,12,7]]);
    });
  });
  const rerun = await launchServer(executable, environment(populated));
  const log = await rerun.stop();
  assert.match(log, new RegExp(`is up to date at ${migrationNames.at(-1)}`));
  database(populated, (db) => db.exec("PRAGMA foreign_keys=OFF; UPDATE LeagueSettings SET currentSeasonId=999"));
  await failedStartup(populated, {}, /LeagueSettings row without rowid references missing parent in SimSeason/);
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
  }, { readOnly: true });

  writeMigration(fixture, "02_second", "SELECT 1;\0SELECT 2;");
  await failedStartup(candidate, overrides, /apply 02_second: SQL contains a NUL byte/);
  noSchema();

  writeMigration(fixture, "02_second",
    "CREATE TRIGGER tail AFTER INSERT ON Parent BEGIN SELECT 1; \uFEFFEND; COMMIT; INSERT INTO Missing VALUES (1);");
  await failedStartup(candidate, overrides, /apply 02_second: top-level COMMIT is not allowed/);
  noSchema();

  writeMigration(fixture, "02_second", "CREATE TABLE Uncommitted (id); INSERT INTO Missing VALUES (1);");
  await failedStartup(candidate, overrides, /apply 02_second:.*no such table: Missing/);
  noSchema();

  writeMigration(fixture, "02_second", "PRAGMA foreign_keys=OFF; INSERT INTO Child VALUES (2, 99); PRAGMA foreign_keys=ON;");
  await failedStartup(candidate, overrides, /Child row 2 references missing parent in Parent/);
  noSchema();

  for (const control of ["BEGIN", "COMMIT", "END", "ROLLBACK", "ROLLBACK TRANSACTION", "ROLLBACK TRANSACTION app"]) {
    writeMigration(fixture, "02_second",
      "CREATE TABLE Uncommitted (id); -- ignore;\n/* skipped */ \uFEFF " + control.toLowerCase());
    const verb = control === "END" ? "COMMIT" : control.split(" ")[0];
    await failedStartup(candidate, overrides, new RegExp(`apply 02_second: top-level ${verb} is not allowed`));
    noSchema();
  }

  writeMigration(fixture, "01_first", initial + "\nSAVEPOINT leaked;");
  writeMigration(fixture, "02_second", "ROLLBACK TO leaked;");
  await failedStartup(candidate, overrides, /apply 02_second:.*no such savepoint: leaked/);
  noSchema();

  writeMigration(fixture, "01_first", initial);
  writeMigration(fixture, "02_second", [
    "\uFEFFCREATE TRIGGER bom AFTER INSERT ON Parent BEGIN SELECT 1; SELECT 2; END;",
    "SAVEPOINT nested;",
    "INSERT INTO Parent VALUES (98);",
    'ROLLBACK TRANSACTION "app name" TO SAVEPOINT nested;',
    "INSERT INTO Parent VALUES (99);",
    "ROLLBACK TRANSACTION TO SAVEPOINT nested;",
    "INSERT INTO Parent VALUES (2);",
    "RELEASE nested;",
  ].join("\n"));
  const started = Date.now();
  await withApp(candidate, overrides, async () => {});
  const finished = Date.now();
  database(candidate, (db) => {
    assert.deepEqual(migrationHistory(db), ["01_first", "02_second"]);
    assert.equal(db.prepare("SELECT label FROM Events").get().label, "child; COMMIT;");
    assert.deepEqual(db.prepare("SELECT id FROM Parent ORDER BY id").all().map(({ id }) => id), [1, 2]);
    const entries = db.prepare(
      `SELECT *, typeof(started_at) AS startType, typeof(finished_at) AS finishType FROM _prisma_migrations`,
    ).all();
    for (const entry of entries) {
      const { id, migration_name, checksum, started_at, finished_at } = entry;
      assert.match(id, /^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$/);
      assert.equal(entry.startType, "integer");
      assert.equal(entry.finishType, "integer");
      assert.ok(started <= started_at && started_at <= finished_at && finished_at <= finished);
      assert.equal(entry.applied_steps_count, 1);
      const sql = readFileSync(join(fixture, migration_name, "migration.sql"));
      assert.equal(checksum, createHash("sha256").update(sql).digest("hex"));
    }
  });

  const state = () => database(candidate, (db) =>
    ["sqlite_schema", "_prisma_migrations", "Parent", "Child", "Events"].map((table) =>
      db.prepare(`SELECT * FROM ${table} ORDER BY rowid`).all()), { readOnly: true });
  const original = state();
  writeMigration(fixture, "03_change", "ALTER TABLE Events ADD COLUMN extra; UPDATE Events SET label='changed';");
  writeMigration(fixture, "04_fail", "INSERT INTO Missing VALUES (1)");
  await failedStartup(candidate, overrides, /apply 04_fail:.*no such table: Missing/);
  assert.deepEqual(state(), original);
  for (const name of ["03_change", "04_fail"]) rmSync(join(fixture, name), { recursive: true });

  const older = join(scratch, "older");
  writeMigration(older, "01_first", initial);
  await failedStartup(candidate, { MIGRATIONS_DIR: older }, /02_second, which this build does not have/);
  assert.deepEqual(state(), original);

  database(candidate, (db) => db.exec("PRAGMA journal_mode=DELETE"));
  writeMigration(fixture, "01_first", initial + "\n-- changed");
  await failedStartup(candidate, overrides, /01_first changed after the database applied it/);
  database(candidate, (db) => assert.equal(db.prepare("PRAGMA journal_mode").get().journal_mode, "delete"),
    { readOnly: true });
  assert.deepEqual(state(), original);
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
  const servers = [];
  let readerOpen = true;
  try {
    for (const port of await availablePorts(2)) {
      servers.push(await spawnServer(executable, environment(path), undefined, port));
    }
    const [left, right] = servers;
    assert.notEqual(left.origin, right.origin);
    await Promise.all(servers.map((server) => server.waitForLog(/SQLite journal mode is locked/)));
    reader.exec("COMMIT");
    reader.close();
    readerOpen = false;
    await Promise.all([left.ready(), right.ready()]);
    database(path, (db) => {
      assert.equal(db.prepare("PRAGMA journal_mode").get().journal_mode, "wal");
      assert.deepEqual(migrationHistory(db), migrationNames);
    });
  } finally {
    if (readerOpen) reader.close();
    const running = servers.every((server) => server.running());
    const logs = await Promise.all(servers.map((server) => server.stop()));
    for (const log of logs) assert.doesNotMatch(log, /address already in use|EADDRINUSE/i);
    if (!readerOpen) assert.ok(running, logs.join("\n"));
  }
}

async function testInvalidCheckpoints(origin, log, path, snapshot, auditId) {
  const valid = readFileSync(snapshot);
  const liveState = () => database(path, (db) => [
    db.prepare("SELECT * FROM LeagueSettings").get(),
    db.prepare("SELECT * FROM LeagueTransaction ORDER BY id").all(),
  ], { readOnly: true });
  const preview = await fetch(origin + "/api/admin/snapshots/" + auditId, {
    headers: { Authorization: "Bearer " + token },
  });
  assert.equal(preview.status, 200);
  const { revision } = await preview.json();
  const setDigest = bytes => database(path, db => db.prepare(
    "UPDATE LeagueTransaction SET snapshotDigest=? WHERE id=?",
  ).run(createHash("sha256").update(bytes).digest("hex"), auditId));
  for (const [sql, diagnostic, databaseOptions] of [
    ["DELETE FROM _prisma_migrations", /checkpoint has no applied migration history/],
    ["PRAGMA ignore_check_constraints=ON; UPDATE LeagueSettings SET popularity=101",
      /CHECK constraint failed in LeagueSettings/],
    [`DROP INDEX Team_abbreviation_key;
      CREATE UNIQUE INDEX Team_abbreviation_key ON Team(lower(abbreviation));
      PRAGMA writable_schema=ON;
      UPDATE sqlite_schema SET sql='CREATE UNIQUE INDEX Team_abbreviation_key ON Team(abbreviation)'
      WHERE name='Team_abbreviation_key';`, /missing from index Team_abbreviation_key/, { defensive: false }],
  ]) {
    writeFileSync(snapshot, valid);
    database(snapshot, (db) => db.exec(sql), databaseOptions);
    const invalid = readFileSync(snapshot);
    // Match the file digest so each fixture reaches the SQLite integrity checks.
    setDigest(invalid);
    const live = liveState();
    for (const rollback of [false, true]) {
      const route = `/api/admin/snapshots/${auditId}` + (rollback ? "/rollback" : "");
      const response = await fetch(origin + route, {
        method: rollback ? "POST" : "GET",
        headers: { Authorization: "Bearer " + token, "Content-Type": "application/json" },
        body: rollback ? JSON.stringify({ confirmation: "ROLLBACK", reason: "Invalid checkpoint", revision }) : undefined,
      });
      assert.equal(response.status, 409, log());
      assert.equal((await response.json()).error.code, "SNAPSHOT_INVALID");
      assert.deepEqual(liveState(), live);
      assert.deepEqual(readFileSync(snapshot), invalid);
    }
    assert.match(log(), diagnostic);
  }
  writeFileSync(snapshot, valid);
  setDigest(valid);
}

async function testCredentials() {
  const path = join(scratch, "credentials.db");
  const directory = join(scratch, "credentials");
  mkdirSync(directory);
  const file = join(directory, "admin-token");
  const production = { APP_ENV: "production", ADMIN_TOKEN: "e".repeat(32) };
  const weak = " " + "w".repeat(31) + "\n";
  const message = /League Office authentication: Production ADMIN_TOKEN must have at least 32 characters/;
  await failedStartup(path, { ...production, ADMIN_TOKEN: "dev" }, message);
  await failedStartup(path, { ...production, ADMIN_TOKEN: weak }, message);
  const credentials = { ...production, CREDENTIALS_DIRECTORY: directory };
  writeFileSync(file, weak);
  await failedStartup(path, credentials, message);
  await failedStartup(path, { ...credentials, APP_ENV: "development" }, message);
  assert.equal(existsSync(path), false);

  const authenticate = async (origin, value) => (await fetch(origin + "/api/admin/snapshots", {
    headers: { Authorization: "Bearer " + value },
  })).status;
  await withApp(path, { ...production, ADMIN_TOKEN: "  " + production.ADMIN_TOKEN + "  " }, async (origin) => {
    assert.equal(await authenticate(origin, production.ADMIN_TOKEN), 200);
    for (const route of ["admin/settings", "standings", "standings?season=2026", "schedule?season=2026"]) {
      const result = await fetch(origin + "/api/" + route, {
        headers: { Authorization: "Bearer " + production.ADMIN_TOKEN }, signal: AbortSignal.timeout(5000),
      });
      assert.equal(result.status, 503);
      assert.equal((await result.json()).error.code, "UNAVAILABLE");
    }
  });
  const fromFile = "f".repeat(32);
  writeFileSync(file, "  " + fromFile + "\n");
  await withApp(path, credentials, async (origin) => {
    assert.equal(await authenticate(origin, production.ADMIN_TOKEN), 401);
    assert.equal(await authenticate(origin, fromFile), 200);
  });
}

async function testStaticRoot(staticDir, unused) {
  const env = { STATIC_DIR: staticDir };
  const db = join(staticDir, "private.db");
  await failedStartup(db, env, /STATIC_DIR: overlaps DB_PATH/);
  assert.equal(existsSync(db), false);
  await failedStartup(unused, { ...env, SNAPSHOT_DIR: join(staticDir, "private") }, /overlaps SNAPSHOT_DIR/);
  await failedStartup(unused, { ...env, CREDENTIALS_DIRECTORY: staticDir, ADMIN_TOKEN: "t".repeat(32) },
    /overlaps CREDENTIALS_DIRECTORY/);

  const privatePath = join(scratch, "private.txt");
  writeFileSync(privatePath, "private fixture");
  const link = join(staticDir, "assets", "link");
  for (const [create, target] of [[symlinkSync, privatePath], [symlinkSync, scratch], [linkSync, privatePath]]) {
    create(target, link);
    await failedStartup(unused, env, /STATIC_DIR:.*link/);
    rmSync(link);
  }
  const index = join(staticDir, "index.html");
  renameSync(index, index + ".bak");
  symlinkSync(privatePath, index);
  await failedStartup(unused, env, /STATIC_DIR:.*index.html/);
  renameSync(index + ".bak", index);
}

async function testFileFailures(origin, log, staticDir) {
  const file = join(staticDir, "ordinary.txt");
  if (process.getuid() !== 0) {
    chmodSync(file, 0);
    const denied = await fetch(origin + "/ordinary.txt");
    assert.equal(denied.status, 403);
    assert.equal(await denied.text(), "");
    chmodSync(file, 0o600);
  }
  rmSync(file);
  assert.equal((await fetch(origin + "/ordinary.txt")).status, 404);
  symlinkSync(join(scratch, "private.txt"), file);
  assert.equal((await fetch(origin + "/ordinary.txt")).status, 403);
  assert.match(log(), /Static file failed/);
  const fonts = join(staticDir, "fonts");
  renameSync(fonts, fonts + ".bak");
  symlinkSync(fonts + ".bak", fonts);
  assert.equal((await fetch(origin + "/fonts/fixture.woff2")).status, 404);
  writeFileSync(join(staticDir, "new.txt"), "not in release");
  assert.equal((await fetch(origin + "/new.txt")).status, 404);
}

async function checkRawHead(origin, route, length) {
  const { hostname, port } = new URL(origin);
  const socket = connect({ host: hostname, port });
  socket.setTimeout(5000, () => socket.destroy(new Error("HEAD timed out")));
  socket.write(`HEAD ${route} HTTP/1.1\r\nHost: ${hostname}:${port}\r\nConnection: close\r\n\r\n`);
  const chunks = [];
  for await (const chunk of socket) chunks.push(chunk);
  const bytes = Buffer.concat(chunks);
  const end = bytes.indexOf("\r\n\r\n");
  assert.ok(end > 0);
  const headers = bytes.toString("latin1", 0, end);
  assert.match(headers, /^HTTP\/1\.1 200 /);
  assert.match(headers, new RegExp(`^content-length: ${length}$`, "im"));
  assert.equal(bytes.length, end + 4, route);
}

async function checkFile(origin, route, expected, type) {
  const get = await fetch(origin + route, { redirect: "manual" });
  const head = await fetch(origin + route, { method: "HEAD", redirect: "manual" });
  const cache = route.startsWith("/assets/") ? "public, max-age=31536000, immutable" : "no-cache";
  for (const response of [get, head]) {
    assert.equal(response.status, expected ? 200 : 404, route);
    if (!expected) continue;
    assert.equal(response.headers.get("content-type"), type, route);
    assert.equal(response.headers.get("content-length"), String(expected.length), route);
    assert.equal(response.headers.get("cache-control"), cache, route);
    assert.equal(response.headers.get("x-content-type-options"), "nosniff");
    assert.equal(response.headers.get("content-security-policy"),
      "default-src 'self'; frame-ancestors 'none'; base-uri 'none'; object-src 'none'; form-action 'self'");
  }
  for (const header of ["cache-control", "content-type", "content-length", "etag"]) {
    assert.equal(head.headers.get(header), get.headers.get(header), route);
  }
  assert.equal((await head.arrayBuffer()).byteLength, 0);
  if (expected) assert.deepEqual(Buffer.from(await get.arrayBuffer()), expected, route);
  return get.headers.get("etag");
}

function navigationRoutes() {
  const paths = (file, pattern) => Array.from(
    readFileSync(join("frontend/src", file), "utf8").matchAll(pattern), (match) => match[1],
  );
  const pages = paths("App.tsx", /\bpath:\s*["']([^"']+)["']/g).filter((path) => !path.includes("*"));
  const office = paths("office/routes.tsx", /\bpath:\s*["']([^"']*)["']/g);
  const screen = paths("screen/routes.tsx", /\[\s*["']([^"']+)["']\s*,\s*Screen\w+/g);
  assert.ok(pages.length >= 13 && office.length >= 11 && screen.length >= 5, "Check the frontend route definitions");
  const params = { id: "123", abbr: "BOS", slug: "lebron-james" };
  return [
    ...pages.map((path) => "/" + path.replace(/:(\w+)/g, (_, name) => {
      assert.ok(params[name], `Supply a sample for :${name}`);
      return params[name];
    })),
    ...office.map((path) => path ? "/office/" + path : "/office"),
    "/screen", ...screen.map((path) => "/screen/" + path),
  ];
}

async function testResponses(origin, staticDir) {
  const index = readFileSync(join(staticDir, "index.html"));
  const html = "text/html; charset=utf-8";
  await checkFile(origin, "/", index, html);
  for (const route of navigationRoutes()) {
    await checkFile(origin, route, index, html);
    await checkFile(origin, route + "/", index, html);
  }
  for (const [mixed, canonical] of [
    ["/TeaMs/BOS?x=A%2FB&x=1", "/teams/BOS?x=A%2FB&x=1"],
    ["/Office/Draft/", "/office/draft/"],
    ["/Screen/Standings?rotate=20", "/screen/standings?rotate=20"],
  ]) {
    for (const method of ["GET", "HEAD"]) {
      const redirect = await fetch(origin + mixed, { method, redirect: "manual" });
      assert.equal(redirect.status, 308, mixed);
      assert.equal(redirect.headers.get("location"), canonical);
    }
  }
  for (const [route, type] of [
    ["/assets/app-abc.js", "application/javascript"],
    ["/fonts/fixture.woff2", "font/woff2"],
    ["/ordinary.txt", "text/plain"],
    ["/large.bin", "application/octet-stream"],
  ]) {
    const expected = readFileSync(join(staticDir, route));
    const tag = await checkFile(origin, route, expected, type);
    assert.ok(tag);
    const stale = await fetch(origin + route, { headers: { "If-None-Match": '"old-release"' } });
    assert.equal(stale.status, 200);
    assert.deepEqual(Buffer.from(await stale.arrayBuffer()), expected, route);
    for (const method of ["GET", "HEAD"]) {
      const cached = await fetch(origin + route, { method, headers: { "If-None-Match": `"other", ${tag}` } });
      assert.equal(cached.status, 304);
      assert.equal(cached.headers.get("etag"), tag);
      assert.equal((await cached.arrayBuffer()).byteLength, 0);
    }
  }
  await checkRawHead(origin, "/office/audit", index.length);
  await checkRawHead(origin, "/large.bin", statSync(join(staticDir, "large.bin")).size);
  for (const route of ["/missing.js", "/assets/missing.js", "/office/missing.js", "/Ordinary.txt", "/API/teams"]) {
    await checkFile(origin, route);
  }
  const errors = [];
  for (const route of ["/api", "/api/missing"]) {
    const response = await fetch(origin + route);
    assert.equal(response.status, 404);
    assert.match(response.headers.get("content-type"), /application\/json/);
    const body = await response.json();
    assert.equal(body.error.code, "NOT_FOUND");
    errors.push(body);
  }
  assert.deepEqual(errors[0], errors[1]);
}

async function testServing() {
  const staticDir = join(scratch, "static");
  mkdirSync(join(staticDir, "assets"), { recursive: true });
  mkdirSync(join(staticDir, "fonts"));
  writeFileSync(join(staticDir, "index.html"), "<!doctype html><title>NBA Sim</title>");
  writeFileSync(join(staticDir, "assets", "app-abc.js"), "console.log('sim');");
  writeFileSync(join(staticDir, "fonts", "fixture.woff2"), "font fixture bytes");
  writeFileSync(join(staticDir, "ordinary.txt"), "a static file");

  const fixture = Buffer.alloc(2 * 1024 * 1024 + 17, 131);
  writeFileSync(join(staticDir, "large.bin"), fixture);
  const unused = join(scratch, "unused.db");
  await testStaticRoot(staticDir, unused);
  for (const value of ["", "bad", "0", "65536"]) {
    await failedStartup(unused, { PORT: value }, /PORT: must be an integer between 1 and 65535/);
  }
  await failedStartup(unused, { BIND_ADDRESS: "invalid address" }, /BIND_ADDRESS:/);
  for (const value of ["0", "-1", "bad"]) {
    await failedStartup(unused, { SNAPSHOT_LIMIT: value }, /League Office configuration: SNAPSHOT_LIMIT/);
  }
  await failedStartup(unused, { BIND_ADDRESS: "0.0.0.0", SNAPSHOT_LIMIT: "0" }, /SNAPSHOT_LIMIT/);
  await failedStartup(unused, { STATIC_DIR: scratch }, /STATIC_DIR:.*index.html/);
  await failedStartup(unused, { STATIC_DIR: join(staticDir, "index.html") }, /STATIC_DIR:.*not a directory/);
  for (const value of [undefined, "", "dev"]) {
    await failedStartup(unused, { BIND_ADDRESS: "0.0.0.0", ADMIN_TOKEN: value }, /League Office authentication: A non-loopback listener requires an explicit ADMIN_TOKEN/);
  }
  assert.equal(existsSync(unused), false);

  const path = join(scratch, "league space ?#%2F&=.db");
  await withApp(relative(process.cwd(), path), { STATIC_DIR: staticDir }, async (origin, log) => {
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

    await testInvalidCheckpoints(origin, log, path, snapshot, auditId);

    const dumpDir = join(scratch, "dump");
    const refused = await dumpDatabase("http://example.invalid", dumpDir);
    assert.notEqual(refused.code, 0);
    assert.match(refused.stderr, /requires HTTPS for remote downloads/);
    assert.equal(existsSync(dumpDir), false);
    const dumped = await dumpDatabase(origin, dumpDir);
    assert.equal(dumped.code, 0, dumped.stderr);
    assert.equal(statSync(dumpDir).mode & 0o777, 0o700);
    const artifacts = readdirSync(dumpDir);
    assert.equal(artifacts.length, 1);
    const [dump] = artifacts;
    assert.match(dump, /^nba-sim-.+\.db$/);
    const dumpPath = join(dumpDir, dump);
    assert.equal(statSync(dumpPath).mode & 0o777, 0o600);
    database(dumpPath, (db) => {
      assert.equal(db.prepare("PRAGMA quick_check").get().quick_check, "ok");
      assert.equal(db.prepare("SELECT snapshotFile FROM LeagueTransaction WHERE id = ?").get(auditId).snapshotFile, snapshotFile);
    });

    await testResponses(origin, staticDir);
    await testFileFailures(origin, log, staticDir);
  });

  await withApp(path, { STATIC_DIR: "" }, async (origin) => {
    assert.equal((await fetch(origin + "/")).status, 404);
    assert.equal((await fetch(origin + "/ordinary.txt")).status, 404);
  }, staticDir);
}

async function testLauncher() {
  await assert.rejects(spawnServer(join(scratch, "missing-executable"), {}), { code: "ENOENT" });
  const stubborn = join(scratch, "stubborn");
  writeFileSync(stubborn, `#!/usr/bin/env node
process.on("SIGTERM", () => {});
console.log("started", process.env.PORT);
setInterval(() => {}, 1000);
`, { mode: 0o700 });
  const child = await spawnServer(stubborn, { ...process.env, PORT: "0" });
  try {
    await child.waitForLog(/started/);
    assert.equal(child.log().trim(), "started " + new URL(child.origin).port);
  } finally {
    await Promise.all([child.stop(), child.stop()]);
    assert.deepEqual(await child.waitForExit(100), [null, "SIGKILL"]);
  }
}

await testLauncher();
await testPopulatedUpgrade();
await testRejectedMigrations();
await testConcurrentStartup("backend.db", "BEGIN");
await testConcurrentStartup("backend-exclusive.db", "BEGIN EXCLUSIVE");
await testCredentials();
await testServing();
console.log("Backend migration and startup smoke passed");
