import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { existsSync, readdirSync } from "node:fs";
import { join, resolve } from "node:path";
import { createServer } from "node:net";
import { DatabaseSync } from "node:sqlite";
import { setTimeout as sleep } from "node:timers/promises";

const dbPath = resolve(process.argv[2]);
const executable = resolve(process.argv[3]);
const migrations = resolve("prisma/migrations");
const token = "nba-api-rehearsal-fixture-token-for-http";
const fixturePlayers = ["api-fixture-agent-a", "api-fixture-agent-b", "api-fixture-agent-c"];
const snapshotDir = join(dbPath, "..", "office-snapshots");

function database(use) {
  const db = new DatabaseSync(dbPath);
  try {
    db.exec("PRAGMA foreign_keys=ON");
    return use(db);
  } finally {
    db.close();
  }
}

function prepare() {
  return database((db) => {
    const season = db.prepare("SELECT currentSeasonId AS id FROM LeagueSettings WHERE id=1").get().id;
    const teams = db.prepare("SELECT id, abbreviation, isExpansion FROM Team ORDER BY abbreviation").all();
    assert.equal(teams.length, 32);
    const insertPlayer = db.prepare("INSERT INTO Player(slug,name,position,openingSalaryCost) VALUES (?,?,'SF',1) RETURNING id");
    const insertRatings = db.prepare(`
      INSERT INTO PlayerRating(playerId,basis,offense,defense,shooting,playmaking,rebounding,durability,overall)
      VALUES (?,'PROJECTION',62,60,58,55,55,80,60)
    `);
    const addPlayer = (slug) => {
      const id = insertPlayer.get(slug, slug).id;
      insertRatings.run(id);
      return id;
    };
    const insertRoster = db.prepare("INSERT INTO RosterSpot(teamId,playerId,rotationOrder,isStarter) VALUES (?,?,?,?)");
    const insertContract = db.prepare("INSERT INTO PlayerContract(playerId,status,salaryCost,startSeasonYear) VALUES (?,'ACTIVE',1,2026)");
    const roster = db.prepare("SELECT COUNT(*) AS n FROM RosterSpot WHERE teamId=?");
    const rosterPositions = db.prepare("SELECT rotationOrder FROM RosterSpot WHERE teamId=? AND rotationOrder IS NOT NULL");
    const insertListing = db.prepare("INSERT INTO FreeAgent(seasonId,playerId,status) VALUES (?,?,'AVAILABLE')");
    const insertProspect = db.prepare("INSERT INTO DraftProspect(playerId,draftYear,scoutingRank) VALUES (?,2026,?) RETURNING id");
    const insertPick = db.prepare(`
      INSERT INTO DraftPick(draftYear,round,originalTeamId,ownerTeamId,originalPickNumber,status)
      VALUES (?,?,?,?,?,'AVAILABLE')
    `);
    db.exec("BEGIN");
    for (const team of teams.filter((team) => !team.isExpansion)) {
      const positions = new Set(rosterPositions.all(team.id).map((row) => row.rotationOrder));
      const count = roster.get(team.id).n;
      for (let slot = 1, remaining = 15 - count; remaining > 0; slot++) {
        if (positions.has(slot)) continue;
        const slug = `api-fixture-${team.abbreviation.toLowerCase()}-${slot}`;
        const player = addPlayer(slug);
        insertRoster.run(team.id, player, slot, slot <= 5 ? 1 : 0);
        insertContract.run(player);
        remaining--;
      }
    }
    for (const slug of fixturePlayers.slice(0, 2)) insertListing.run(season, addPlayer(slug));
    addPlayer(fixturePlayers[2]);
    const seededProspects = db.prepare("SELECT count(*) AS n FROM DraftProspect WHERE draftYear=2026").get().n;
    for (let i = seededProspects; i < 64; i++) {
      insertProspect.get(addPlayer(`api-fixture-prospect-${i}`), 1001 + i);
    }
    for (const year of [2026, 2027]) {
      for (const round of [1, 2]) {
        const seeded = db.prepare("SELECT originalTeamId,originalPickNumber FROM DraftPick WHERE draftYear=? AND round=?").all(year, round);
        const seededTeams = new Set(seeded.map((pick) => pick.originalTeamId));
        const filled = new Set(seeded.map((pick) => pick.originalPickNumber));
        const missingPositions = Array.from({ length: 30 }, (_, i) => (round - 1) * 30 + i + 1)
          .filter((n) => !filled.has(n));
        for (const team of teams) {
          if (seededTeams.has(team.id)) continue;
          insertPick.run(year, round, team.id, team.id, year === 2026 && !team.isExpansion ? missingPositions.shift() : null);
        }
      }
    }
    db.exec(`
      UPDATE DraftPick SET status='AVAILABLE', ownerTeamId=coalesce(ownerTeamId, originalTeamId)
      WHERE draftYear=2026;
      UPDATE DraftPick SET status='UNRESOLVED', ownerTeamId=originalTeamId,protectionNotes='Smoke test protection'
      WHERE draftYear=2026 AND originalPickNumber=1;
      UPDATE DraftPick SET status='AVAILABLE', ownerTeamId=originalTeamId
      WHERE draftYear=2026 AND originalPickNumber=2;
    `);
    db.exec("COMMIT");
    const tradablePick = db.prepare(`
      SELECT d.id, t.abbreviation FROM DraftPick d JOIN Team t ON d.ownerTeamId=t.id
      WHERE draftYear=2027 AND status='AVAILABLE' AND t.abbreviation IN ('BOS','LAL') ORDER BY d.id LIMIT 1
    `).get();
    return { tradablePick };
  });
}

async function pickPort() {
  const fixture = createServer();
  fixture.listen(0, "127.0.0.1");
  await once(fixture, "listening");
  const { port } = fixture.address();
  await new Promise((done) => fixture.close(done));
  return port;
}

let origin;
let app;
let exited;
let log = "";

async function call(path, { method, body, admin = false, code = 200, headers = {}, limited = false } = {}) {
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
  if (response.status === 429 && !expected.includes(429) && !limited) {
    await response.body.cancel();
    await sleep(Number(response.headers.get("retry-after")) * 1000 + 100);
    return call(path, { method, body, admin, code, headers, limited: true });
  }
  const text = await response.text();
  assert.ok(expected.includes(response.status), `${method ?? "request"} ${path} expected ${expected}, got ${response.status} ${text.slice(0, 1200)}`);
  const value = text ? JSON.parse(text) : null;
  if (response.status >= 400) assert.equal(typeof value.error.message, "string");
  if (admin) assert.equal(response.headers.get("cache-control"), "private, no-store");
  return { value, status: response.status, headers: response.headers };
}

const get = async (path) => (await call(path)).value;
const admin = async (path) => (await call(`/admin${path}`, { admin: true })).value;
const write = async (path, body = {}, code = 200, method) =>
  (await call(`/admin${path}`, { admin: true, body, code, method })).value;
const advance = async (phase, code = 200) =>
  write("/phase/advance", { confirmation: "ADVANCE", expectedPhase: phase }, code);

async function start() {
  const port = await pickPort();
  origin = `http://127.0.0.1:${port}`;
  app = spawn(executable, [], {
    env: {
      ...process.env,
      ADMIN_TOKEN: token,
      CREDENTIALS_DIRECTORY: "",
      BIND_ADDRESS: "127.0.0.1",
      DB_PATH: dbPath,
      MIGRATIONS_DIR: migrations,
      SNAPSHOT_DIR: snapshotDir,
      SNAPSHOT_LIMIT: "8",
      APP_ENV: "development",
      TRUST_CLOUDFLARE: "1",
      PORT: String(port),
      REQUEST_LOG: "0",
    },
    stdio: ["ignore", "pipe", "pipe"],
  });
  exited = once(app, "exit");
  for (const stream of [app.stdout, app.stderr]) stream.on("data", (chunk) => { log = (log + chunk).slice(-24_000); });
  for (let tries = 0; tries < 100; tries++) {
    try {
      const actual = await get("/health");
      assert.deepEqual(actual, { status: "ok" });
      return;
    } catch {
      if (app.exitCode !== null) throw new Error(`API process exited with ${app.exitCode}`);
      await sleep(50);
    }
  }
  throw new Error("API server did not start");
}

async function refusesWeakProductionToken() {
  const weakDb = join(dbPath, "..", "weak-token.db");
  const processUnderTest = spawn(executable, [], {
    env: { ...process.env, APP_ENV: "production", ADMIN_TOKEN: "dev", CREDENTIALS_DIRECTORY: "",
      DB_PATH: weakDb, MIGRATIONS_DIR: migrations, PORT: String(await pickPort()) },
  });
  let stderr = "";
  processUnderTest.stderr.on("data", (chunk) => { stderr += chunk; });
  const timeout = setTimeout(() => processUnderTest.kill("SIGTERM"), 5_000);
  try {
    const [code] = await once(processUnderTest, "close");
    assert.equal(code, 2);
    assert.match(stderr, /Production ADMIN_TOKEN must have at least 32 characters/);
    assert.equal(existsSync(weakDb), false);
  } finally {
    clearTimeout(timeout);
  }
}

async function authAndPublicLimits() {
  const sameIp = { "CF-Connecting-IP": "192.0.2.10" };
  const otherIp = { "CF-Connecting-IP": "192.0.2.11" };
  const bad = { ...sameIp, Authorization: "Bearer invalid-test-token" };
  const failures = await Promise.all(Array.from({ length: 22 }, () =>
    call("/admin/overview", { headers: bad, code: [401, 429] })));
  assert.ok(failures.some((response) => response.status === 401));
  for (const response of failures.filter((value) => value.status === 429)) {
    assert.ok(Number(response.headers.get("retry-after")) > 0);
  }
  assert.ok(failures.some((response) => response.status === 429));
  await call("/admin/overview", { admin: true, headers: sameIp });
  await call("/admin/overview", { headers: otherIp, code: 401 });
  const routes = ["/schedule", "/transactions", "/playoffs", "/draft", "/standings"];
  let throttled = false;
  for (let batch = 0; batch < 16 && !throttled; batch++) {
    const results = await Promise.all(Array.from({ length: 100 }, (_, i) =>
      call(routes[i % routes.length], { headers: sameIp, code: [200, 429] })));
    throttled = results.some((response) => response.status === 429 && response.headers.has("retry-after"));
  }
  assert.ok(throttled, "Public reads share a budget within each IP");
  await call("/standings", { headers: otherIp });
}

async function stop() {
  if (app?.exitCode === null) {
    app.kill("SIGTERM");
    await exited;
  }
  app = null;
}

async function publicAndRecovery() {
  const teamsResponse = await call("/teams");
  const { teams } = teamsResponse.value;
  assert.equal(teams.length, 32);
  assert.match(teamsResponse.headers.get("cache-control"), /^public,/);
  const etag = teamsResponse.headers.get("etag");
  assert.equal((await call("/teams", { headers: { "If-None-Match": `W/${etag}` }, code: 304 })).value, null);
  assert.equal((await get("/standings")).conferences.every((c) => c.teams.length === 16), true);
  assert.equal((await get("/standings")).divisions.length, 6);
  assert.deepEqual((await get("/schedule?team=LAL&limit=2")).games, []);
  assert.equal((await get("/teams/LAL")).cap.rosterCount, 15);
  assert.equal((await get("/players?q=lebron&position=SF&limit=1")).players[0].slug, "lebron-james");
  assert.ok((await get("/players/lebron-james")).historicalStats.length > 0);
  assert.equal((await get("/leaders?stat=PTS")).minGames, 1);
  assert.deepEqual((await get("/playoffs")).series, []);
  assert.equal((await get("/draft?season=2026")).year, 2026);
  await call("/draft?season=2026&year=2027", { code: 400 });
  assert.ok((await get("/free-agents")).freeAgents.some((row) => row.player.slug === fixturePlayers[0]));
  assert.deepEqual((await get("/transactions?team=LAL")).transactions, []);
  assert.deepEqual((await get("/popularity")).history, []);
  await call("/games/999999", { code: 404 });
  await call("/players?limit=0", { code: 400 });
  await call("/not-a-route", { code: 404 });
  await call("/admin/overview", { code: 401 });
  await call("/admin/settings", { headers: { Authorization: "Bearer wrong" }, code: 401 });
  assert.equal((await admin("/overview")).status.phase, "EXPANSION_DRAFT");
  const settings = await admin("/settings");
  assert.deepEqual(
    [settings.salaryCap, settings.maxIndividualSalary, settings.rosterMin, settings.rosterMax],
    [45, 4, 12, 15],
  );
  await write("/settings", { salaryCap: 46, reason: "Rehearsal cap" }, 400, "PATCH");
  const capChange = await write("/settings", {
    salaryCap: 46, reason: "Rehearsal cap", confirmation: "CAPS",
  }, 200, "PATCH");
  assert.equal(capChange.undoable, true);
  await write(`/audit/${capChange.auditId}/undo`);
  assert.equal((await admin("/settings")).salaryCap, 45);
  const temporary = await write("/popularity", { value: 52, reason: "Check immediate Undo" });
  assert.equal(temporary.undoable, true);
  await write("/snapshots", { reason: "Keep Undo across a manual snapshot" }, 201);
  await write(`/audit/${temporary.auditId}/undo`);
  assert.equal((await get("/status")).popularity, 50);
  const snap = await write("/snapshots", { reason: "Before test adjustment" }, 201);
  const status = await call("/status");
  const edit = await write("/popularity", { value: 55, reason: "Rehearsal adjustment", actorNote: "Office" });
  assert.equal(edit.data.newValue, 55);
  assert.equal(edit.undoable, true);
  const changed = await call("/status", { headers: { "If-None-Match": status.headers.get("etag") } });
  assert.equal(changed.value.popularity, 55);
  assert.notEqual(changed.headers.get("etag"), status.headers.get("etag"));
  const audited = await admin("/audit?kind=POPULARITY_EDIT");
  assert.equal(audited.entries[0].actorNote, "Office");
  assert.equal(audited.entries[0].hasSnapshot, true);
  const concurrent = await Promise.all(Array.from({ length: 8 }, (_, i) =>
    write("/popularity", { value: 61 + i, reason: `Queued edit ${i}` })));
  assert.equal(new Set(concurrent.map((row) => row.auditId)).size, 8);
  const auditedQueue = (await admin("/audit?kind=POPULARITY_EDIT&limit=8")).entries.reverse();
  assert.equal(auditedQueue[0].before, 55);
  for (let i = 1; i < auditedQueue.length; i++) {
    assert.equal(auditedQueue[i].before, auditedQueue[i - 1].after.newValue);
  }
  await write(`/audit/${edit.auditId}/undo`, {}, 404);
  assert.ok((await admin("/snapshots")).snapshots.some((s) => s.id === snap.auditId));
  assert.ok((await admin(`/snapshots/${snap.auditId}`)).affectedEntries.length > 0);
  await write(`/snapshots/${snap.auditId}/rollback`, { confirmation: "DROP", reason: "Wrong confirmation" }, 400);
  const setSnapshotFile = (name) => database((db) => db.prepare(
    "UPDATE LeagueTransaction SET snapshotFile=? WHERE id=? RETURNING snapshotFile").get(name, snap.auditId));
  const snapshotFile = database((db) => db.prepare(
    "SELECT snapshotFile FROM LeagueTransaction WHERE id=?").get(snap.auditId).snapshotFile);
  setSnapshotFile("tampered.db");
  assert.equal((await write(`/snapshots/${snap.auditId}/rollback`, {
    confirmation: "ROLLBACK", reason: "Invalid recovery point",
  }, 409)).error.code, "CONFLICT");
  setSnapshotFile(snapshotFile);
  const rolledBack = await write(`/snapshots/${snap.auditId}/rollback`, { confirmation: "ROLLBACK", reason: "Rehearsal" });
  assert.equal((await get("/status")).popularity, 50);
  assert.ok((await admin("/audit")).entries.find((entry) => entry.id === edit.auditId).rolledBackById);
  const points = [];
  for (let i = 0; i < 9; i++) {
    points.push(await write("/snapshots", { reason: `Retention check ${i}` }, 201));
  }
  const retained = (await admin("/snapshots")).snapshots;
  assert.equal(retained.length, 9);
  assert.equal(readdirSync(snapshotDir).length, 9);
  assert.ok(retained.some((entry) => entry.id === rolledBack.auditId));
  assert.equal((await admin("/audit?kind=SNAPSHOT_CREATED")).entries.find(
    (entry) => entry.id === points[0].auditId).hasSnapshot, false);
  await call(`/admin/snapshots/${points[0].auditId}`, { admin: true, code: 404 });
  const dump = await fetch(`${origin}/api/admin/dump`, { headers: { Authorization: `Bearer ${token}` } });
  assert.equal(dump.status, 200);
  assert.match(dump.headers.get("content-disposition"), /nba-sim-.*\.db/);
  assert.equal(dump.headers.get("cache-control"), "private, no-store");
  assert.equal(Buffer.from(await dump.arrayBuffer()).subarray(0, 16).toString(), "SQLite format 3\0");
  assert.ok((await call("/admin/dump", { admin: true, code: 429 })).headers.has("retry-after"));
  const visitors = await Promise.all(Array.from({ length: 100 }, () => call("/teams", {
    headers: { "If-None-Match": etag }, code: 304,
  })));
  assert.equal(visitors.length, 100);
  return teams;
}

async function expansion(teams) {
  assert.equal((await admin("/expansion")).protections.length, 30);
  await write("/expansion/lock", {}, 409);
  await advance("EXPANSION_DRAFT", 409);
  const existing = teams.filter((team) => !team.isExpansion);
  const rosters = await Promise.all(existing.map((team) => get(`/teams/${team.abbreviation}`)));
  for (const { team, roster } of rosters) {
    await write(`/expansion/protections/${team.abbreviation}`, { playerSlugs: roster.slice(0, 8).map((p) => p.slug) }, 200, "PUT");
  }
  await write("/expansion/lock");
  let state = (await write("/expansion/coin-toss")).data;
  assert.ok(["SEA", "LVJ"].includes(state.firstTeam));
  assert.equal(state.onTheClock, state.firstTeam);
  await write("/expansion/coin-toss", {}, 409);
  const first = state.available[0];
  await write("/expansion/picks", { playerSlug: first.slug, team: state.onTheClock === "SEA" ? "LVJ" : "SEA" }, 409);
  const selected = await write("/expansion/picks", { playerSlug: first.slug, team: state.onTheClock }, 201);
  state = selected.data;
  assert.equal(state.picks.length, 1);
  assert.equal(state.picks[0].playerName, first.name);
  state = (await write("/expansion/picks/undo")).data;
  assert.equal(state.picks.length, 0);
  assert.equal(state.onTheClock, state.firstTeam);
  assert.ok(!(await get("/transactions?kind=EXPANSION_SELECTION")).transactions.some(
    (entry) => entry.id === selected.auditId));
  for (let i = 0; i < 24; i++) {
    state = (await write("/expansion/picks", { playerSlug: state.available[0].slug, team: state.onTheClock }, 201)).data;
  }
  assert.equal(new Set(state.picks.map((pick) => pick.fromTeam)).size, 24);
  assert.equal(state.picks.filter((pick) => pick.toTeam === "SEA").length, 12);
  assert.equal(state.onTheClock, null);
  assert.ok(state.completedAt);
  assert.equal((await advance("EXPANSION_DRAFT")).data.phase, "DRAFT");
}

async function draftAndTrades(fixture) {
  const order = [ ["SEA", 1, 16], ["LVJ", 1, 24], ["SEA", 2, 48], ["LVJ", 2, 56] ];
  const body = { expansionPicks: order.map(([team, round, pickNumber]) => ({ team, round, pickNumber })) };
  const board = (await write("/draft/order", body, 200, "PUT")).data;
  assert.deepEqual(board.picks.map((pick) => pick.pickNumber), Array.from({ length: 64 }, (_, i) => i + 1));
  const first = board.picks.find((pick) => pick.id === board.onTheClock);
  const firstProspect = board.prospects[0].id;
  assert.equal(first.status, "UNRESOLVED");
  await write(`/draft/picks/${first.id}/select`, { prospectId: firstProspect }, 409);
  const adjudicate = (ownerTeam, code = 200) => write(`/draft/picks/${first.id}`, {
    ownerTeam, status: "AVAILABLE", reason: "Protection conveyed",
  }, code, "PATCH");
  assert.equal((await adjudicate("XXX", 400)).error.details.field, "ownerTeam");
  await adjudicate(first.originalTeam);
  const pick = (id, prospectId, moraleBoost, code = 200) =>
    write(`/draft/picks/${id}/select`, { prospectId, moraleBoost }, code);
  assert.equal((await pick(first.id, 9999999, false, 400)).error.details.field, "prospectId");
  const selected = await pick(first.id, firstProspect, true);
  assert.equal(selected.data.picks.find((p) => p.id === first.id).moraleBoost, true);
  assert.equal((await get("/draft")).picks.find((p) => p.id === first.id).playerName, board.prospects[0].player.name);
  assert.equal((await write("/draft/picks/undo")).data.onTheClock, first.id);
  assert.ok(!(await get("/transactions?kind=DRAFT_SELECTION")).transactions.some(
    (entry) => entry.id === selected.auditId));
  const beforeReset = await pick(first.id, firstProspect, true);
  await write("/draft/reset", { confirmation: "RESET" });
  assert.ok(!(await get("/transactions?kind=DRAFT_SELECTION")).transactions.some(
    (entry) => entry.id === beforeReset.auditId));
  const pass = (id, code = 200) => write(`/draft/picks/${id}`, {
    status: "FORFEITED", reason: "The GM passed."
  }, code, "PATCH");
  await pass(board.picks[1].id, 409);
  assert.equal((await pass(first.id)).data.status, "FORFEITED");
  assert.equal((await write("/draft/picks/undo")).data.onTheClock, first.id);
  let state = (await pick(first.id, firstProspect, true)).data;
  for (let i = 2; i < 64; i++) {
    const onClock = state.picks.find((p) => p.id === state.onTheClock);
    assert.equal(onClock.pickNumber, i);
    state = (await pick(onClock.id, state.prospects[0].id, false)).data;
  }
  const finalPick = state.picks.find((p) => p.id === state.onTheClock);
  assert.equal(finalPick.pickNumber, 64);
  await pass(finalPick.id);
  state = await admin("/draft");
  assert.equal(state.onTheClock, null);
  assert.equal(state.picks.filter((p) => p.status === "USED").length, 63);
  assert.equal(state.picks.filter((p) => p.status === "FORFEITED").length, 1);
  const blocked = await advance("DRAFT", 409);
  assert.ok(blocked.error.details.teams.length > 0);

  for (const team of (await get("/teams")).teams) {
    const { roster } = await get(`/teams/${team.abbreviation}`);
    for (const player of roster.slice(14)) {
      await write(`/players/${player.slug}/release`, { reason: "Set the opening roster" });
    }
  }
  const { roster: [bos] } = await get("/teams/BOS");
  const { roster: [lal] } = await get("/teams/LAL");
  const { roster: [nyk] } = await get("/teams/NYK");
  await write("/teams/BOS/roster", {
    playerSlug: lal.slug, fromTeam: "LAL", reason: "Fixture roster correction",
  }, 200, "PATCH");
  await write("/teams/BOS/roster",
    { playerSlug: lal.slug, fromTeam: "LAL", reason: "Stale source roster" }, 409, "PATCH");
  await write("/teams/LAL/roster", {
    playerSlug: lal.slug, fromTeam: "BOS", reason: "Restore the assignment",
  }, 200, "PATCH");
  assert.equal((await get(`/players/${lal.slug}`)).player.team, "LAL");
  const { id, abbreviation } = fixture.tradablePick;
  const opposite = abbreviation === "LAL" ? "BOS" : "LAL";
  const proposal = {
    participants: [ { team: "BOS", signed: true }, { team: "LAL", signed: false }, { team: "NYK", signed: true } ],
    assets: [
      { fromTeam: "BOS", toTeam: "LAL", playerSlug: bos.slug },
      { fromTeam: "LAL", toTeam: "NYK", playerSlug: lal.slug },
      { fromTeam: "NYK", toTeam: "BOS", playerSlug: nyk.slug },
      { fromTeam: abbreviation, toTeam: opposite, pickId: id },
    ],
    notes: "Fixture three-team trade",
  };
  const preview = await write("/trades/validate", proposal);
  assert.equal(preview.valid, false);
  assert.equal(preview.issues.find((issue) => issue.code === "MISSING_SIGNATURE").overridable, false);
  const stale = await write("/trades/validate", {
    ...proposal, assets: [{ ...proposal.assets[0], playerSlug: lal.slug }, ...proposal.assets.slice(2)],
  });
  assert.ok(stale.issues.find((issue) => issue.code === "ASSET_UNAVAILABLE").message.startsWith(lal.name));
  const unknown = await write("/trades/validate", {
    ...proposal, assets: [{ ...proposal.assets[0], playerSlug: "unknown-player" }, ...proposal.assets.slice(1)],
  }, 400);
  assert.equal(unknown.error.details.field, "playerSlug");
  await write("/trades/approve", { ...proposal, overrideReason: "A signature is still required." }, 409);
  assert.deepEqual((await admin("/trades")).trades, []);
  const signed = { ...proposal, participants: proposal.participants.map((item) => ({ ...item, signed: true })) };
  const direct = await write("/trades/approve", signed, 201);
  assert.equal(direct.undoable, true);
  assert.equal(direct.data.checklist[0].playerName, bos.name);
  assert.equal((await admin("/audit?kind=TRADE_PENDING")).entries.length, 0);
  assert.equal((await get(`/players/${bos.slug}`)).player.team, "LAL");
  await write(`/audit/${direct.auditId}/undo`);
  assert.equal((await get(`/players/${bos.slug}`)).player.team, "BOS");
  assert.deepEqual((await admin("/trades")).trades, []);

  const trade = (await write("/trades", proposal, 201)).data;
  assert.equal((await admin(`/trades/${trade.id}`)).status, "PENDING");
  assert.ok((await admin("/audit?kind=TRADE_PENDING")).entries.length > 0);
  await write(`/trades/${trade.id}/approve`, { overrideReason: "The signature is still required." }, 409);
  const signatures = { signatures: ["BOS", "LAL", "NYK"] };
  const firstApproval = await write(`/trades/${trade.id}/approve`, signatures);
  assert.equal(firstApproval.undoable, true);
  await write(`/audit/${firstApproval.auditId}/undo`);
  assert.equal((await admin(`/trades/${trade.id}`)).status, "PENDING");
  const approval = await write(`/trades/${trade.id}/approve`, signatures);
  assert.equal(approval.data.checklist.length, 4);
  assert.equal((await get(`/players/${bos.slug}`)).player.team, "LAL");
  assert.equal((await get(`/players/${lal.slug}`)).player.team, "NYK");
  assert.equal((await get(`/players/${nyk.slug}`)).player.team, "BOS");
  assert.ok((await get("/transactions?team=LAL&kind=TRADE_APPROVED")).transactions.some(
    (entry) => entry.id === approval.auditId));
  await write(`/trades/${trade.id}/revert`, { reason: "Fixture revert" });
  assert.equal((await get(`/players/${bos.slug}`)).player.team, "BOS");
  assert.deepEqual((await get("/transactions?kind=TRADE_APPROVED")).transactions, []);
  const rejected = (await write("/trades", proposal, 201)).data;
  assert.equal((await write(`/trades/${rejected.id}/reject`, { reason: "Fixture rejection" })).data.status, "REJECTED");
  assert.ok((await admin("/audit?kind=TRADE_REJECTED")).entries.length > 0);
  return proposal;
}

async function realLimits() {
  const full = await get("/teams/BOS");
  let payroll = full.cap.used;
  for (const player of full.roster) {
    if (payroll === 45) break;
    const newCost = Math.min(4, player.salaryCost + 45 - payroll);
    if (newCost === player.salaryCost) continue;
    await write(`/players/${player.slug}/contract`, {
      salaryCost: newCost, reason: "Set a payroll at the seeded cap",
    }, 200, "PATCH");
    payroll += newCost - player.salaryCost;
  }
  assert.equal((await get("/teams/BOS")).cap.used, 45);
  const bidder = (await admin("/free-agents")).freeAgents.find((a) => a.player.slug === fixturePlayers[0]);
  const cap = await write(`/free-agents/${bidder.id}/bids`, { team: "BOS", salaryCost: 1 }, 409);
  assert.equal(cap.error.code, "CAP_EXCEEDED");
  await write(`/free-agents/${bidder.id}/bids`, { team: "SEA", salaryCost: 5 }, 400);
  assert.equal((await write(`/free-agents/${bidder.id}/bids`, {
    team: "ZZZ", salaryCost: 1,
  }, 400)).error.details.field, "team");

  const { roster: lal } = await get("/teams/LAL");
  const { roster: bos } = await get("/teams/BOS");
  const participants = [{ team: "BOS", signed: true }, { team: "LAL", signed: true }];
  const incoming = {
    participants, assets: [{ fromTeam: "LAL", toTeam: "BOS", playerSlug: lal.at(-1).slug }],
  };
  const preview = await write("/trades/validate", incoming);
  assert.equal(preview.issues.find((issue) => issue.code === "CAP_EXCEEDED").overridable, true);
  const pending = (await write("/trades", incoming, 201)).data;
  await write(`/trades/${pending.id}/approve`, {}, 409);
  await write(`/trades/${pending.id}/approve`, { overrideReason: "   " }, 400);
  const reason = "The League Office approved the one-player cap exception.";
  const override = await write(`/trades/${pending.id}/approve`, { overrideReason: reason });
  assert.equal(override.data.decisionNotes, reason);
  assert.ok((await get("/transactions?kind=TRADE_APPROVED")).transactions.some(
    (entry) => entry.id === override.auditId && entry.summary.includes(reason)));
  assert.equal((await admin("/audit?kind=TRADE_APPROVED")).entries.find(
    (entry) => entry.id === override.auditId).after.decisionNotes, reason);
  const roster = await write(`/free-agents/${bidder.id}/bids`, { team: "BOS", salaryCost: 1 }, 409);
  assert.match(roster.error.message, /roster is full/i);
  const rosterTrade = await write("/trades/validate", {
    ...incoming, assets: [{ ...incoming.assets[0], playerSlug: lal[0].slug }],
  });
  assert.equal(rosterTrade.issues.find((issue) => issue.code === "ROSTER_LIMIT").overridable, true);
  await write(`/trades/${pending.id}/revert`, { reason: "Restore the test rosters" });

  const outgoing = bos.reduce((a, b) => a.salaryCost <= b.salaryCost ? a : b);
  const overCap = await write("/settings", {
    salaryCap: 44 - outgoing.salaryCost, confirmation: "CAPS", reason: "Exercise a cap reduction",
  }, 200, "PATCH");
  const shedding = await write("/trades/validate", {
    participants, assets: [{ fromTeam: "BOS", toTeam: "LAL", playerSlug: outgoing.slug }],
  });
  assert.ok(shedding.teams.find((team) => team.team === "BOS").capAfter > overCap.data.salaryCap);
  assert.ok(!shedding.issues.some((issue) => issue.team === "BOS" && issue.code === "CAP_EXCEEDED"));
  await write(`/audit/${overCap.auditId}/undo`);

  const max = await write("/settings", {
    maxIndividualSalary: 3, confirmation: "CAPS", reason: "Exercise the individual limit",
  }, 200, "PATCH");
  const maxSalary = await write("/trades/validate", {
    participants, assets: [{ fromTeam: "BOS", toTeam: "LAL", playerSlug: bos.find((p) => p.salaryCost === 4).slug }],
  });
  assert.equal(maxSalary.issues.find((issue) => issue.code === "MAX_SALARY").overridable, false);
  await write(`/audit/${max.auditId}/undo`);
}

async function freeAgencyAndTeams() {
  const roster = (await get("/teams/LAL")).roster;
  const rotation = roster.map((p, i) => ({
    playerSlug: p.slug, rotationOrder: i + 1, isStarter: i < 5, targetMinutes: i < 5 ? 30 : null,
  }));
  const updated = await write("/teams/LAL/rotation", { players: rotation }, 200, "PUT");
  assert.equal(updated.data[0].targetMinutes, 30);
  const amended = await write(`/players/${roster[0].slug}/contract`,
    { status: "EXPIRING", endSeasonYear: 2026, reason: "Fixture contract renewal" }, 200, "PATCH");
  assert.equal(amended.data.endSeasonYear, 2026);
  const tactics = { pace: 1, threePointEmphasis: 2, defensiveFocus: "PERIMETER",
    loadManagement: 1, developmentPlan: "SHOOTING", notes: "Shoot more" };
  assert.deepEqual((await write("/teams/LAL/tactics", tactics, 200, "PUT")).data, tactics);
  const staff = await write("/teams/LAL/staff/HEAD_COACH", { name: "Fixture Coach", quality: 7, plan: "Bench minutes" }, 200, "PUT");
  assert.equal(staff.data.quality, 7);
  const listed = (await write("/free-agents", { playerSlug: fixturePlayers[2], allowedTeams: ["SEA"] }, 201)).data;
  await write(`/free-agents/${listed.id}/bids`, { team: "LVJ", salaryCost: 2 }, 409);
  await write(`/free-agents/${listed.id}/bids`, { team: "SEA", salaryCost: 9 }, 400);
  await write(`/free-agents/${listed.id}/bids`, { team: "SEA", salaryCost: 2 }, 201);
  const bid = (await write(`/free-agents/${listed.id}/bids`, { team: "SEA", salaryCost: 3 }, 201)).data;
  assert.equal(bid.attempt, 2);
  await write(`/free-agents/${listed.id}/bids`, { team: "SEA", salaryCost: 4 }, 409);
  const adminListing = (await admin("/free-agents")).freeAgents.find((a) => a.id === listed.id);
  assert.equal(adminListing.bids.length, 2);
  assert.equal(adminListing.bids[1].valid, true);
  const publicListing = (await get("/free-agents")).freeAgents.find((a) => a.id === listed.id);
  assert.equal(publicListing.salaryCost, null);
  assert.equal(publicListing.bids, undefined);
  const signing = await write(`/free-agents/${listed.id}/award`, { bidId: bid.id });
  assert.equal(signing.data.salaryCost, 3);
  assert.equal((await get(`/players/${fixturePlayers[2]}`)).player.team, "SEA");
  const released = await write(`/players/${fixturePlayers[2]}/release`, { reason: "Fixture release" });
  assert.equal(released.data.status, "AVAILABLE");
  assert.equal(released.data.id, listed.id);
  const reopened = (await admin("/free-agents")).freeAgents.find((a) => a.id === released.data.id);
  assert.deepEqual(reopened.bids, []);
  await write(`/free-agents/${released.data.id}/award`, { bidId: bid.id }, 400);
  for (const attempt of [1, 2]) {
    const next = await write(`/free-agents/${released.data.id}/bids`, { team: "SEA", salaryCost: 2 }, 201);
    assert.equal(next.data.attempt, attempt);
  }
  await write(`/free-agents/${released.data.id}/bids`, { team: "SEA", salaryCost: 2 }, 409);
  assert.ok((await admin("/audit?kind=FREE_AGENT_BID")).entries.length >= 4);
  await write(`/free-agents/${released.data.id}/close`, { reason: "Fixture closure" });
  return roster[0].slug;
}

async function job(mode, confirmation = {}, { cancel = false, whileRunning } = {}) {
  const preview = await write("/simulate/preview", { mode });
  assert.ok(preview.gameCount > 0);
  let result = await write("/simulate", { mode, ...confirmation }, 202);
  if (cancel) await write(`/simulate/${result.id}/cancel`);
  if (whileRunning) await whileRunning(result);
  const until = Date.now() + 120_000;
  while (result.status === "RUNNING" && Date.now() < until) {
    await sleep(50);
    result = await admin(`/simulate/${result.id}`);
  }
  assert.ok(["COMPLETED", "CANCELLED"].includes(result.status), JSON.stringify(result));
  if (cancel) assert.equal(result.status, "CANCELLED");
  assert.equal(result.completedGames, result.gameIds.length);
  assert.ok(result.auditId);
  return result;
}

async function engineFlow(proposal, expiredSlug) {
  const beforeDay = await call("/status");
  const day = await job("DAY");
  const afterDay = await call("/status", { headers: { "If-None-Match": beforeDay.headers.get("etag") } });
  assert.equal(afterDay.value.simDay, beforeDay.value.simDay + 1);
  const game = await get(`/games/${day.gameIds[0]}`);
  assert.equal(game.game.status, "FINAL");
  assert.equal(game.home.totals.points, game.game.homeScore);
  assert.ok(game.away.lines.length >= 5);
  const stats = await get("/leaders?stat=PTS");
  assert.ok(stats.leaders.length > 0);
  const playerStats = await get(`/players/${stats.leaders[0].player.slug}`);
  assert.ok(playerStats.currentSeasonStats.games > 0);
  assert.ok(playerStats.gameLog[0].line.points > 0);
  await write("/simulate", { mode: "WEEK" }, 400);
  await job("WEEK", { confirmed: true }, { cancel: true });
  await write("/simulate/preview", { mode: "TO_DEADLINE" });
  await job("TO_END_OF_SEASON", { confirmation: "FINISH" }, {
    whileRunning: async () => {
      const busy = await write("/popularity", { value: 71, reason: "A write during simulation" }, 409);
      assert.equal(busy.error.code, "SIMULATION_BUSY");
      assert.notEqual((await get("/status")).popularity, 71);
    },
  });
  assert.equal((await get("/status")).tradeDeadlinePassed, true);
  const deadline = await write("/trades/validate", proposal);
  assert.equal(deadline.issues.find((issue) => issue.code === "TRADE_DEADLINE").overridable, true);
  const late = (await write("/trades", proposal, 201)).data;
  const signatures = proposal.participants.map((participant) => participant.team);
  await write(`/trades/${late.id}/approve`, { signatures }, 409);
  const approved = await write(`/trades/${late.id}/approve`, {
    signatures, overrideReason: "The League Office allowed this deadline exception.",
  });
  assert.equal(approved.data.status, "APPROVED");
  await write(`/trades/${late.id}/revert`, { reason: "Restore rosters before postseason" });

  const toPlayIn = await advance("REGULAR_SEASON");
  assert.equal(toPlayIn.data.phase, "PLAY_IN");
  const phaseTag = (await call("/status")).headers.get("etag");
  const rolledBackRun = await job("NEXT_GAME");
  const rollback = await write(`/snapshots/${toPlayIn.auditId}/rollback`, {
    confirmation: "ROLLBACK", reason: "Replay the phase transition",
  });
  assert.equal(rollback.data.phase, "REGULAR_SEASON");
  const restored = await call("/status", { headers: { "If-None-Match": phaseTag } });
  assert.equal(restored.value.phase, "REGULAR_SEASON");
  assert.equal(restored.value.simDay, toPlayIn.data.simDay);
  assert.deepEqual((await get("/schedule?stage=PLAY_IN")).games, []);
  await call(`/games/${rolledBackRun.gameIds[0]}`, { code: 404 });
  assert.equal((await admin("/audit?kind=SIM_RUN")).entries.find(
    (entry) => entry.id === rolledBackRun.auditId).rolledBackById, rollback.auditId);
  assert.equal((await advance("REGULAR_SEASON")).data.phase, "PLAY_IN");
  const postseasonAsset = proposal.assets.at(-1);
  const postseasonTrade = {
    participants: [postseasonAsset.fromTeam, postseasonAsset.toTeam].map((team) => ({ team, signed: true })),
    assets: [postseasonAsset],
  };
  const postseason = (await write("/trades", postseasonTrade, 201)).data;
  await write(`/trades/${postseason.id}/approve`, {}, 409);
  await write(`/trades/${postseason.id}/approve`, { overrideReason: "Play-in deadline exception" });
  await write(`/trades/${postseason.id}/revert`, { reason: "Restore the original pick owner" });
  const team = await get("/teams/LAL");
  await write("/teams/LAL/rotation", { players: team.roster.map((p) => ({
    playerSlug: p.slug, rotationOrder: p.rotationOrder, isStarter: p.isStarter, targetMinutes: p.targetMinutes,
  })) }, 200, "PUT");

  const injured = database((db) => {
    const row = db.prepare(`
      SELECT p.slug, p.id AS playerId, prior.id AS gameId, upcoming.seasonId
      FROM Game upcoming JOIN RosterSpot r ON r.teamId=upcoming.homeTeamId
      JOIN Player p ON p.id=r.playerId JOIN BoxScoreLine b ON b.playerId=p.id
      JOIN Game prior ON prior.id=b.gameId AND prior.seasonId=upcoming.seasonId
      WHERE upcoming.stage='PLAY_IN' AND prior.stage='REGULAR_SEASON' AND prior.revealedAt IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM Injury i WHERE i.playerId=p.id AND i.gamesRemaining>0)
      ORDER BY upcoming.day, upcoming.id, prior.day DESC, p.id LIMIT 1
    `).get();
    db.prepare(`
      INSERT INTO Injury(playerId,seasonId,gameId,description,gamesOut,gamesRemaining)
      VALUES (?,?,?,'Rehearsal injury',1,1)
    `).run(row.playerId, row.seasonId, row.gameId);
    return row;
  });
  const injuredPlayer = (await get(`/players/${injured.slug}`)).player;
  assert.equal(injuredPlayer.injured, true);
  assert.equal((await get(`/games/${injured.gameId}`)).injuries.find((entry) => entry.playerSlug === injured.slug).playerName, injuredPlayer.name);
  const beforeHidden = await call("/status");
  const next = await job("NEXT_GAME");
  await call("/status", { headers: { "If-None-Match": beforeHidden.headers.get("etag") }, code: 304 });
  assert.equal((await get(`/players/${injured.slug}`)).player.injured, true);
  const held = await get(`/games/${next.gameIds[0]}`);
  assert.equal(held.game.status, "SCHEDULED");
  assert.equal(held.game.homeScore, null);
  assert.deepEqual(held.home.lines, []);
  assert.ok((await admin("/playoffs")).games.some((g) => g.id === held.game.id && g.status === "FINAL"));
  await advance("PLAY_IN", 409);
  const heldGameTag = (await call(`/games/${held.game.id}`)).headers.get("etag");
  await write("/playoffs/reveal", { gameIds: next.gameIds });
  const revealed = await call(`/games/${held.game.id}`, { headers: { "If-None-Match": heldGameTag } });
  assert.equal(revealed.value.game.status, "FINAL");
  assert.ok((await get("/status")).simDay > beforeHidden.value.simDay);
  assert.ok((await admin("/audit?kind=POSTSEASON_REVEAL")).entries.length > 0);
  assert.equal((await get(`/players/${injured.slug}`)).player.injured, false);
  const rest = await job("FINISH_ROUND", { confirmed: true });
  await write("/playoffs/reveal", { gameIds: rest.gameIds });
  assert.equal((await get("/playoffs")).playIn.length, 6);
  assert.equal((await advance("PLAY_IN")).data.phase, "PLAYOFFS");
  const beforeSeries = await call("/status");
  const bracket = await call("/playoffs");
  const series = await job("FINISH_SERIES", { confirmed: true });
  assert.ok(series.completedGames >= 4);
  await call("/status", { headers: { "If-None-Match": beforeSeries.headers.get("etag") }, code: 304 });
  await call("/playoffs", { headers: { "If-None-Match": bracket.headers.get("etag") }, code: 304 });
  const injuredPlayoffSlug = database((db) => {
    const match = db.prepare(`SELECT p.slug, p.id AS playerId, g.seasonId FROM Game g
      JOIN RosterSpot r ON r.teamId=g.homeTeamId JOIN Player p ON p.id=r.playerId
      WHERE g.id=? AND NOT EXISTS (SELECT 1 FROM Injury i WHERE i.playerId=p.id AND i.gamesRemaining>0)
      ORDER BY p.id LIMIT 1`).get(series.gameIds[0]);
    db.prepare(`INSERT INTO Injury(playerId,seasonId,gameId,description,gamesOut,gamesRemaining)
      VALUES (?,?,?,'Rehearsal playoff injury',10,10)`).run(match.playerId, match.seasonId, series.gameIds[0]);
    return match.slug;
  });
  assert.ok((await get("/playoffs")).series.every((s) => s.winnerTeam === null));
  assert.equal((await get(`/players/${injuredPlayoffSlug}`)).player.injured, false);
  await write("/playoffs/reveal", { gameIds: series.gameIds });
  const publicBracket = await call("/playoffs", { headers: { "If-None-Match": bracket.headers.get("etag") } });
  assert.ok(publicBracket.value.series.some((s) => s.winnerTeam));
  assert.ok((await get("/status")).simDay > beforeSeries.value.simDay);
  assert.equal((await get(`/players/${injuredPlayoffSlug}`)).player.injured, true);
  const finish = await job("FINISH_PLAYOFFS", { confirmation: "FINISH" });
  assert.equal(finish.completion.seasonCompleted, true);
  assert.equal(finish.completion.stageCompleted, true);
  assert.ok(finish.completion.completedRounds.includes("FINALS"));
  assert.ok(finish.completion.championTeamId > 0);
  assert.ok((await get("/playoffs")).series.every((s) => s.round !== "FINALS" || s.winnerTeam === null));
  await write("/playoffs/reveal", { gameIds: finish.gameIds });
  const finishedBracket = await get("/playoffs");
  assert.equal(finishedBracket.series.length, 15);
  const winner = finishedBracket.series.find((s) => s.round === "FINALS").winnerTeam;
  assert.equal((await get(`/teams/${winner}`)).team.id, finish.completion.championTeamId);
  const outstanding = (await write("/trades", postseasonTrade, 201)).data;
  assert.equal((await advance("PLAYOFFS")).data.phase, "COMPLETE");
  const closed = await write(`/trades/${outstanding.id}/approve`, {
    overrideReason: "A deadline exception cannot reopen a completed season",
  }, 409);
  assert.equal(closed.error.details.issues.find((issue) => issue.code === "INVALID_PHASE").overridable, false);
  const draft = await get("/draft?season=2027");
  assert.equal(draft.picks.find((pick) => pick.id === postseasonAsset.pickId).ownerTeam, postseasonAsset.fromTeam);
  assert.equal((await advance("COMPLETE")).data.seasonYear, 2027);
  assert.equal((await get(`/players/${expiredSlug}`)).contract, null);
  const carried = (await get("/free-agents?season=2027")).freeAgents;
  for (const slug of [fixturePlayers[0], fixturePlayers[2], expiredSlug]) {
    assert.ok(carried.some((listing) => listing.player.slug === slug && listing.status === "AVAILABLE"));
  }
  assert.equal((await advance("OFFSEASON")).data.phase, "DRAFT_LOTTERY");
  const lotteryBoard = (await write("/lottery/run")).data;
  const lottery = lotteryBoard.lottery;
  assert.equal(lottery.slots.length, 16);
  assert.deepEqual((await get("/draft")).lottery.slots, []);
  const secretPicks = lotteryBoard.picks.filter((p) => p.pickNumber <= 16 && p.ownerTeam !== null);
  assert.ok(secretPicks.length > 0);
  await Promise.all(secretPicks.map(async (pick) => {
    const team = await get(`/teams/${pick.ownerTeam}`);
    assert.equal(team.picks.find((publicPick) => publicPick.id === pick.id)?.pickNumber, null);
  }));
  const revealedPick = secretPicks.find((pick) => pick.pickNumber === 16);
  assert.equal((await write("/lottery/reveal")).data.lottery.revealedCount, 1);
  if (revealedPick) {
    const team = await get(`/teams/${revealedPick.ownerTeam}`);
    assert.equal(team.picks.find((publicPick) => publicPick.id === revealedPick.id).pickNumber, 16);
  }
  const partial = await get("/draft");
  assert.deepEqual(partial.lottery.slots, lottery.slots.slice(0, 1));
  assert.equal(partial.picks.filter((p) => p.pickNumber !== null).length, 49);
  await write("/lottery/reveal", { count: 15 });
  assert.equal((await get("/draft")).lottery.slots.length, 16);
  assert.equal((await advance("DRAFT_LOTTERY")).data.phase, "DRAFT");
}

try {
  const fixture = prepare();
  await refusesWeakProductionToken();
  await start();
  await authAndPublicLimits();
  const teams = await publicAndRecovery();
  await expansion(teams);
  const proposal = await draftAndTrades(fixture);
  assert.equal((await get("/teams/BOS")).cap.rosterCount, 14);
  assert.equal((await advance("DRAFT")).data.phase, "REGULAR_SEASON");
  await realLimits();
  const expiredSlug = await freeAgencyAndTeams();
  await engineFlow(proposal, expiredSlug);
  console.log("HTTP smoke passed with regular season, play-in, playoffs, and the next lottery.");
  database((db) => {
    assert.equal(db.prepare("PRAGMA quick_check").get().quick_check, "ok");
    assert.deepEqual(db.prepare("PRAGMA foreign_key_check").all(), []);
  });
} catch (error) {
  console.error(log);
  throw error;
} finally {
  await stop();
}
