import assert from "node:assert/strict";
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { setTimeout as sleep } from "node:timers/promises";
import { test } from "node:test";
import { prepare, withDatabase, fixturePlayers } from "./fixture.mjs";
import { serve } from "./http.mjs";
import { teamEdits, oversizedRoster } from "./team-edits.mjs";
import { publishedGames } from "./game-reads.mjs";

const seedPath = resolve(process.argv[2]);
const executable = resolve(process.argv[3]);

async function runCase(run, { synthetic = true } = {}) {
  const scratch = mkdtempSync(join(tmpdir(), "nba-api-test-"));
  try {
    const dbPath = join(scratch, "league.db");
    const snapshotDir = join(scratch, "office-snapshots");
    const fixture = prepare(seedPath, dbPath, { synthetic });
    const http = await serve({ executable, dbPath, snapshotDir });
    const database = (use) => withDatabase(dbPath, use);
    try {
      await run({ ...http, database, dbPath, snapshotDir, fixture });
      database((db) => {
        assert.equal(db.prepare("PRAGMA quick_check").get().quick_check, "ok");
        assert.deepEqual(db.prepare("PRAGMA foreign_key_check").all(), []);
      });
    } catch (error) {
      console.error(http.log());
      throw error;
    } finally {
      await http.stop();
    }
  } finally {
    rmSync(scratch, { recursive: true, force: true });
  }
}

async function authAndPublicLimits(context) {
  const { call } = context;
  const otherIp = { "CF-Connecting-IP": "192.0.2.11" };
  await call("/standings", { headers: otherIp });
  await call("/schedule", { headers: otherIp });
  for (const budget of [10, 1200]) {
    for (let attempt = 0; ; attempt++) {
      assert.ok(attempt < 3, "Could not complete the HTTP burst in one window");
      const headers = { "CF-Connecting-IP": `192.0.2.${(budget === 10 ? 20 : 30) + attempt}` };
      const auth = budget === 10;
      if (auth) headers.Authorization = "Bearer invalid-test-token";
      const start = Math.floor(Date.now() / 10_000);
      for (let i = 0; i < budget; i += 10) {
        await Promise.all(Array.from({ length: 10 }, async (_, j) => {
          if (auth) {
            const denied = await call("/admin/overview", { headers, code: 401 });
            assert.equal(denied.value.error.code, "UNAUTHORIZED");
          } else await call(j % 2 ? "/schedule" : "/standings", { headers });
        }));
      }
      try {
        const limited = await call(auth ? "/admin/overview" : "/teams", { headers, code: 429 });
        assert.equal(limited.value.error.code, "RATE_LIMITED");
        assert.ok(Number(limited.headers.get("retry-after")) > 0);
      } catch (error) {
        if (start !== Math.floor(Date.now() / 10_000)) continue;
        throw error;
      }
      delete headers.Authorization;
      await call("/admin/overview", { admin: true, headers });
      break;
    }
  }
  await call("/admin/overview", { headers: otherIp, code: 401 });
  await call("/standings", { headers: otherIp });
}

async function publicAndRecovery(context) {
  const { call, get, admin, write, dump, database, dbPath, snapshotDir } = context;
  const teamsResponse = await call("/teams");
  const { teams } = teamsResponse.value;
  assert.equal(teams.length, 32);
  assert.match(teamsResponse.headers.get("cache-control"), /^public,/);
  const etag = teamsResponse.headers.get("etag");
  assert.equal((await call("/teams", { headers: { "If-None-Match": `W/${etag}` }, code: 304 })).value, null);
  const { conferences, divisions } = await get("/standings");
  assert.deepEqual(conferences.map((group) => group.conference), ["EAST", "WEST"]);
  for (const conference of conferences) {
    assert.equal(conference.teams.length, 16);
    assert.deepEqual(conference.teams.map((row) => row.team).sort(), teams
      .filter((team) => team.conference === conference.conference).map((team) => team.abbreviation).sort());
  }
  assert.equal(divisions.length, 6);
  for (const division of divisions) {
    assert.deepEqual(division.teams.map((row) => row.team).sort(), teams.filter((team) =>
      team.conference === division.conference && team.division === division.division).map((team) => team.abbreviation).sort());
  }
  assert.deepEqual(divisions.flatMap((d) => d.teams.map((team) => team.team)).sort(), teams.map((team) => team.abbreviation).sort());
  assert.deepEqual((await get("/schedule?team=LAL&limit=2")).games, []);
  assert.equal((await get("/teams/LAL")).cap.rosterCount, 15);
  database((db) => db.exec(`
    UPDATE Player SET position='PG' WHERE slug='api-fixture-bos-1';
    UPDATE Player SET secondaryPosition='PG' WHERE slug='api-fixture-bos-2';
  `));
  const search = "/players?q=fixture%20bos&position=PG&limit=1";
  const page = await get(search);
  assert.deepEqual(page.players.map((p) => p.slug), ["api-fixture-bos-1"]);
  assert.equal(page.nextOffset, 1);
  const next = await get(search + "&offset=" + page.nextOffset);
  assert.deepEqual(next.players.map((p) => p.slug), ["api-fixture-bos-2"]);
  assert.equal(next.nextOffset, null);
  for (const name of ["josé núñez", "Jose Nunez", "NUÑEZ"]) {
    const query = encodeURIComponent(name);
    assert.equal((await get(`/players?q=${query}&position=SF&limit=1`)).players[0].slug, "jose-nunez");
  }
  assert.equal((await get("/leaders?stat=PTS")).minGames, 1);
  assert.deepEqual((await get("/playoffs")).series, []);
  const foldedName = await get(`/players?q=${encodeURIComponent("DORDE ŁUKASZ")}`);
  assert.deepEqual(foldedName.players.map(({ slug }) => slug), ["display-name-fixture"]);
  assert.equal((await get("/draft?season=2026")).year, 2026);
  await call("/draft?season=2026&year=2027", { code: 400 });
  assert.ok((await get("/free-agents")).freeAgents.some((row) => row.player.slug === fixturePlayers[0]));
  assert.deepEqual((await get("/transactions?team=LAL")).transactions, []);
  assert.deepEqual((await get("/popularity")).history, []);
  await call("/popularity?season=2027", { code: 404 });
  await call("/games/999999", { code: 404 });
  await call("/players?limit=0", { code: 400 });
  await call("/not-a-route", { code: 404 });
  await call("/admin/not-a-route", { code: 401 });
  await call("/admin/not-a-route", { admin: true, code: 404 });
  assert.equal((await call("/teams", { method: "POST", code: 405 })).headers.get("allow"), "GET");
  assert.equal((await call("/admin/trades", { admin: true, method: "DELETE", code: 405 })).headers.get("allow"), "GET, POST");
  for (const route of ["/draft/picks/undo", "/trades/approve", "/expansion/picks/undo"]) {
    assert.equal((await call(`/admin${route}`, { admin: true, method: "DELETE", code: 405 })).headers.get("allow"), "POST");
    assert.equal((await call(`/admin${route}`, { admin: true, code: 405 })).headers.get("allow"), "POST");
  }
  for (const route of ["/simulate/1", "/dump"]) {
    await call(`/admin${route}?unexpected=1`, { admin: true, code: 400 });
  }
  for (const route of ["/snapshots/1/rollback", "/audit/1/undo"]) {
    await call(`/admin${route}?unexpected=1`, { admin: true, body: {}, code: 400 });
  }
  await call(`/admin/overview?x=${"a".repeat(2100)}`, { admin: true, code: 400 });
  await call(`/health?x=${"a".repeat(2100)}`, { code: 400 });
  assert.equal((await call("/admin/popularity", { admin: true, body: {}, code: 415,
    headers: { "Content-Type": "text/plain" } })).value.error.code, "UNSUPPORTED_MEDIA_TYPE");
  await call("/admin/simulate/preview", { admin: true, body: { mode: "DAY" }, code: 409,
    headers: { "Content-Type": "Application/JSON; charset=utf-8" } });
  await call("/health");
  for (const headers of [{}, { Authorization: "Bearer incorrect" }]) {
    for (const [method, path, body] of [
      ["POST", "/popularity", { value: 56, reason: "Unauthorized" }],
      ["PUT", "/teams/LAL/staff/HEAD_COACH", { quality: 9 }],
      ["PATCH", "/settings", { rosterMax: 16, reason: "Unauthorized" }],
      ["GET", "/dump"],
    ]) {
      const denial = await call("/admin" + path, { method, body, headers: { ...headers, "CF-Connecting-IP": "192.0.2.5" }, code: 401 });
      assert.equal(denial.headers.get("www-authenticate"), "Bearer");
      assert.equal(denial.headers.has("content-disposition"), false);
    }
  }
  const padded = JSON.stringify({ value: 56, reason: "Boundary edit" }).padEnd(65536);
  for (const raw of ["{", '{"value":56,"value":58,"reason":"Duplicate"}']) {
    const invalid = await call("/admin/popularity", { admin: true, raw, code: 400 });
    assert.equal(invalid.value.error.code, "INVALID_REQUEST");
  }
  async function* chunks() { yield padded.slice(0, 65530); yield padded.slice(65530) + " "; }
  for (const raw of [padded + " ", chunks()]) {
    const large = await call("/admin/popularity", { admin: true, raw, code: 413 });
    assert.equal(large.value.error.code, "PAYLOAD_TOO_LARGE");
  }
  assert.deepEqual((await admin("/audit")).entries, []);
  assert.equal((await get("/status")).popularity, 50);
  await call("/admin/overview", { code: 401 });
  await call("/admin/settings", { headers: { Authorization: "Bearer wrong" }, code: 401 });
  assert.equal((await admin("/overview")).status.phase, "EXPANSION_DRAFT");
  const settings = await admin("/settings");
  assert.deepEqual(
    [settings.salaryCap, settings.maxIndividualSalary, settings.rosterMin, settings.rosterMax],
    [45, 4, 12, 15],
  );
  await write("/settings", { expectedSeasonYear: 2026, salaryCap: 46, reason: "Rehearsal cap" }, 400, "PATCH");
  const invalid = await write("/settings", { expectedSeasonYear: 2026, rosterMax: null, reason: "Null setting" }, 400, "PATCH");
  assert.equal(invalid.error.details.field, "rosterMax");
  await write("/settings", { expectedSeasonYear: 2026, rosterMax: settings.rosterMax, reason: "Unchanged setting" }, 409, "PATCH");
  assert.deepEqual((await admin("/snapshots")).snapshots, []);
  assert.equal(existsSync(snapshotDir), false);
  writeFileSync(snapshotDir, "obstruct checkpoint");
  await write("/popularity", { value: 56, reason: "Failed checkpoint" }, 500);
  assert.deepEqual((await admin("/audit")).entries, []);
  assert.equal((await admin("/overview")).status.popularity, 50);
  assert.equal(database((db) => db.prepare("SELECT count(*) n FROM PopularityLog").get().n), 0);
  rmSync(snapshotDir);
  const boundary = await call("/admin/popularity", { admin: true, raw: padded });
  assert.equal(boundary.value.data.newValue, 56);
  await write(`/audit/${boundary.value.auditId}/undo`);
  assert.equal((await get("/status")).popularity, 50);
  const capChange = await write("/settings", { expectedSeasonYear: 2026,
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
  const toSkip = await write("/settings", { expectedSeasonYear: 2026,
    salaryCap: 46, reason: "Older checkpoint", confirmation: "CAPS",
  }, 200, "PATCH");
  const snap = await write("/snapshots", { reason: "Before test adjustment" }, 201);
  const status = await call("/status");
  const edit = await write("/popularity", { value: 55, reason: "Rehearsal adjustment", actorNote: "Office" });
  assert.equal(edit.data.newValue, 55);
  assert.equal(edit.undoable, true);
  await write(`/audit/${toSkip.auditId}/undo`, {}, 409);
  const changed = await call("/status", { headers: { "If-None-Match": status.headers.get("etag") } });
  assert.equal(changed.value.popularity, 55);
  assert.notEqual(changed.headers.get("etag"), status.headers.get("etag"));
  const audited = await admin("/audit?kind=POPULARITY_EDIT");
  assert.equal(audited.entries[0].actorNote, "Office");
  assert.equal(audited.entries[0].hasSnapshot, true);

  const concurrent = await Promise.all(Array.from({ length: 8 }, async (_, i) =>
    (await call("/admin/popularity", { admin: true, body: { value: 61 + i, reason: `Queued edit ${i}` } })).value));
  assert.equal(new Set(concurrent.map((row) => row.auditId)).size, 8);
  const auditedQueue = (await admin("/audit?kind=POPULARITY_EDIT&limit=8")).entries.reverse();
  const submitted = new Map(concurrent.map((row, i) => [row.auditId, 61 + i]));
  for (const row of auditedQueue) assert.equal(row.after.newValue, submitted.get(row.id));
  assert.equal((await get("/status")).popularity, auditedQueue.at(-1).after.newValue);
  assert.equal(auditedQueue[0].before, 55);
  for (let i = 1; i < auditedQueue.length; i++) {
    assert.equal(auditedQueue[i].before, auditedQueue[i - 1].after.newValue);
  }
  await write(`/audit/${edit.auditId}/undo`, {}, 404);
  assert.ok((await admin("/snapshots")).snapshots.some((s) => s.id === snap.auditId));
  const preview = await admin(`/snapshots/${snap.auditId}?limit=2`);
  assert.equal(preview.affectedEntries.length, 2);
  assert.equal(preview.nextOffset, 2);
  const newestPopularity = await get("/popularity?limit=2");
  assert.equal(newestPopularity.history.length, 2);
  assert.equal(newestPopularity.value, newestPopularity.history.at(-1).newValue);
  assert.equal(newestPopularity.nextOffset, 2);
  const edits = [edit, ...concurrent].sort((a, b) => b.auditId - a.auditId);
  let offset = 0;
  do {
    const page = await admin(`/snapshots/${snap.auditId}?limit=2&offset=${offset}`);
    const popularity = await get(`/popularity?limit=2&offset=${offset}`);
    const slice = edits.slice(offset, offset + 2);
    assert.deepEqual(page.affectedEntries.map((row) => row.id), [...edits, snap].slice(offset, offset + 2).map((row) => row.auditId));
    assert.deepEqual(popularity.history, slice.reverse().map((row) => row.data));
    assert.equal(page.nextOffset, offset + 2 < edits.length ? offset + 2 : null);
    assert.equal(popularity.nextOffset, page.nextOffset);
    offset = page.nextOffset;
  } while (offset !== null);
  await write(`/snapshots/${snap.auditId}/rollback`, { confirmation: "DROP", reason: "Wrong confirmation" }, 400);
  const snapshotFile = database((db) => db.prepare(
    "SELECT snapshotFile FROM LeagueTransaction WHERE id=?").get(snap.auditId).snapshotFile);
  const setSnapshotFile = (name) => database((db) => db.prepare(
    "UPDATE LeagueTransaction SET snapshotFile=? WHERE id=?").run(name, snap.auditId));
  const tampered = join(snapshotDir, "tampered.db");
  cpSync(join(snapshotDir, snapshotFile), tampered);
  setSnapshotFile("tampered.db");
  assert.equal((await admin(`/snapshots/${snap.auditId}`)).snapshot.recoverable, false);
  await write(`/snapshots/${snap.auditId}/rollback`, { revision: preview.revision, confirmation: "ROLLBACK", reason: "Invalid recovery point" }, 404);
  assert.equal((await admin("/overview")).status.popularity, newestPopularity.value);
  rmSync(tampered);
  setSnapshotFile(snapshotFile);
  const original = join(snapshotDir, snapshotFile);
  renameSync(original, `${original}.missing`);
  assert.equal((await admin(`/snapshots/${snap.auditId}`)).snapshot.recoverable, false);
  assert.equal((await admin("/snapshots")).snapshots.find((row) => row.id === snap.auditId).recoverable, false);
  await write(`/snapshots/${snap.auditId}/rollback`, { revision: preview.revision, confirmation: "ROLLBACK", reason: "Missing recovery point" }, 404);
  writeFileSync(original, "invalid SQLite page");
  assert.equal((await admin("/snapshots")).snapshots.find(row => row.id === snap.auditId).recoverable, true);
  const corruptPreview = await call(`/admin/snapshots/${snap.auditId}`, { admin: true, code: 409 });
  assert.equal(corruptPreview.value.error.code, "SNAPSHOT_INVALID");
  const rejected = await write(`/snapshots/${snap.auditId}/rollback`, {
    revision: preview.revision, confirmation: "ROLLBACK", reason: "Invalid recovery point",
  }, 409);
  assert.equal(rejected.error.code, "SNAPSHOT_INVALID");
  renameSync(`${original}.missing`, original);
  const rolledBack = await write(`/snapshots/${snap.auditId}/rollback`, { revision: preview.revision, confirmation: "ROLLBACK", reason: "Rehearsal" });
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
  const exportState = (db) => db.prepare(`
    SELECT t.id,t.notes,s.salaryCap,edit.rolledBackById FROM LeagueTransaction t
    JOIN SimSeason s ON s.id=t.seasonId JOIN LeagueTransaction edit ON edit.id=?
    ORDER BY t.id DESC LIMIT 1
  `).get(edit.auditId);
  const live = database(exportState);
  assert.equal(live.id, points.at(-1).auditId);
  assert.match(live.notes, /Retention check 8/);
  assert.equal(live.salaryCap, 46);
  assert.equal(live.rolledBackById, rolledBack.auditId);
  const exported = await dump();
  assert.equal(exported.status, 200);
  assert.match(exported.headers.get("content-disposition"), /nba-sim-.*\.db/);
  assert.equal(exported.headers.get("cache-control"), "private, no-store");
  const dumpPath = join(dbPath, "..", "exported.db");
  writeFileSync(dumpPath, Buffer.from(await exported.arrayBuffer()));
  const backup = new DatabaseSync(dumpPath, { readOnly: true });
  try {
    assert.deepEqual(exportState(backup), live);
    assert.equal(backup.prepare("PRAGMA quick_check").get().quick_check, "ok");
    assert.equal(backup.prepare("SELECT name FROM Player WHERE slug='jose-nunez'").get().name, "José Núñez");
  } finally {
    backup.close();
  }
  assert.ok((await call("/admin/dump", { admin: true, code: 429 })).headers.has("retry-after"));
  await call("/teams", { headers: { "If-None-Match": etag }, code: 304 });
  await Promise.all(Array.from({ length: 100 }, async () => {
    const response = await call("/teams", { headers: { "If-None-Match": etag }, code: 304 });
    assert.equal(response.headers.get("etag"), etag);
  }));
}

async function expansion(context, teams, recovery = false) {
  const { get, admin, write, advance, database } = context;
  assert.equal((await admin("/expansion")).protections.length, 30);
  await write("/expansion/lock", {}, 409);
  await advance("EXPANSION_DRAFT", 409);
  const protectedPlayers = new Set();
  const existing = teams.filter((team) => !team.isExpansion);
  const rosters = await Promise.all(existing.map((team) => get(`/teams/${team.abbreviation}`)));
  for (const { team, roster } of rosters) {
    const playerSlugs = roster.slice(0, 8).map((p) => p.slug);
    for (const slug of playerSlugs) protectedPlayers.add(slug);
    await write(`/expansion/protections/${team.abbreviation}`, { playerSlugs }, 200, "PUT");
  }
  await write("/expansion/lock");
  let state = (await write("/expansion/coin-toss")).data;
  assert.ok(["SEA", "LVJ"].includes(state.firstTeam));
  assert.equal(state.onTheClock, state.firstTeam);
  await write("/expansion/coin-toss", {}, 409);
  if (recovery) {
    const first = state.available[0];
    const another = state.available.find((p) => p.team === first.team && p.slug !== first.slug);
    async function rejectIneligible(slug) {
      const roster = () => database((db) => db.prepare("SELECT * FROM RosterSpot ORDER BY playerId").all());
      const before = roster();
      const denied = await write("/expansion/picks", { playerSlug: slug, team: state.onTheClock }, 409);
      assert.equal(denied.error.details.field, "playerSlug");
      assert.deepEqual(roster(), before);
      assert.deepEqual(await admin("/expansion"), state);
    }
    await rejectIneligible([...protectedPlayers][0]);
    const rosterAndContract = () => database((db) => db.prepare(`
      SELECT r.*,c.status,c.salaryCost,c.startSeasonYear,c.endSeasonYear
      FROM RosterSpot r JOIN PlayerContract c ON c.playerId=r.playerId WHERE r.playerId=?
    `).get(first.id));
    const original = rosterAndContract();
    await write("/expansion/picks", { playerSlug: first.slug, team: "BOS" }, 400);
    const checkpoint = await write("/snapshots", { reason: "Before expansion pick" }, 201);
    await write("/expansion/picks", { playerSlug: first.slug, team: state.onTheClock === "SEA" ? "LVJ" : "SEA" }, 409);
    const selected = await write("/expansion/picks", { playerSlug: first.slug, team: state.onTheClock }, 201);
    state = selected.data;
    assert.equal(state.picks.length, 1);
    assert.equal(state.picks[0].playerName, first.name);
    await rejectIneligible(another.slug);
    const published = async () => (await get("/transactions?kind=EXPANSION_SELECTION")).transactions.find((e) => e.id === selected.auditId);
    const announcement = await published();
    assert.deepEqual(announcement.teams, [first.team, state.firstTeam].sort());
    assert.equal(announcement.playerSlug, first.slug);
    const destination = rosterAndContract().teamId;
    database((db) => db.prepare("UPDATE RosterSpot SET teamId=? WHERE playerId=?").run(original.teamId, first.id));
    assert.equal((await write("/expansion/picks/undo", { expectedPickId: state.picks[0].id }, 409)).error.code, "ROSTER_CHANGED");
    const blocker = database((db) => {
      db.prepare("UPDATE RosterSpot SET teamId=? WHERE playerId=?").run(destination, first.id);
      return db.prepare("SELECT * FROM RosterSpot WHERE teamId=? AND rotationOrder IS NOT NULL LIMIT 1").get(original.teamId);
    });
    const moveBlocker = (order) => database((db) => assert.equal(db.prepare("UPDATE RosterSpot SET rotationOrder=? WHERE playerId=?")
      .run(order, blocker.playerId).changes, 1));
    moveBlocker(original.rotationOrder);
    assert.equal((await write("/expansion/picks/undo", { expectedPickId: state.picks[0].id }, 409)).error.code, "ROTATION_SLOT_OCCUPIED");
    moveBlocker(blocker.rotationOrder);
    const { revision } = await admin(`/snapshots/${checkpoint.auditId}`);
    const rollback = await write(`/snapshots/${checkpoint.auditId}/rollback`, { revision, confirmation: "ROLLBACK", reason: "Before expansion pick" });
    assert.equal((await admin("/expansion")).picks.length, 0);
    assert.equal((await admin(`/snapshots/${checkpoint.auditId}`)).affectedEntries.some((row) => row.id === selected.auditId), false);
    const rescue = await admin(`/snapshots/${rollback.auditId}`);
    assert.ok(rescue.reactivatedEntries.some((row) => row.id === selected.auditId));
    await write(`/audit/${rollback.auditId}/undo`);
    assert.equal((await admin("/expansion")).picks.length, 1);
    assert.deepEqual(await published(), announcement);
    state = (await write("/expansion/picks/undo", { expectedPickId: state.picks[0].id })).data;
    assert.equal(state.picks.length, 0);
    assert.deepEqual(rosterAndContract(), original);
    assert.equal(state.onTheClock, state.firstTeam);
    assert.equal(await published(), undefined);
    return;
  }
  for (let i = 0; i < 24; i++) {
    const { slug } = state.available[0];
    assert.ok(!protectedPlayers.has(slug));
    state = (await write("/expansion/picks", { playerSlug: slug, team: state.onTheClock }, 201)).data;
    assert.equal(state.picks.at(-1).toTeam, i % 2 === 0 ? state.firstTeam : state.firstTeam === "SEA" ? "LVJ" : "SEA");
  }
  assert.equal(new Set(state.picks.map((pick) => pick.fromTeam)).size, 24);
  assert.equal(state.picks.filter((pick) => pick.toTeam === "SEA").length, 12);
  assert.equal(state.onTheClock, null);
  assert.ok(state.completedAt);
  const audits = () => database((db) => db.prepare("SELECT COUNT(*) AS n FROM LeagueTransaction").get().n);
  const before = audits();
  assert.equal((await advance("DRAFT", 409)).error.code, "INVALID_PHASE");
  await write("/phase/advance", { confirmation: "WRONG", expectedPhase: "EXPANSION_DRAFT" }, 400);
  assert.equal((await get("/status")).phase, "EXPANSION_DRAFT");
  assert.equal(audits(), before);
  assert.equal((await advance("EXPANSION_DRAFT")).data.phase, "DRAFT");
  assert.equal(audits(), before + 1);
}

async function draftAndTrades(context) {
  const { get, admin, write, advance, database } = context;
  const { fixture } = context;
  const order = [ ["SEA", 1, 16], ["LVJ", 1, 24], ["SEA", 2, 48], ["LVJ", 2, 56] ];
  const body = { expansionPicks: order.map(([team, round, pickNumber]) => ({ team, round, pickNumber })) };
  const original = (await admin("/draft")).picks.filter((p) => p.originalPickNumber)
    .sort((a, b) => a.originalPickNumber - b.originalPickNumber).map((p) => p.id);
  const legacy = (draft) => draft.picks.filter((p) => !["SEA", "LVJ"].includes(p.originalTeam)).map((p) => p.id);
  for (const [expansionPicks, field] of [
    [[], "expansionPicks"],
    [body.expansionPicks.with(1, { ...body.expansionPicks[1], team: "SEA" }), "expansionPicks[1].team"],
    [body.expansionPicks.with(1, { ...body.expansionPicks[1], pickNumber: 16 }), "expansionPicks[1].pickNumber"],
  ]) assert.equal((await write("/draft/order", { expansionPicks }, 400, "PUT")).error.details.field, field);
  const ordered = await write("/draft/order", body, 200, "PUT");
  const board = ordered.data;
  assert.deepEqual(legacy(board), original);
  await write("/draft/order", body, 409, "PUT");
  assert.equal((await admin("/audit")).entries[0].id, ordered.auditId);
  assert.equal((await admin("/audit")).entries[0].hasSnapshot, true);
  assert.deepEqual(board.picks.map((pick) => pick.pickNumber), Array.from({ length: 64 }, (_, i) => i + 1));
  const first = board.picks.find((pick) => pick.id === board.onTheClock);
  const firstProspect = board.prospects[0].id;
  assert.equal(first.status, "UNRESOLVED");
  await write(`/draft/picks/${first.id}/select`, { prospectId: firstProspect }, 409);
  await write("/draft/picks/9999999/select", { prospectId: firstProspect }, 404);
  await write(`/draft/picks/${board.picks[1].id}/select`, { prospectId: firstProspect }, 409);
  const adjudicate = (ownerTeam, code = 200) => write(`/draft/picks/${first.id}`, {
    expectedStatus: "UNRESOLVED", ownerTeam, status: "AVAILABLE", reason: "Protection conveyed",
  }, code, "PATCH");
  assert.equal((await adjudicate("XXX", 400)).error.details.field, "ownerTeam");
  const rawPick = () => database((db) => db.prepare(
    "SELECT status,ownerTeamId,resolutionNotes,resolvedAt FROM DraftPick WHERE id=?").get(first.id));
  const originalPick = rawPick();
  const stalePass = { expectedStatus: "AVAILABLE", expectedOwnerTeam: "BOS", status: "FORFEITED", reason: "Pass" };
  const route = `/draft/picks/${first.id}`;
  await write(route, stalePass, 409, "PATCH");
  const award = await adjudicate("BOS");
  const ruling = (await get("/transactions?team=ATL")).transactions[0];
  assert.equal(ruling.id, award.auditId);
  assert.deepEqual(ruling.teams, ["ATL", "BOS"]);
  assert.match(ruling.summary, /2026 ATL round 1 pick #1 awarded to BOS/);
  await write(route, { expectedStatus: "UNRESOLVED", status: "FORFEITED", reason: "Stale ruling" }, 409, "PATCH");
  const traded = await write("/trades/approve", {
    participants: ["BOS", "LVJ"].map((team) => ({ team, signed: true })),
    assets: [{ fromTeam: "BOS", toTeam: "LVJ", pickId: first.id }],
  }, 201);
  await write(route + "/select", { expectedOwnerTeam: "BOS", prospectId: firstProspect }, 409);
  await write(route, stalePass, 409, "PATCH");
  await write(`/audit/${traded.auditId}/undo`);
  await write("/draft/picks/undo");
  assert.deepEqual(rawPick(), originalPick);
  await write(`/draft/picks/${first.id}`, { expectedStatus: "UNRESOLVED", status: "FORFEITED", reason: "Incorrect forfeit" }, 200, "PATCH");
  assert.match((await get("/transactions?team=ATL")).transactions[0].summary, /forfeited/);
  await write("/draft/picks/undo");
  assert.deepEqual(rawPick(), originalPick);
  await write(`/draft/picks/${first.id}`, { expectedStatus: "UNRESOLVED", status: "FORFEITED", reason: "Incorrect forfeit again" }, 200, "PATCH");
  await write("/draft/reset", { confirmation: "RESET" });
  assert.deepEqual(rawPick(), originalPick);
  await adjudicate(first.originalTeam);
  const reordered = { expansionPicks: body.expansionPicks.map((selection) =>
    selection.team === "SEA" && selection.round === 1 ? { ...selection, pickNumber: 1 } : selection) };
  assert.deepEqual(legacy((await write("/draft/order", reordered, 200, "PUT")).data), original);
  await write("/draft/picks/undo");
  assert.deepEqual(rawPick(), originalPick);
  assert.equal((await admin("/draft")).picks.find((p) => p.id === first.id).pickNumber, 2);
  await write("/draft/order", body, 200, "PUT");
  await adjudicate(first.originalTeam);
  const pick = (id, prospectId, moraleBoost, code = 200) =>
    write(`/draft/picks/${id}/select`, { prospectId, moraleBoost, expectedOwnerTeam: board.picks.find((p) => p.id === id).ownerTeam }, code);
  assert.equal((await pick(first.id, 9999999, false, 400)).error.details.field, "prospectId");
  const firstSlug = board.prospects[0].player.slug;
  database((db) => db.prepare("UPDATE Player SET openingSalaryCost=4 WHERE slug=?").run(firstSlug));
  const max = await write("/settings", { expectedSeasonYear: 2026,
    maxIndividualSalary: 3, confirmation: "CAPS", reason: "Lower the rookie limit",
  }, 200, "PATCH");
  await pick(first.id, firstProspect, true, 409);
  await write(`/audit/${max.auditId}/undo`);
  const beforeRookieTrade = await write("/snapshots", { reason: "Before round-trip rookie trade" }, 201);
  await pick(first.id, firstProspect, true);
  const recipient = first.originalTeam === "SEA" ? "LVJ" : "SEA";
  await write(`/players/${firstSlug}/contract`, { fromTeam: first.originalTeam, reason: "Reason alone" }, 400, "PATCH");
  await write(`/players/${firstSlug}/contract`, { fromTeam: first.originalTeam, salaryCost: 4, reason: "No change" }, 409, "PATCH");
  const rookieDeal = {
    participants: [first.originalTeam, recipient].map((team) => ({ team, signed: true })),
    assets: [{ playerSlug: firstSlug, fromTeam: first.originalTeam, toTeam: recipient }],
  };
  const pending = (await write("/trades", rookieDeal, 201)).data;
  for (const [route, body] of [["/draft/picks/undo", {}], ["/draft/reset", { confirmation: "RESET" }]]) {
    assert.equal((await write(route, body, 409)).error.details.tradeId, pending.id);
  }
  await write(`/trades/${pending.id}/reject`, { reason: "Unblock draft" });
  await write("/draft/picks/undo");
  await pick(first.id, firstProspect, true);
  const movedRookie = await write("/trades/approve", rookieDeal, 201);
  await write(`/trades/${movedRookie.data.id}/revert`, { reason: "Restore drafted player" });
  assert.equal((await write("/draft/picks/undo")).data.onTheClock, first.id);
  await write(`/snapshots/${beforeRookieTrade.auditId}/rollback`, {
    revision: (await admin(`/snapshots/${beforeRookieTrade.auditId}`)).revision, confirmation: "ROLLBACK", reason: "Isolate draft and trade regression setup",
  });
  const selected = await pick(first.id, firstProspect, true);
  const beforeAmendment = await write("/snapshots", { reason: "Before rookie extension" }, 201);
  await write(`/players/${firstSlug}/contract`, { fromTeam: first.originalTeam, status: "EXPIRING", endSeasonYear: 2027, reason: "Extend rookie" }, 200, "PATCH");
  await write("/draft/picks/undo", {}, 409);
  await write("/draft/reset", { confirmation: "RESET" }, 409);
  assert.equal((await get(`/players/${firstSlug}`)).contract.endSeasonYear, 2027);
  await write(`/snapshots/${beforeAmendment.auditId}/rollback`, { revision: (await admin(`/snapshots/${beforeAmendment.auditId}`)).revision, confirmation: "ROLLBACK", reason: "Rehearse before amendment" });
  database((db) => db.prepare("UPDATE Player SET openingSalaryCost=1 WHERE slug=?").run(firstSlug));
  assert.equal(selected.data.picks.find((p) => p.id === first.id).moraleBoost, true);
  assert.equal((await get("/draft")).picks.find((p) => p.id === first.id).playerName, board.prospects[0].player.name);
  const announcement = (await get("/transactions?kind=DRAFT_SELECTION")).transactions.find(
    (entry) => entry.id === selected.auditId);
  assert.equal(announcement.summary, `${first.originalTeam} drafted Rehearsal Prospect Jr.`);
  assert.equal((await write("/draft/picks/undo")).data.onTheClock, first.id);
  assert.ok(!(await get("/transactions?kind=DRAFT_SELECTION")).transactions.some(
    (entry) => entry.id === selected.auditId));
  const beforeReset = await pick(first.id, firstProspect, true);
  const second = board.picks[1];
  await write(`/draft/picks/${second.id}`, { status: "FORFEITED", expectedStatus: "AVAILABLE", expectedOwnerTeam: second.ownerTeam, reason: "Pass" }, 200, "PATCH");
  const third = board.picks[2];
  database((db) => db.prepare("UPDATE DraftPick SET status='UNRESOLVED',protectionNotes='Fixture' WHERE id=?").run(third.id));
  await write(`/draft/picks/${third.id}`, { status: "FORFEITED", expectedStatus: "UNRESOLVED", reason: "Forfeit" }, 200, "PATCH");
  const reset = await write("/draft/reset", { confirmation: "RESET" });
  const history = (await admin("/audit?kind=DRAFT_RESET")).entries[0];
  assert.deepEqual(history.before.map((p) => p.status), ["USED", "FORFEITED", "FORFEITED"]);
  assert.deepEqual(history.after.map((p) => p.status), ["AVAILABLE", "AVAILABLE", "UNRESOLVED"]);
  for (const p of [first, second, third]) assert.equal((await get("/transactions?team=" + p.ownerTeam)).transactions[0].id, reset.auditId);
  await write(`/draft/picks/${third.id}`, { status: "AVAILABLE", expectedStatus: "UNRESOLVED", ownerTeam: third.ownerTeam, reason: "Restore" }, 200, "PATCH");
  assert.ok(!(await get("/transactions?kind=DRAFT_SELECTION")).transactions.some(
    (entry) => entry.id === beforeReset.auditId));
  const pass = (id, code = 200) => write(`/draft/picks/${id}`, {
    status: "FORFEITED", expectedStatus: "AVAILABLE", expectedOwnerTeam: board.picks.find((p) => p.id === id).ownerTeam, reason: "The GM passed."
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
      await write(`/players/${player.slug}/release`, { fromTeam: team.abbreviation, reason: "Set the opening roster" });
    }
  }
  const { roster: [bos] } = await get("/teams/BOS");
  const { roster: [lal] } = await get("/teams/LAL");
  const { roster: [nyk] } = await get("/teams/NYK");
  const correction = { playerSlug: lal.slug, fromTeam: "LAL", reason: "Fixture roster correction" };
  assert.equal((await write("/teams/LAL/roster", correction, 400, "PATCH")).error.details.field, "fromTeam");
  await write("/teams/BOS/roster", correction, 200, "PATCH");
  for (const operation of ["release", "contract"]) {
    const stale = await write(`/players/${lal.slug}/${operation}`, {
      fromTeam: "LAL", reason: "Stale roster", ...(operation === "contract" ? { salaryCost: 2 } : {}),
    }, 409, operation === "contract" ? "PATCH" : "POST");
    assert.equal(stale.error.details.field, "fromTeam");
  }
  const edit = (await admin("/audit?kind=ROSTER_EDIT")).entries[0];
  assert.deepEqual(edit.before.rosterSpot, { teamId: (await get("/teams/LAL")).team.id, rotationOrder: 1, isStarter: true, targetMinutes: 30 });
  assert.deepEqual(edit.after.rosterSpot, { teamId: (await get("/teams/BOS")).team.id, rotationOrder: null, isStarter: false, targetMinutes: null });
  await write("/teams/BOS/roster",
    { playerSlug: lal.slug, fromTeam: "LAL", reason: "Stale source roster" }, 409, "PATCH");
  await write("/teams/LAL/roster", {
    playerSlug: lal.slug, fromTeam: "BOS", reason: "Restore the assignment",
  }, 200, "PATCH");
  assert.equal((await get(`/players/${lal.slug}`)).player.team, "LAL");
  const { id, abbreviation, year, round, originalTeam } = fixture.tradablePick;
  const opposite = abbreviation === "LAL" ? "BOS" : "LAL";
  const tradePick = (await get("/teams/" + abbreviation)).picks.find((item) => item.id === id);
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
  const invalidAsset = await write("/trades/validate", {
    ...proposal, assets: [{ ...proposal.assets[0], playerSlug: true }, ...proposal.assets.slice(1)],
  }, 400);
  assert.equal(invalidAsset.error.details.field, "assets[0].playerSlug");
  const stale = await write("/trades/validate", {
    ...proposal, assets: [{ ...proposal.assets[0], playerSlug: lal.slug }, ...proposal.assets.slice(2)],
  });
  assert.ok(stale.issues.find((issue) => issue.code === "ASSET_UNAVAILABLE").message.startsWith(lal.name));
  const unknown = await write("/trades/validate", {
    ...proposal, assets: [{ ...proposal.assets[0], playerSlug: "unknown-player" }, ...proposal.assets.slice(1)],
  }, 400);
  assert.equal(unknown.error.details.field, "assets[0].playerSlug");
  await write("/trades/approve", { ...proposal, overrideReason: "A signature is still required." }, 409);
  assert.deepEqual((await admin("/trades")).trades, []);
  const signed = { ...proposal, participants: proposal.participants.map((item) => ({ ...item, signed: true })) };
  const fourth = (await get("/teams/CHI")).roster[0];
  const four = {
    participants: [...signed.participants, { team: "CHI", signed: true }],
    assets: [...signed.assets.slice(0, 2), { ...signed.assets[2], toTeam: "CHI" },
      { fromTeam: "CHI", toTeam: "BOS", playerSlug: fourth.slug }],
  };
  const snapshot = () => database((db) => ["Trade", "RosterSpot", "DraftPick", "LeagueTransaction"].map((table) =>
    db.prepare(`SELECT * FROM ${table} ORDER BY 1`).all()));
  const baseline = snapshot();
  for (const bad of [four, { ...signed, participants: signed.participants.with(2, signed.participants[0]) },
    { ...signed, assets: [...signed.assets, signed.assets[0]] }]) {
    for (const route of ["/trades/validate", "/trades/approve"]) {
      const invalid = await write(route, bad, 400);
      assert.equal(invalid.error.code, "INVALID_REQUEST");
      if (bad === four) assert.equal(invalid.error.details.field, "participants");
    }
  }
  assert.deepEqual(snapshot(), baseline);
  const pendingBefore = (await admin("/audit?kind=TRADE_PENDING")).entries;
  const direct = await write("/trades/approve", signed, 201);
  assert.equal(direct.undoable, true);
  assert.equal(direct.data.checklist[0].playerName, bos.name);
  assert.deepEqual((await admin("/audit?kind=TRADE_PENDING")).entries, pendingBefore);
  assert.equal((await get(`/players/${bos.slug}`)).player.team, "LAL");
  await write(`/audit/${direct.auditId}/undo`);
  assert.equal((await get(`/players/${bos.slug}`)).player.team, "BOS");
  assert.deepEqual((await admin("/trades")).trades, []);
  const trade = (await write("/trades", proposal, 201)).data;
  assert.equal((await admin(`/trades/${trade.id}`)).status, "PENDING");
  assert.ok((await admin("/audit?kind=TRADE_PENDING")).entries.length > pendingBefore.length);
  await write(`/trades/${trade.id}/approve`, { overrideReason: "The signature is still required." }, 409);
  const assetState = () => database((db) => ({
    players: [bos.slug, lal.slug, nyk.slug].map((slug) => db.prepare(`
      SELECT r.* FROM RosterSpot r JOIN Player p ON p.id=r.playerId WHERE p.slug=?
    `).get(slug)),
    pick: db.prepare("SELECT ownerTeamId FROM DraftPick WHERE id=?").get(id).ownerTeamId,
  }));
  const originalAssets = assetState();
  const signatures = { signatures: ["BOS", "LAL", "NYK"] };
  const transfer = await write("/trades/approve", {
    participants: signed.participants.slice(0, 2), assets: [signed.assets.at(-1)],
  }, 201);
  const interim = assetState();
  const blockedDeal = await write(`/trades/${trade.id}/approve`, signatures, 409);
  assert.equal(blockedDeal.error.code, "TRADE_INVALID");
  assert.ok(blockedDeal.error.details.issues.some((i) => i.code === "ASSET_UNAVAILABLE"));
  assert.deepEqual(assetState(), interim);
  assert.equal((await admin(`/trades/${trade.id}`)).status, "PENDING");
  await write(`/audit/${transfer.auditId}/undo`);
  const firstApproval = await write(`/trades/${trade.id}/approve`, signatures);
  assert.equal(firstApproval.undoable, true);
  await write(`/audit/${firstApproval.auditId}/undo`);
  assert.equal((await admin(`/trades/${trade.id}`)).status, "PENDING");
  const approval = await write(`/trades/${trade.id}/approve`, signatures);
  const expected = proposal.assets.map((asset, i) => asset.playerSlug
    ? { ...asset, playerName: [bos, lal, nyk][i].name }
    : { ...asset, year, round, originalTeam,
      pickNumber: tradePick.pickNumber, protectionNotes: tradePick.protectionNotes, resolutionNotes: tradePick.resolutionNotes });
  assert.deepEqual(approval.data.checklist, expected);
  assert.deepEqual(approval.data.assets, expected);
  const moved = assetState();
  assert.deepEqual(moved.players.map((row) => row.teamId), [originalAssets.players[1].teamId, originalAssets.players[2].teamId, originalAssets.players[0].teamId]);
  assert.equal(moved.pick, (await get("/teams/" + opposite)).team.id);
  assert.ok(moved.players.every((row) => row.rotationOrder === null && row.targetMinutes === null && row.isStarter === 0));
  const bosSpot = originalAssets.players[0];
  const blocker = database((db) => db.prepare(`
    SELECT playerId,rotationOrder FROM RosterSpot WHERE teamId=? AND rotationOrder IS NOT NULL
    ORDER BY rotationOrder DESC LIMIT 1
  `).get(bosSpot.teamId));
  database((db) => db.prepare("UPDATE RosterSpot SET rotationOrder=? WHERE playerId=?")
    .run(bosSpot.rotationOrder, blocker.playerId));
  assert.equal((await write(`/trades/${trade.id}/revert`, { reason: "Occupied original slot" }, 409)).error.code, "ROTATION_SLOT_OCCUPIED");
  assert.deepEqual(assetState(), moved);
  database((db) => db.prepare("UPDATE RosterSpot SET rotationOrder=? WHERE playerId=?")
    .run(blocker.rotationOrder, blocker.playerId));
  const { roster: afterTrade } = await get("/teams/BOS");
  const rotation = afterTrade.map((player) => ({
    playerSlug: player.slug, rotationOrder: player.rotationOrder, isStarter: player.isStarter,
    targetMinutes: player.targetMinutes,
  }));
  const bench = rotation.findIndex((spot) => !spot.isStarter && spot.playerSlug !== nyk.slug);
  const extraStarter = rotation.map((spot, index) => index === bench ? { ...spot, isStarter: true } : spot);
  assert.equal(extraStarter.filter((spot) => spot.isStarter).length, 5);
  await write("/teams/BOS/rotation", { players: extraStarter }, 200, "PUT");
  assert.equal((await write(`/trades/${trade.id}/revert`, { reason: "Sixth starter" }, 409)).error.code, "ROTATION_LIMIT");
  assert.deepEqual(assetState(), moved);
  const allMinutes = rotation.map((spot, index) => ({ ...spot, targetMinutes: index < 5 ? 48 : null }));
  const hasRestoredMinutes = bosSpot.targetMinutes > 0;
  assert.equal(hasRestoredMinutes, true);
  await write("/teams/BOS/rotation", { players: allMinutes }, 200, "PUT");
  assert.equal((await write(`/trades/${trade.id}/revert`, { reason: "Too many minutes" }, 409)).error.code, "ROTATION_LIMIT");
  await write("/teams/BOS/rotation", { players: rotation }, 200, "PUT");
  assert.equal((await get(`/players/${bos.slug}`)).player.team, "LAL");
  assert.equal((await get(`/players/${lal.slug}`)).player.team, "NYK");
  assert.equal((await get(`/players/${nyk.slug}`)).player.team, "BOS");
  assert.ok((await get("/transactions?team=LAL&kind=TRADE_APPROVED")).transactions.some(
    (entry) => entry.id === approval.auditId));
  await write(`/trades/${trade.id}/revert`, { reason: "Fixture revert" });
  assert.equal((await get(`/players/${bos.slug}`)).player.team, "BOS");
  assert.deepEqual(assetState(), originalAssets);
  assert.deepEqual((await get("/transactions?kind=TRADE_APPROVED")).transactions, []);
  const rejected = (await write("/trades", proposal, 201)).data;
  assert.equal((await write(`/trades/${rejected.id}/reject`, { reason: "Fixture rejection" })).data.status, "REJECTED");
  assert.ok((await admin("/audit?kind=TRADE_REJECTED")).entries.length > 0);
  return proposal;
}

async function realLimits(context) {
  const { get, admin, write } = context;
  const full = await get("/teams/BOS");
  let payroll = full.cap.used;
  for (const player of full.roster) {
    if (payroll === 45) break;
    const newCost = Math.min(4, player.salaryCost + 45 - payroll);
    if (newCost === player.salaryCost) continue;
    await write(`/players/${player.slug}/contract`, { fromTeam: "BOS",
      salaryCost: newCost, reason: "Set a payroll at the seeded cap",
    }, 200, "PATCH");
    payroll += newCost - player.salaryCost;
  }
  assert.equal((await get("/teams/BOS")).cap.used, 45);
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
  const rosterTrade = await write("/trades/validate", {
    ...incoming, assets: [{ ...incoming.assets[0], playerSlug: lal[0].slug }],
  });
  assert.equal(rosterTrade.issues.find((issue) => issue.code === "ROSTER_LIMIT").overridable, true);
  await write(`/trades/${pending.id}/revert`, { reason: "Restore the test rosters" });

  const outgoing = bos.reduce((a, b) => a.salaryCost <= b.salaryCost ? a : b);
  const overCap = await write("/settings", { expectedSeasonYear: 2026,
    salaryCap: 44 - outgoing.salaryCost, confirmation: "CAPS", reason: "Exercise a cap reduction",
  }, 200, "PATCH");
  const shedding = await write("/trades/validate", {
    participants, assets: [{ fromTeam: "BOS", toTeam: "LAL", playerSlug: outgoing.slug }],
  });
  assert.ok(shedding.teams.find((team) => team.team === "BOS").capAfter > overCap.data.salaryCap);
  assert.ok(!shedding.issues.some((issue) => issue.team === "BOS" && issue.code === "CAP_EXCEEDED"));
  await write(`/audit/${overCap.auditId}/undo`);

  const max = await write("/settings", { expectedSeasonYear: 2026,
    maxIndividualSalary: 3, confirmation: "CAPS", reason: "Exercise the individual limit",
  }, 200, "PATCH");
  const tooExpensive = {
    participants, assets: [{ fromTeam: "BOS", toTeam: "LAL", playerSlug: bos.find((p) => p.salaryCost === 4).slug }],
  };
  const maxSalary = await write("/trades/validate", tooExpensive);
  const denied = await write("/trades/approve", { ...tooExpensive, overrideReason: "Cap override" }, 409);
  assert.ok(denied.error.details.issues.some((i) => i.code === "MAX_SALARY"));
  assert.equal((await get("/players/" + tooExpensive.assets[0].playerSlug)).player.team, "BOS");
  assert.equal(maxSalary.issues.find((issue) => issue.code === "MAX_SALARY").overridable, false);
  await write(`/audit/${max.auditId}/undo`);
}

async function editTeams(context) {
  const { get, write, database } = context;
  const roster = (await get("/teams/LAL")).roster;
  const rotation = roster.map((p, i) => ({
    playerSlug: p.slug, rotationOrder: i + 1, isStarter: i < 5, targetMinutes: i < 5 ? 30 : null,
  }));
  rotation[0].rotationOrder = 2;
  rotation[1].rotationOrder = 1;
  rotation[1].targetMinutes = 37;
  const updated = await write("/teams/LAL/rotation", { players: rotation }, 200, "PUT");
  assert.equal(updated.data[0].targetMinutes, 37);
  assert.equal(updated.data[0].slug, roster[1].slug);
  assert.deepEqual((await get("/teams/LAL")).roster, updated.data);
  database((db) => db.prepare(`
    UPDATE PlayerContract SET startSeasonYear=2028 WHERE playerId=(SELECT id FROM Player WHERE slug=?)
  `).run(roster[0].slug));
  const beforeStart = await write(`/players/${roster[0].slug}/contract`,
    { fromTeam: "LAL", endSeasonYear: 2027, reason: "Before contract starts" }, 400, "PATCH");
  assert.equal(beforeStart.error.details.field, "endSeasonYear");
  database((db) => db.prepare(`
    UPDATE PlayerContract SET startSeasonYear=2026 WHERE playerId=(SELECT id FROM Player WHERE slug=?)
  `).run(roster[0].slug));
  const amended = await write(`/players/${roster[0].slug}/contract`,
    { fromTeam: "LAL", status: "EXPIRING", endSeasonYear: 2026, reason: "Fixture contract renewal" }, 200, "PATCH");
  assert.equal(amended.data.endSeasonYear, 2026);
  const tactics = { pace: 1, threePointEmphasis: 2, defensiveFocus: "PERIMETER",
    loadManagement: 1, developmentPlan: "SHOOTING", notes: "Shoot more" };
  assert.deepEqual((await write("/teams/LAL/tactics", tactics, 200, "PUT")).data, tactics);
  const staff = await write("/teams/LAL/staff/HEAD_COACH", { name: "Fixture Coach", quality: 7, plan: "Bench minutes" }, 200, "PUT");
  assert.equal(staff.data.quality, 7);
  database((db) => db.prepare(`
    INSERT INTO FreeAgent(seasonId,playerId,status)
      SELECT currentSeasonId,?,'SIGNED' FROM LeagueSettings WHERE id=1
  `).run(roster[0].id));
  database((db) => db.prepare(`
    INSERT INTO FreeAgentBid(freeAgentId,teamId,attempt,salaryCost,status)
      SELECT f.id,r.teamId,1,c.salaryCost,'APPROVED' FROM FreeAgent f
      JOIN RosterSpot r ON r.playerId=f.playerId JOIN PlayerContract c ON c.playerId=f.playerId
      WHERE f.playerId=?
  `).run(roster[0].id));
  return roster[0].slug;
}

async function freeAgency({ get, admin, write, database }) {
  const slug = fixturePlayers[2];
  const listed = (await write("/free-agents", { playerSlug: slug, allowedTeams: ["SEA", "LVJ"] }, 201)).data;
  const route = "/free-agents/" + listed.id;
  const listing = async () => (await admin("/free-agents")).freeAgents.find((a) => a.id === listed.id);
  const note = "Private negotiation";
  const offer = (team, salaryCost, code, expectedBidRound = 1) =>
    write(route + "/bids", { team, salaryCost, notes: note, expectedBidRound }, code);
  await offer("BOS", 2, 409);
  await offer("SEA", 9, 400);
  const first = await offer("SEA", 1, 201);
  assert.equal(first.data.capRoomAfter, 44);
  assert.equal((await offer("SEA", 3, 409)).error.code, "BID_UNAVAILABLE");
  const tie = await offer("LVJ", 1, 201);
  await offer("SEA", 3, 409);
  await write(`/audit/${tie.auditId}/undo`);
  const competing = await offer("LVJ", 2, 201);
  const rebid = await offer("SEA", 3, 201);
  assert.equal(rebid.data.attempt, 2);
  assert.equal((await offer("SEA", 4, 409)).error.code, "BID_LIMIT");
  const adminListing = await listing();
  assert.deepEqual(adminListing.bids.map((b) => b.valid), [false, true, true]);
  assert.equal(adminListing.bids[0].status, "WITHDRAWN");
  const privateIds = [first, competing, rebid].map((item) => item.auditId);
  const audit = (await admin("/audit?kind=FREE_AGENT_BID")).entries;
  for (const id of privateIds) assert.equal(audit.find((item) => item.id === id).after.notes, note);
  for (const endpoint of ["/transactions", "/transactions?kind=FREE_AGENT_BID", "/teams/SEA", "/teams/LVJ", "/players/" + slug, "/free-agents"]) {
    const view = await get(endpoint);
    assert.ok(!JSON.stringify(view).includes(note));
    assert.ok(!(view.transactions ?? []).some((e) => privateIds.includes(e.id)));
  }
  const publicListing = (await get("/free-agents")).freeAgents.find((a) => a.id === listed.id);
  assert.equal(publicListing.salaryCost, null);
  assert.equal(publicListing.bids, undefined);
  assert.equal(publicListing.attemptsUsed, undefined);
  assert.equal((await write(route + "/award", { bidId: first.data.id }, 409)).error.code, "BID_UNAVAILABLE");
  database((db) => db.prepare("UPDATE FreeAgentBid SET status='PENDING',decidedAt=NULL WHERE id=?").run(first.data.id));
  assert.equal((await listing()).bids[0].valid, false);
  assert.equal((await admin("/overview")).pendingBids, 2);
  assert.equal((await write(route + "/award", { bidId: first.data.id }, 409)).error.code, "BID_UNAVAILABLE");
  database((db) => db.prepare("UPDATE FreeAgentBid SET status='WITHDRAWN',decidedAt=createdAt WHERE id=?").run(first.data.id));
  const signing = await write(route + "/award", { bidId: rebid.data.id });
  assert.equal(signing.data.salaryCost, 3);
  assert.equal((await get("/transactions")).transactions[0].id, signing.auditId);
  assert.equal((await get("/players/" + slug)).player.team, "SEA");
  const settled = await listing();
  assert.deepEqual(settled.bids.map((b) => b.status), ["WITHDRAWN", "REJECTED", "APPROVED"]);
  assert.ok(settled.bids.every((b) => b.decidedAt && b.capRoomAfter === null));
  const released = await write(`/players/${slug}/release`, { fromTeam: "SEA", reason: "Fixture release" });
  assert.equal(released.data.status, "AVAILABLE");
  assert.equal(released.data.id, listed.id);
  const reopened = await listing();
  assert.equal(reopened.bidRound, 2);
  assert.deepEqual(reopened.attemptsUsed, { SEA: 2, LVJ: 1 });
  assert.deepEqual(reopened.bids, []);
  await write(route + "/award", { bidId: rebid.data.id }, 400);
  assert.equal((await offer("SEA", 2, 409, 2)).error.code, "BID_LIMIT");
  await offer("LVJ", 2, 409);
  const other = await offer("LVJ", 2, 201, 2);
  assert.equal(other.data.attempt, 2);
  await write(route + "/close", { expectedBidRound: 1 }, 409);
  assert.equal((await listing()).bids[0].status, "PENDING");
  await write(route + "/close", { expectedBidRound: 2, reason: "Fixture closure" });
  const closed = await listing();
  assert.equal(closed.status, "WITHDRAWN");
  assert.equal(closed.bids[0].status, "WITHDRAWN");
  assert.ok(closed.bids[0].decidedAt);
  database((db) => db.prepare("UPDATE FreeAgentBid SET status='PENDING', decidedAt=NULL WHERE id=?").run(first.data.id));
  assert.equal((await admin("/overview")).pendingBids, 0);
  await write("/free-agents", { playerSlug: slug }, 201);
  assert.equal(database((db) => db.prepare("SELECT status FROM FreeAgentBid WHERE id=?").get(first.data.id).status), "WITHDRAWN");
}

async function job(context, mode, confirmation = {}, { cancel = false, atStart, whileRunning, expectedPreview } = {}) {
  const { admin, write } = context;
  const { planVersion, ...preview } = await write("/simulate/preview", { mode, seriesId: confirmation.seriesId });
  const phase = (await context.get("/status")).phase;
  const scheduled = phase === "REGULAR_SEASON" ? context.database((db) => db.prepare(`
    SELECT id FROM Game WHERE seasonId=(SELECT currentSeasonId FROM LeagueSettings)
      AND status='SCHEDULED' AND stage='REGULAR_SEASON' AND day BETWEEN ? AND ? ORDER BY id
  `).all(preview.fromDay, preview.toDay).map((g) => g.id)) : null;
  if (scheduled) assert.equal(scheduled.length, preview.gameCount);
  assert.match(planVersion, /^[0-9a-f]{64}$/);
  if (expectedPreview) assert.deepEqual(preview, expectedPreview);
  else assert.ok(preview.gameCount > 0);
  const release = atStart?.();
  let result;
  try {
    result = await write("/simulate", { mode, ...confirmation, planVersion }, 202);
    if (cancel) await write(`/simulate/${result.id}/cancel`);
    if (whileRunning) await whileRunning(result);
  } finally {
    release?.();
  }
  const until = Date.now() + 120_000;
  while (result.status === "RUNNING" && Date.now() < until) {
    await sleep(50);
    result = await admin(`/simulate/${result.id}`);
  }
  assert.equal(result.status, cancel ? "CANCELLED" : "COMPLETED", JSON.stringify(result));
  assert.equal(result.completedGames, result.gameIds.length);
  if (!cancel) {
    assert.equal(new Set(result.gameIds).size, result.completedGames);
    if (preview.upperBound) assert.ok(result.completedGames > 0 && result.completedGames <= preview.gameCount);
    else assert.equal(result.completedGames, preview.gameCount);
    if (scheduled) assert.deepEqual(result.gameIds.toSorted((a, b) => a - b), scheduled);
    const committed = context.database((db) => db.prepare(`
      SELECT COUNT(*) AS n FROM Game WHERE id IN (SELECT value FROM json_each(?))
        AND seasonId=(SELECT currentSeasonId FROM LeagueSettings) AND stage=? AND status='FINAL'
        AND (? IS NULL OR seriesId=?)
    `).get(JSON.stringify(result.gameIds), phase, confirmation.seriesId ?? null, confirmation.seriesId ?? null));
    assert.equal(committed.n, result.completedGames);
  }
  assert.ok(result.auditId);
  return result;
}

async function engineFlow(context, proposal, expiredSlug) {
  const { call, get, admin, write, advance, database, dbPath } = context;
  const opening = await get("/schedule");
  assert.equal(opening.day, 1);
  assert.ok(opening.games.length && opening.games.every((g) => g.day === 1 && g.status === "SCHEDULED"));
  database((db) => db.exec(`
    UPDATE Game SET day = (SELECT MAX(day) + 1 FROM Game WHERE stage='REGULAR_SEASON')
    WHERE stage='REGULAR_SEASON' AND day=1
  `));
  const idle = await job(context, "DAY", {}, {
    expectedPreview: { mode: "DAY", fromDay: 1, toDay: 1, gameCount: 0, upperBound: false },
  });
  assert.deepEqual(idle.gameIds, []);
  assert.equal(idle.fromDay, 1);
  assert.equal(idle.toDay, 1);
  const beforeDay = await call("/status");
  const stalePlan = await write("/simulate/preview", { mode: "WEEK" });
  assert.equal(beforeDay.value.simDay, 1);
  const day = await job(context, "DAY");
  const staleConfirmation = await write("/simulate", { mode: "WEEK", confirmed: true, planVersion: stalePlan.planVersion }, 409);
  assert.equal(staleConfirmation.error.code, "SIMULATION_PLAN_STALE");
  const afterDay = await call("/status", { headers: { "If-None-Match": beforeDay.headers.get("etag") } });
  assert.equal(afterDay.value.simDay, beforeDay.value.simDay + 1);
  assert.equal((await get("/schedule")).day, 2);
  const schedule = "/schedule?team=LAL&stage=REGULAR_SEASON&limit=2";
  const first = await get(schedule);
  assert.equal(first.nextOffset, 2);
  const second = await get(schedule + "&offset=" + first.nextOffset);
  const expected = database((db) => db.prepare(`
    SELECT g.id FROM Game g JOIN Team t ON t.id IN (g.homeTeamId,g.awayTeamId)
    WHERE t.abbreviation='LAL' ORDER BY g.day,g.id LIMIT 4
  `).all().map((game) => game.id));
  assert.equal(expected.length, 4);
  assert.deepEqual([...first.games, ...second.games].map((g) => g.id), expected);
  const game = await get(`/games/${day.gameIds[0]}`);
  assert.equal(game.game.status, "FINAL");
  assert.equal(game.home.totals.points, game.game.homeScore);
  assert.ok(game.away.lines.length >= 5);
  const margin = game.game.homeScore - game.game.awayScore;
  assert.equal(game.home.totals.plusMinus, margin);
  assert.equal(game.away.totals.plusMinus, -margin);
  assert.equal(game.home.lines.reduce((sum, line) => sum + line.plusMinus, 0), margin * 5);
  const stats = await get("/leaders?stat=PTS");
  assert.ok(stats.leaders.length > 0);
  const playerStats = await get(`/players/${stats.leaders[0].player.slug}`);
  assert.ok(playerStats.currentSeasonStats.games > 0);
  assert.ok(playerStats.gameLog[0].line.points > 0);
  await write("/simulate", { mode: "WEEK" }, 400);
  const cancel = await job(context, "WEEK", { confirmed: true }, {
    cancel: true,
    atStart: () => {
      const lock = new DatabaseSync(dbPath);
      lock.exec("BEGIN IMMEDIATE");
      return () => { lock.exec("ROLLBACK"); lock.close(); };
    },
    whileRunning: async (job) => {
      assert.equal((await admin(`/simulate/${job.id}`)).status, "RUNNING");
      const schedule = await get(`/schedule?stage=REGULAR_SEASON&day=${afterDay.value.simDay + 1}&limit=1`);
      assert.equal(schedule.games.length, 1);
      assert.equal(schedule.games[0].status, "SCHEDULED");
      const busy = await write("/popularity", { value: 71, reason: "A write during simulation" }, 409);
      assert.equal(busy.error.code, "SIMULATION_BUSY");
    },
  });
  assert.deepEqual(cancel.gameIds, []);
  assert.equal(cancel.fromDay, afterDay.value.simDay);
  assert.equal(cancel.toDay, afterDay.value.simDay);
  assert.equal((await get("/status")).simDay, afterDay.value.simDay);
  assert.ok((await get(`/schedule?stage=REGULAR_SEASON&day=${afterDay.value.simDay + 1}`)).games.every((game) => game.status === "SCHEDULED"));
  for (const mode of ["TO_DEADLINE", "TO_END_OF_SEASON"]) {
    const { planVersion } = await write("/simulate/preview", { mode });
    await write("/simulate", { mode, confirmed: true, planVersion }, 400);
    await write("/simulate", { mode, confirmation: "FINISH" }, 400);
  }
  const signatures = proposal.participants.map((participant) => participant.team);
  const late = (await write("/trades", proposal, 201)).data;
  const listing = (await admin("/free-agents")).freeAgents.find((row) => row.player.slug === fixturePlayers[1]);
  const stale = database((db) => db.prepare(`
    INSERT INTO FreeAgentBid(freeAgentId,teamId,attempt,salaryCost)
      SELECT ?,id,1,1 FROM Team WHERE abbreviation='SEA' RETURNING id
  `).get(listing.id));
  let bid = (await admin("/free-agents")).freeAgents.find((row) => row.id === listing.id).bids[0];
  assert.equal(bid.valid, false);
  await write(`/free-agents/${listing.id}/award`, { bidId: stale.id }, 409);
  await job(context, "TO_END_OF_SEASON", { confirmation: "FINISH" });
  assert.equal((await get("/status")).tradeDeadlinePassed, true);
  bid = (await admin("/free-agents")).freeAgents.find((row) => row.id === listing.id).bids[0];
  assert.equal(bid.status, "WITHDRAWN");
  const deadline = await write("/trades/validate", proposal);
  assert.equal(deadline.issues.find((issue) => issue.code === "TRADE_DEADLINE").overridable, false);
  await write("/trades", proposal, 409);
  await write(`/trades/${late.id}/approve`, { signatures, overrideReason: "Deadline exception" }, 409);

  const toPlayIn = await advance("REGULAR_SEASON");
  assert.equal(toPlayIn.data.phase, "PLAY_IN");
  const phaseTag = (await call("/status")).headers.get("etag");
  const rolledBackRun = await job(context, "NEXT_GAME");
  const rollback = await write(`/snapshots/${toPlayIn.auditId}/rollback`, {
    revision: (await admin(`/snapshots/${toPlayIn.auditId}`)).revision, confirmation: "ROLLBACK", reason: "Replay the phase transition",
  });
  assert.equal(rollback.data.phase, "REGULAR_SEASON");
  const restored = await call("/status", { headers: { "If-None-Match": phaseTag } });
  assert.equal(restored.value.phase, "REGULAR_SEASON");
  assert.equal(restored.value.simDay, toPlayIn.data.simDay);
  assert.deepEqual((await get("/schedule?stage=PLAY_IN")).games, []);
  await call(`/games/${rolledBackRun.gameIds[0]}`, { code: 404 });
  const discardedJob = await admin(`/simulate/${rolledBackRun.id}`);
  assert.equal(discardedJob.status, "FAILED");
  assert.equal(discardedJob.error.code, "SIMULATION_ROLLED_BACK");
  assert.deepEqual(discardedJob.gameIds, []);
  assert.equal((await admin("/audit?kind=SIM_RUN")).entries.find(
    (entry) => entry.id === rolledBackRun.auditId).rolledBackById, rollback.auditId);
  assert.equal((await advance("REGULAR_SEASON")).data.phase, "PLAY_IN");
  const postseasonAsset = proposal.assets.at(-1);
  const postseasonTrade = {
    participants: [postseasonAsset.fromTeam, postseasonAsset.toTeam].map((team) => ({ team, signed: true })),
    assets: [postseasonAsset],
  };
  await write("/trades", postseasonTrade, 409);
  const playIn = await write(`/trades/${late.id}/approve`, { signatures, overrideReason: "Play-in deadline exception" }, 409);
  assert.ok(playIn.error.details.issues.some((i) => i.code === "TRADE_DEADLINE"));
  assert.ok(!playIn.error.details.issues.some((i) => i.code === "MISSING_SIGNATURE"));
  assert.equal((await admin(`/trades/${late.id}`)).status, "PENDING");
  const team = await get("/teams/LAL");
  await write("/teams/LAL/rotation", { players: team.roster.map((p,i) => ({
    playerSlug: p.slug, rotationOrder: p.rotationOrder, isStarter: p.isStarter, targetMinutes: i === 0 ? 31 : p.targetMinutes,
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
    const manual = db.prepare(`
      SELECT p.id,p.slug FROM RosterSpot r JOIN Player p ON p.id=r.playerId
      WHERE r.teamId=(SELECT homeTeamId FROM Game WHERE stage='PLAY_IN' ORDER BY day,id LIMIT 1)
        AND NOT EXISTS (SELECT 1 FROM Injury i WHERE i.playerId=p.id AND i.gamesRemaining>0)
      LIMIT 1`).get();
    db.prepare("INSERT INTO Injury(playerId,seasonId,description,gamesOut,gamesRemaining) VALUES (?,?,'Manual injury',1,1)")
      .run(manual.id, row.seasonId);
    return { ...row, manual };
  });
  const injuredPlayer = (await get(`/players/${injured.slug}`)).player;
  assert.equal(injuredPlayer.injured, true);
  assert.equal((await get(`/games/${injured.gameId}`)).injuries.find((entry) => entry.playerSlug === injured.slug).playerName, injuredPlayer.name);
  assert.equal((await write("/playoffs/reveal", { gameIds: [] }, 400)).error.details.field, "gameIds");
  const beforeHidden = await call("/status");
  const next = await job(context, "NEXT_GAME");
  await call("/status", { headers: { "If-None-Match": beforeHidden.headers.get("etag") }, code: 304 });
  assert.equal((await get(`/players/${injured.slug}`)).player.injured, true);
  assert.equal((await get(`/players/${injured.manual.slug}`)).player.injured, true);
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
  assert.equal((await admin("/audit?kind=POSTSEASON_REVEAL")).entries[0].simDay, (await get("/status")).simDay);
  assert.equal((await get(`/players/${injured.slug}`)).player.injured, false);
  assert.equal((await get(`/players/${injured.manual.slug}`)).player.injured, false);
  const rest = await job(context, "FINISH_ROUND", { confirmed: true });
  await advance("PLAY_IN", 409);
  assert.equal((await get("/status")).phase, "PLAY_IN");
  assert.equal((await get("/schedule")).day, held.game.day);
  await write("/playoffs/reveal", { gameIds: rest.gameIds });
  assert.equal((await get("/playoffs")).playIn.length, 6);
  assert.equal((await advance("PLAY_IN")).data.phase, "PLAYOFFS");
  const beforeSeries = await call("/status");
  const bracket = await call("/playoffs");
  const finalScope = await write("/simulate/preview", { mode: "FINISH_PLAYOFFS" });
  assert.equal(finalScope.upperBound, true);
  assert.equal(finalScope.gameCount, 105);
  assert.equal(finalScope.toDay - finalScope.fromDay, 54);
  const seriesId = bracket.value.series.at(-1).id;
  const other = await write("/simulate/preview", { mode: "FINISH_SERIES", seriesId: bracket.value.series[0].id });
  const selectedScope = await write("/simulate/preview", { mode: "FINISH_SERIES", seriesId });
  assert.equal(other.fromDay, selectedScope.fromDay);
  assert.equal(other.gameCount, selectedScope.gameCount);
  assert.notEqual(other.planVersion, selectedScope.planVersion);
  const staleSeries = await write("/simulate", { mode: "FINISH_SERIES", seriesId, confirmed: true, planVersion: other.planVersion }, 409);
  assert.equal(staleSeries.error.code, "SIMULATION_PLAN_STALE");
  const series = await job(context, "FINISH_SERIES", { confirmed: true, seriesId });
  const afterSeries = (await admin("/playoffs")).games;
  assert.ok(series.gameIds.every((id) => afterSeries.find((g) => g.id === id)?.seriesId === seriesId));
  const others = afterSeries.filter((g) => g.seriesId && g.seriesId !== seriesId);
  assert.equal(others.length, 7);
  assert.ok(others.every((g) => g.status === "SCHEDULED"));
  assert.ok(series.completedGames >= 4);
  const nextHidden = (await admin("/playoffs")).games.find((game) => game.id === series.gameIds[1]);
  await call(`/games/${nextHidden.id}`, { code: 404 });
  await write("/playoffs/reveal", { gameIds: [nextHidden.id] }, 409);
  assert.ok((await admin("/playoffs")).games.filter((game) => series.gameIds.includes(game.id)).every((game) => !game.revealed));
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
  const injuryFeedCount = async () => (
    await get("/transactions?kind=INJURY_EDIT&limit=100")
  ).transactions.filter((entry) => entry.playerSlug === injuredPlayoffSlug
    && entry.summary.includes("Rehearsal playoff injury")).length;
  assert.equal(await injuryFeedCount(), 0);
  const reveal = await write("/playoffs/reveal", { gameIds: series.gameIds });
  assert.equal(await injuryFeedCount(), 1);
  assert.ok((await admin("/audit?kind=INJURY_EDIT")).entries.some(entry => entry.after.sourceAuditId === reveal.auditId));
  const overview = await admin("/overview");
  assert.deepEqual(overview.audit, (await admin("/audit?limit=10")).entries);
  assert.equal(overview.audit[0].id, reveal.auditId);
  await write("/playoffs/reveal", { gameIds: series.gameIds }, 409);
  assert.equal(await injuryFeedCount(), 1);
  await write(`/audit/${reveal.auditId}/undo`);
  assert.equal(await injuryFeedCount(), 0);
  await write("/playoffs/reveal", { gameIds: series.gameIds });
  assert.equal(await injuryFeedCount(), 1);
  const publicBracket = await call("/playoffs", { headers: { "If-None-Match": bracket.headers.get("etag") } });
  assert.ok(publicBracket.value.series.some((s) => s.winnerTeam));
  assert.ok((await get("/status")).simDay > beforeSeries.value.simDay);
  assert.equal((await get(`/players/${injuredPlayoffSlug}`)).player.injured, true);
  const finish = await job(context, "FINISH_PLAYOFFS", { confirmation: "FINISH" });
  assert.equal(finish.completion.seasonCompleted, true);
  assert.equal(finish.completion.stageCompleted, true);
  assert.ok(finish.completion.completedRounds.includes("FINALS"));
  assert.ok(finish.completion.championTeamId > 0);
  assert.ok((await get("/playoffs")).series.every((s) => s.round !== "FINALS" || s.winnerTeam === null));
  await advance("PLAYOFFS", 409);
  assert.equal((await get("/status")).phase, "PLAYOFFS");
  const games = (await admin("/playoffs")).games.filter((g) => g.seriesId);
  assert.equal(new Set(games.map((g) => g.id - g.seriesGameNumber - 7 * g.seriesId)).size, 1);
  const openingIds = new Set(bracket.value.series.map((s) => s.id));
  const round = games.filter((g) => openingIds.has(g.seriesId) && !g.revealed);
  const hidden = round.pop();
  const later = games.find((g) => !openingIds.has(g.seriesId));
  const published = new Set(round.map((g) => g.id));
  await write("/playoffs/reveal", { gameIds: [...published] });
  const partialRound = (await get("/playoffs")).series;
  assert.equal(partialRound.length, 8);
  assert.equal(partialRound.filter((s) => !s.winnerTeam).length, 1);
  assert.equal(partialRound.find((s) => s.id === hidden.seriesId).games.at(-1).status, "SCHEDULED");
  assert.deepEqual((await get(`/schedule?day=${later.day}`)).games, []);
  await call("/games/" + later.id, { code: 404 });
  await write("/playoffs/reveal", { gameIds: finish.gameIds.filter((id) => !published.has(id)) });
  const finishedBracket = await get("/playoffs");
  assert.equal(finishedBracket.series.length, 15);
  const winner = finishedBracket.series.find((s) => s.round === "FINALS").winnerTeam;
  assert.equal((await get(`/teams/${winner}`)).team.id, finish.completion.championTeamId);
  assert.equal((await advance("PLAYOFFS")).data.phase, "COMPLETE");
  assert.equal((await admin(`/trades/${late.id}`)).status, "REJECTED");
  const closed = await write("/trades", postseasonTrade, 409);
  assert.equal(closed.error.details.issues.find((issue) => issue.code === "INVALID_PHASE").overridable, false);
  database((db) => db.exec("UPDATE DraftPick SET ownerTeamId=2 WHERE draftYear=2027 AND originalTeamId=3 AND round=2"));
  const draft = await get("/draft?season=2027");
  assert.equal(draft.picks.find((pick) => pick.id === postseasonAsset.pickId).ownerTeam, postseasonAsset.fromTeam);
  const rollover = await advance("COMPLETE");
  assert.equal(rollover.data.seasonYear, 2027);
  const phase = (await get("/transactions")).transactions[0];
  assert.equal(phase.id, rollover.auditId);
  assert.equal(phase.seasonYear, 2027);
  assert.equal(phase.simDay, 0);
  assert.equal((await get("/transactions?season=2026")).transactions.some(entry => entry.id === phase.id), false);
  assert.equal((await admin("/expansion")).seasonYear, 2026);
  await write("/settings", { expectedSeasonYear: 2026, rosterMax: 17, reason: "Late vote" }, 409, "PATCH");
  assert.equal((await admin("/settings")).rosterMax, 15);
  assert.equal((await get(`/players/${expiredSlug}`)).contract, null);
  const carried = (await get("/free-agents?season=2027")).freeAgents;
  for (const slug of [fixturePlayers[0], fixturePlayers[1], expiredSlug]) {
    assert.ok(carried.some((listing) => listing.player.slug === slug && listing.status === "AVAILABLE"));
  }
  const historical = (await get("/free-agents?season=2026")).freeAgents.find((row) => row.player.slug === expiredSlug);
  assert.equal(historical.status, "SIGNED");
  assert.equal(historical.signedTeam, "LAL");
  assert.equal(historical.player.freeAgent, true);
  assert.deepEqual(carried.find((row) => row.player.slug === expiredSlug).allowedTeams, []);
  assert.deepEqual((await get("/popularity?season=2026")), { value: 50, history: [], nextOffset: null });
  await write("/popularity", { value: 60, reason: "New-season popularity" });
  assert.equal((await get("/popularity?season=2026")).value, 50);
  assert.equal((await get("/popularity?season=2027")).value, 60);
  assert.equal((await advance("OFFSEASON")).data.phase, "DRAFT_LOTTERY");
  const lotteryBoard = (await write("/lottery/run")).data;
  const lottery = lotteryBoard.lottery;
  const firstRound = lotteryBoard.picks.slice(0, 32);
  const secondRound = lotteryBoard.picks.slice(32);
  const draw = lottery.slots.map((slot) => slot.team).reverse();
  assert.deepEqual(firstRound.slice(0, 16).map((p) => p.originalTeam), draw);
  const worst = secondRound.map((p) => p.originalTeam);
  assert.deepEqual(firstRound.slice(16).map((p) => p.originalTeam), worst.filter((team) => !draw.includes(team)));
  const standings = (await get("/standings?season=2026")).conferences.flatMap((c) => c.teams);
  const wins = worst.map((team) => standings.find((row) => row.team === team).wins);
  assert.deepEqual(wins, [...wins].sort((a, b) => a - b));
  const owners = new Map(draft.picks.map((p) => [p.id, p.ownerTeam]));
  for (const pick of lotteryBoard.picks) assert.equal(pick.ownerTeam, owners.get(pick.id));
  assert.equal(lottery.slots.length, 16);
  assert.deepEqual((await get("/draft")).lottery.slots, []);
  const secretPicks = lotteryBoard.picks.filter((p) => p.pickNumber <= 16 && p.ownerTeam !== null);
  assert.ok(secretPicks.length > 0);
  await Promise.all(secretPicks.map(async (pick) => {
    const team = await get(`/teams/${pick.ownerTeam}`);
    assert.equal(team.picks.find((publicPick) => publicPick.id === pick.id)?.pickNumber, null);
  }));
  const revealedPick = secretPicks.find((pick) => pick.pickNumber === 16);
  const revealFirst = { expectedSeasonYear: 2027, expectedRevealedCount: 0 };
  assert.equal((await write("/lottery/reveal", revealFirst)).data.lottery.revealedCount, 1);
  await write("/lottery/reveal", revealFirst, 409);
  await advance("DRAFT_LOTTERY", 409);
  const revealedTeam = await get(`/teams/${revealedPick.ownerTeam}`);
  assert.equal(revealedTeam.picks.find((publicPick) => publicPick.id === revealedPick.id).pickNumber, 16);
  const partial = await get("/draft");
  assert.deepEqual(partial.lottery.slots, lottery.slots.slice(0, 1));
  assert.equal(partial.lottery.slots[0].pickNumber, 16);
  assert.equal(partial.picks.filter((p) => p.pickNumber !== null).length, 49);
  for (const pick of secretPicks.filter((pick) => pick.id !== revealedPick.id)) {
    assert.equal(partial.picks.find((publicPick) => publicPick.id === pick.id).pickNumber, null);
    const team = await get(`/teams/${pick.ownerTeam}`);
    assert.equal(team.picks.find((publicPick) => publicPick.id === pick.id).pickNumber, null);
  }
  await write("/lottery/reveal", { count: 15, expectedSeasonYear: 2027, expectedRevealedCount: 1 });
  assert.equal((await get("/draft")).lottery.slots.length, 16);
  assert.equal((await advance("DRAFT_LOTTERY")).data.phase, "DRAFT");
  for (const pick of (await admin("/draft")).picks) {
    await write(`/draft/picks/${pick.id}`, { status: "FORFEITED", expectedStatus: pick.status, expectedOwnerTeam: pick.ownerTeam, reason: "Complete the rollover rehearsal" }, 200, "PATCH");
  }
  assert.equal((await advance("DRAFT")).data.phase, "FREE_AGENCY");
  const restricted = (await admin("/free-agents")).freeAgents.find((row) => row.player.slug === fixturePlayers[1]);
  assert.deepEqual(restricted.allowedTeams, ["SEA"]);
  await write(`/free-agents/${restricted.id}/bids`, { team: "LVJ", salaryCost: 1, expectedBidRound: restricted.bidRound }, 409);
  database((db) => {
    db.prepare("INSERT INTO FreeAgentBid(freeAgentId,teamId,attempt,salaryCost,bidRound) VALUES(?,1,1,1,?)").run(restricted.id, restricted.bidRound);
    db.prepare("UPDATE FreeAgent SET bidRound=bidRound+1 WHERE id=?").run(restricted.id);
  });
  assert.equal((await admin("/overview")).pendingBids, 0);
  assert.equal((await advance("FREE_AGENCY")).data.phase, "REGULAR_SEASON");
}


await test("Serve the migrated production seed", async () => {
  await runCase(async ({ get }) => {
    assert.equal((await get("/teams")).teams.length, 32);
    assert.equal((await get("/players?q=nikola%20jokic")).players[0].slug, "nikola-jokic");
    assert.equal((await get("/players?q=joki%C4%87")).players[0].slug, "nikola-jokic");
    assert.ok((await get("/players/lebron-james")).historicalStats.length > 0);
    assert.equal((await get("/teams/LAL")).cap.rosterCount, 15);
  }, { synthetic: false });
});
await test("Apply HTTP authentication and public rate limits", async () => runCase(authAndPublicLimits));
await test("Validate HTTP contracts, audit changes, recover snapshots and export SQLite", async () => runCase(publicAndRecovery));
await test("Follow popularity history past the old offset limit", () => runCase(async ({ get, database }) => {
  database((db) => db.exec(`
    WITH RECURSIVE seq(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM seq WHERE i<100002)
    INSERT INTO PopularityLog(seasonId,previousValue,newValue,reason)
      SELECT 1,50,51,'Edit '||i FROM seq
  `));
  const page = await get("/popularity?offset=100000&limit=1");
  assert.equal(page.history[0].reason, "Edit 2");
  assert.equal(page.nextOffset, 100001);
  const last = await get("/popularity?offset=" + page.nextOffset);
  assert.equal(last.history[0].reason, "Edit 1");
  assert.equal(last.nextOffset, null);
}));
await test("Restore all mutable tables across an added-column migration", async (trial) => {
  const scratch = mkdtempSync(join(tmpdir(), "nba-upgrade-checkpoint-"));
  trial.after(() => rmSync(scratch, { recursive: true, force: true }));
  const dbPath = join(scratch, "league.db");
  const snapshotDir = join(scratch, "snapshots");
  prepare(seedPath, dbPath, { synthetic: true });
  withDatabase(dbPath, (db) => db.exec(`
    INSERT INTO PlayoffSeries(seasonId,round,conference,slot,higherSeedTeamId,lowerSeedTeamId)
      VALUES(1,'FIRST_ROUND','EAST','E-1-8',1,2);
    INSERT INTO Game(seasonId,stage,day,homeTeamId,awayTeamId,seed,status,homeScore,awayScore,seriesId,seriesGameNumber)
      VALUES(1,'PLAYOFFS',1,1,2,1,'FINAL',100,90,last_insert_rowid(),1);
    INSERT INTO BoxScoreLine SELECT g.id,r.playerId,r.teamId,1,30,NULL,2,0,0,0,0,0,0,0,0,1,1,0,0,0,0,10
      FROM Game g JOIN RosterSpot r ON r.teamId=g.homeTeamId AND r.rotationOrder=1;
    INSERT INTO Injury(playerId,seasonId,gameId,description,gamesOut,gamesRemaining)
      SELECT playerId,1,gameId,'Recovery',2,1 FROM BoxScoreLine;
    INSERT INTO FreeAgentBid(freeAgentId,teamId,attempt,salaryCost) SELECT min(id),1,1,2 FROM FreeAgent;
    INSERT INTO Trade(seasonId) VALUES(1);
    INSERT INTO TradeParticipant(tradeId,teamId,slot) SELECT id,1,1 FROM Trade UNION ALL SELECT id,2,2 FROM Trade;
    INSERT INTO TradeAsset(tradeId,fromTeamId,toTeamId,playerId) SELECT id,1,2,playerId FROM Trade,BoxScoreLine;
    INSERT INTO ExpansionProtection(seasonId,teamId,playerId,slot) SELECT 1,1,playerId,1 FROM BoxScoreLine;
    INSERT INTO ExpansionPick(seasonId,pickNumber,fromTeamId,toTeamId,playerId)
      SELECT 1,1,2,t.id,r.playerId FROM Team t,RosterSpot r WHERE t.abbreviation='SEA' AND r.teamId=2 AND r.rotationOrder=9;
  `));
  const before = await serve({ executable, dbPath, snapshotDir });
  let checkpoint, original, tables;
  try {
    checkpoint = await before.write("/snapshots", { reason: "Before migration" }, 201);
    original = withDatabase(dbPath, (db) => join(snapshotDir, db.prepare(
      "SELECT snapshotFile FROM LeagueTransaction WHERE id=?",
    ).get(checkpoint.auditId).snapshotFile));
    tables = withDatabase(original, (db) => {
      const immutable = new Set(["Team", "Player", "OpeningRosterSpot", "HistoricalSeasonStat", "PlayerRating",
        "DraftClass", "DraftProspect", "LeagueTransaction", "LeagueTransactionTeam", "_prisma_migrations"]);
      return new Map(db.prepare("SELECT name FROM sqlite_schema WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name").all()
        .filter(({ name }) => !immutable.has(name))
        .map(({ name }) => [name, db.prepare(`SELECT * FROM "${name}" ORDER BY 1`).all()]));
    }, { readOnly: true });
  } finally {
    await before.stop();
  }
  const savedBytes = readFileSync(original);
  const migrationsDir = join(scratch, "migrations");
  cpSync(resolve("prisma/migrations"), migrationsDir, { recursive: true });
  const migration = join(migrationsDir, "99991231000000_checkpoint_fixture");
  mkdirSync(migration);
  writeFileSync(join(migration, "migration.sql"),
    "ALTER TABLE SimSeason ADD COLUMN fixtureFlag INTEGER NOT NULL DEFAULT 0;\n" +
    "ALTER TABLE RosterSpot ADD COLUMN fixtureNote TEXT NOT NULL DEFAULT 'new';\n" +
    "UPDATE RosterSpot SET fixtureNote='migrated' WHERE isStarter=1;\n");
  const after = await serve({ executable, dbPath, snapshotDir, migrationsDir });
  try {
    await after.write("/popularity", { value: 60, reason: "Later change" });
    withDatabase(dbPath, (db) => {
      db.exec(`
        UPDATE RosterSpot SET fixtureNote='later';
        UPDATE SimSeason SET salaryCap=49, fixtureFlag=1;
        UPDATE SeasonTeam SET lotteryWeight=1;
        UPDATE TeamTactics SET pace=1;
        UPDATE TeamStaff SET quality=6;
        UPDATE PlayerContract SET salaryCost=2;
        UPDATE DraftPick SET protectionNotes='later';
        DELETE FROM Injury;
        DELETE FROM Game;
        DELETE FROM PlayoffSeries;
        DELETE FROM TradeAsset;
        DELETE FROM Trade;
        DELETE FROM FreeAgentBid;
        DELETE FROM FreeAgent;
        DELETE FROM ExpansionPick;
        DELETE FROM ExpansionDraft;
      `);
      for (const [table, records] of tables) {
        const live = db.prepare(`SELECT * FROM "${table}" ORDER BY 1`).all();
        assert.notDeepEqual(live, records, table);
      }
    });
    const files = readdirSync(snapshotDir);
    for (let i = 0; i < 3; i++) {
      assert.equal((await after.admin(`/snapshots/${checkpoint.auditId}`)).snapshot.recoverable, true);
      assert.deepEqual(readdirSync(snapshotDir), files);
    }
    await after.write(`/snapshots/${checkpoint.auditId}/rollback`, {
      revision: (await after.admin(`/snapshots/${checkpoint.auditId}`)).revision, confirmation: "ROLLBACK", reason: "Restore the upgraded checkpoint",
    });
    withDatabase(dbPath, (db) => {
      for (const [table, records] of tables) {
        const byRow = (values) => values.map((row) => JSON.stringify(row)).sort();
        const expected = table === "RosterSpot"
          ? records.map((row) => ({ ...row, fixtureNote: row.isStarter ? "migrated" : "new" }))
          : table === "SimSeason" ? records.map(row => ({ ...row, fixtureFlag: 0 })) : records;
        assert.deepEqual(byRow(db.prepare(`SELECT * FROM "${table}"`).all()), byRow(expected), table);
      }
    });
    assert.deepEqual(readFileSync(original), savedBytes);
  } finally {
    await after.stop();
  }
});
await test("Safely undo an expansion pick after snapshot rescue", async () => {
  await runCase(async (context) => expansion(context, (await context.get("/teams")).teams, true));
});
await test("Negotiate and reopen free-agent listings within one bid allowance", async () => {
  await runCase(async (context) => {
    const { write, database } = context;
    await write("/free-agents", { playerSlug: fixturePlayers[2] }, 409);
    database((db) => db.exec("UPDATE SimSeason SET phase='FREE_AGENCY' WHERE startYear=2026"));
    await freeAgency(context);
  });
});
await test("Protect playable lineups even when an override or roster correction is requested", async () => {
  await runCase(async (context) => {
    const { get, write, database } = context;
    const injury = "Lineup fixture";
    const { roster: bos } = await get("/teams/BOS");
    const { roster: lal } = await get("/teams/LAL");
    database((db) => {
      db.exec("UPDATE SimSeason SET phase='REGULAR_SEASON' WHERE startYear=2026");
      const insert = db.prepare(`
        INSERT INTO Injury(playerId,seasonId,description,gamesOut,gamesRemaining)
        SELECT ?,id,?,1,1 FROM SimSeason WHERE startYear=2026
      `);
      for (const player of [...bos.slice(5), lal[0]]) insert.run(player.id, injury);
    });
    const assets = [
      { playerSlug: bos[0].slug, fromTeam: "BOS", toTeam: "LAL" },
      { playerSlug: lal[0].slug, fromTeam: "LAL", toTeam: "BOS" },
    ];
    const participants = ["BOS", "LAL"].map((team) => ({ team, signed: true }));
    const trade = { participants, assets, overrideReason: "Roster override" };
    const denied = await write("/trades/approve", trade, 409);
    const issue = denied.error.details.issues.find((issue) => issue.code === "LINEUP_UNAVAILABLE");
    assert.equal(issue.team, "BOS");
    assert.equal(issue.overridable, false);
    assert.equal((await write(`/players/${bos[0].slug}/release`, { fromTeam: "BOS", reason: "Test release" }, 409)).error.code, "LINEUP_UNAVAILABLE");
    const corrected = await write("/teams/SEA/roster",
      { fromTeam: "BOS", playerSlug: bos[0].slug, reason: "Test correction" }, 409, "PATCH");
    assert.equal(corrected.error.code, "LINEUP_UNAVAILABLE");
    assets[1].playerSlug = lal[1].slug;
    assert.equal((await write("/trades/approve", trade, 201)).data.status, "APPROVED");
  });
});
await test("Release SQLite exports after cancellation and report stalled downloads as incomplete", async () => {
  await Promise.all(["cancel", "stall"].map((mode) => runCase(async ({ call, dump, database, dbPath }) => {
    database((db) => db.exec("CREATE TABLE DumpFixture(data BLOB); INSERT INTO DumpFixture VALUES (zeroblob(16777216))"));
    const response = await dump();
    assert.equal(response.status, 200);
    const size = Number(response.headers.get("content-length"));
    assert.ok(size > 16777216);
    const reader = response.body.getReader();
    const first = await reader.read();
    assert.ok(first.value.length > 0);
    const active = await call("/admin/dump", { admin: true, code: 429 });
    assert.equal(active.headers.get("retry-after"), "30");
    const until = performance.now() + 30_100;
    if (mode === "cancel") await reader.cancel();
    else {
      await sleep(17_000);
      let received = first.value.length;
      await assert.rejects(async () => {
        for (;;) {
          const chunk = await reader.read();
          if (chunk.done) break;
          received += chunk.value.length;
        }
      }, { name: "TypeError" });
      assert.ok(received < size);
    }
    const files = readdirSync(join(dbPath, "..")).filter((name) => /^nba-sim-.*\.db$/.test(name));
    assert.deepEqual(files, []);
    await sleep(Math.max(0, until - performance.now()));
    const retry = await dump();
    assert.equal(retry.status, 200);
    const complete = Buffer.from(await retry.arrayBuffer());
    assert.equal(complete.length, size);
    const path = join(dbPath, "..", "retry.db");
    writeFileSync(path, complete);
    withDatabase(path, (db) => assert.equal(db.prepare("PRAGMA quick_check").get().quick_check, "ok"));
  })));
});
await test("Reject infeasible expansion settings and trade submissions", async () => {
  await runCase(async (context) => {
    const { write, database } = context;
    const { id } = context.fixture.tradablePick;
    const proposal = {
      participants: ["BOS", "LAL"].map((team) => ({ team, signed: true })),
      assets: [{ pickId: id, fromTeam: "BOS", toTeam: "LAL" }],
    };
    for (const [partial, field] of [
      [{ fromTeam: "bos" }, "assets[0].fromTeam"],
      [{ toTeam: "BOS" }, "assets[0]"],
      [{ unknown: true }, "assets[0].unknown"],
    ]) {
      const invalid = await write("/trades/validate", {
        ...proposal, assets: [{ ...proposal.assets[0], ...partial }],
      }, 400);
      assert.equal(invalid.error.details.field, field);
    }
    const preview = await write("/trades/validate", proposal);
    const denial = await write("/trades", proposal, 409);
    assert.deepEqual(denial.error.details, preview);
    assert.ok(preview.issues.some(({ code }) => code === "INVALID_PHASE"));
    const settings = (body) => write("/settings", { expectedSeasonYear: 2026, reason: "Expansion limits", ...body }, 409, "PATCH");
    assert.equal((await settings({ rosterMax: 11, rosterMin: 11 })).error.code, "EXPANSION_INFEASIBLE");
    assert.equal((await settings({ salaryCap: 11, confirmation: "CAPS" })).error.code, "EXPANSION_INFEASIBLE");
    database((db) => db.exec("UPDATE PlayerContract SET salaryCost=2"));
    assert.equal((await settings({ maxIndividualSalary: 1, confirmation: "CAPS" })).error.code, "EXPANSION_INFEASIBLE");
  });
});

await test("Reject trade reversal when the pick moved away and came back", async () => {
  await runCase(async (context) => {
    const { write, database } = context;
    const { tradablePick } = context.fixture;
    database((db) => db.exec("UPDATE SimSeason SET phase='DRAFT' WHERE startYear=2026"));
    const trade = async (fromTeam, toTeam) => (await write("/trades/approve", {
      participants: [fromTeam, toTeam].map((team) => ({ team, signed: true })),
      assets: [{ pickId: tradablePick.id, fromTeam, toTeam }],
    }, 201)).data;
    const first = await trade("BOS", "LAL");
    const second = await trade("LAL", "NYK");
    const third = await trade("NYK", "LAL");
    const revert = (id, code = 200) => write(`/trades/${id}/revert`, { reason: "Restore prior owner" }, code);
    const blocked = await revert(first.id, 409);
    assert.equal(blocked.error.code, "TRADE_DEPENDENCY");
    assert.equal(blocked.error.details.tradeId, second.id);
    await revert(third.id);
    await revert(second.id);
    assert.equal((await revert(first.id)).data.status, "REVERTED");
  });
});

await test("Separate roster cap charges from inactive contracts and preserve grandfathered salaries", async () => {
  await runCase(async (context) => {
    const { get, write, database } = context;
    database((db) => db.exec(`
      UPDATE SimSeason SET phase='DRAFT',maxIndividualSalary=2 WHERE startYear=2026;
      UPDATE PlayerContract SET startSeasonYear=2027,salaryCost=3
        WHERE playerId=(SELECT id FROM Player WHERE slug='api-fixture-bos-1');
    `));
    const { roster, cap } = await get("/teams/BOS");
    const player = roster.find(({ slug }) => slug === "api-fixture-bos-1");
    assert.equal(cap.used, 14);
    assert.equal(player.salaryCost, 0);
    assert.equal(player.activeSalaryCost, null);
    assert.equal(player.openingSalaryCost, 1);
    assert.equal((await get(`/players/${player.slug}`)).contract.salaryCost, 3);
    const updated = await write(`/players/${player.slug}/contract`, { fromTeam: "BOS",
      salaryCost: 3, endSeasonYear: 2027, status: "EXPIRING", reason: "Renew existing salary",
    }, 200, "PATCH");
    assert.equal(updated.data.salaryCost, 3);
    assert.equal(updated.data.endSeasonYear, 2027);
    for (const endSeasonYear of [2028, null]) {
      await write(`/players/${player.slug}/contract`, { fromTeam: "BOS", endSeasonYear, status: "ACTIVE", reason: "Extend above limit" }, 409, "PATCH");
    }
    const denied = await write("/settings", { expectedSeasonYear: 2026, rosterMax: 14, reason: "Protect rotation slots" }, 409, "PATCH");
    assert.equal(denied.error.code, "ROTATION_LIMIT");
  });
});

await test("Reject a legacy bid history containing only attempt two", async () => {
  await runCase(async (context) => {
    const { admin, write, database } = context;
    database((db) => db.exec("UPDATE SimSeason SET phase='FREE_AGENCY' WHERE startYear=2026"));
    const { id } = (await admin("/free-agents")).freeAgents.find((row) => row.player.slug === fixturePlayers[0]);
    database((db) => db.prepare(`
      INSERT INTO FreeAgentBid(freeAgentId,teamId,attempt,salaryCost)
      SELECT ?,id,2,1 FROM Team WHERE abbreviation='SEA'
    `).run(id));
    const denied = await write(`/free-agents/${id}/bids`, { team: "SEA", salaryCost: 1, expectedBidRound: 1 }, 409);
    assert.equal(denied.error.code, "BID_LIMIT");
    assert.equal(denied.error.details.field, "team");
  });
});

await test("Rehearse draft, trades, regular season, postseason and rollover over HTTP", async () => {
  await runCase(async (context) => {
    const { get, advance, database } = context;
    await expansion(context, (await get("/teams")).teams);
    const proposal = await draftAndTrades(context);
    assert.equal((await get("/teams/BOS")).cap.rosterCount, 14);
    const missing = await get("/teams/BOS");
    const player = missing.roster[0].id;
    database((db) => db.prepare("DELETE FROM PlayerContract WHERE playerId=?").run(player));
    assert.ok((await advance("DRAFT", 409)).error.details.teams.includes("BOS"));
    database((db) => db.prepare(`
      INSERT INTO PlayerContract(playerId,status,salaryCost,startSeasonYear) VALUES (?,'ACTIVE',?,2026)
    `).run(player, missing.roster[0].salaryCost));
    database((db) => {
      const insert = db.prepare(`
        INSERT INTO Injury(playerId,seasonId,description,gamesOut,gamesRemaining)
        SELECT ?,id,'Opening lineup fixture',1,1 FROM SimSeason WHERE startYear=2026
      `);
      for (const player of missing.roster.slice(4)) insert.run(player.id);
    });
    assert.ok((await advance("DRAFT", 409)).error.details.teams.includes("BOS"));
    database((db) => db.exec("DELETE FROM Injury WHERE description='Opening lineup fixture'"));
    assert.equal((await advance("DRAFT")).data.phase, "REGULAR_SEASON");
    await realLimits(context);
    const expiredSlug = await editTeams(context);
    await engineFlow(context, proposal, expiredSlug);
  });
});

await test("Validate team changes atomically and reject stale or redundant edits", () => runCase(teamEdits));
await test("Allow a complete temporary over-limit roster", () => runCase(oversizedRoster));

await test("Settle and trade a future Denver first without changing the current clock", () =>
  runCase(async ({ admin, write, database }) => {
    database((db) => db.exec("UPDATE LeagueSettings SET currentSeasonId=(SELECT id FROM SimSeason WHERE startYear=2027); UPDATE SimSeason SET phase='DRAFT' WHERE startYear=2027"));
    const { id } = database((db) => db.prepare(`
      SELECT d.id FROM DraftPick d JOIN Team t ON t.id=d.originalTeamId
      WHERE t.abbreviation='DEN' AND d.draftYear=2028 AND d.round=1 AND d.status='UNRESOLVED'
    `).get());
    const before = await admin("/draft");
    const route = `/draft/picks/${id}`;
    await write(route, { status: "FORFEITED", expectedStatus: "UNRESOLVED", reason: "Future pass" }, 409, "PATCH");
    const result = await write(route, { status: "AVAILABLE", expectedStatus: "UNRESOLVED", ownerTeam: "DEN", reason: "Prior obligation conveyed" }, 200, "PATCH");
    assert.equal(result.data.ownerTeam, "DEN");
    await write(route + "/select", { prospectId: 1, expectedOwnerTeam: "DEN" }, 404);
    await write("/trades/approve", {
      participants: ["DEN", "BOS"].map((team) => ({ team, signed: true })),
      assets: [{ pickId: id, fromTeam: "DEN", toTeam: "BOS" }],
    }, 201);
    assert.deepEqual(await admin("/draft"), before);
  }, { synthetic: false }));

await test("Publish offseason eligibility before accepting bids", () => runCase(async ({ get, database, write }) => {
  database((db) => db.exec("UPDATE SimSeason SET phase='OFFSEASON' WHERE startYear=2026"));
  const announced = await write("/free-agents", { playerSlug: fixturePlayers[2] }, 201);
  const listing = await write("/free-agents", { playerSlug: fixturePlayers[2], allowedTeams: ["SEA"] }, 201);
  assert.equal(announced.data.id, listing.data.id);
  assert.deepEqual((await get("/free-agents")).freeAgents.find((a) => a.id === listing.data.id).allowedTeams, ["SEA"]);
  await write(`/free-agents/${listing.data.id}/bids`, { expectedBidRound: 2, team: "SEA", salaryCost: 1 }, 409);
  await write(`/free-agents/${listing.data.id}/award`, { bidId: 1 }, 409);
}));

for (const constraint of ["salaryCap", "rosterMax"]) {
  await test("Recheck " + constraint + " before awarding competing offers", () => runCase(async ({ admin, database, get, write }) => {
    database((db) => db.exec(`
      UPDATE SimSeason SET phase='FREE_AGENCY' WHERE startYear=2026;
      DELETE FROM RosterSpot WHERE teamId=1 AND rotationOrder=15;
      DELETE FROM FreeAgentAllowedTeam;
      UPDATE SimSeason SET salaryCap=${constraint === "salaryCap" ? 18 : 45};
      UPDATE LeagueSettings SET rosterMax=${constraint === "rosterMax" ? 15 : 16};
    `));
    const [a, b] = (await admin("/free-agents")).freeAgents;
    const bid = async (agent, team) => (await write(`/free-agents/${agent.id}/bids`, { expectedBidRound: 1, team, salaryCost: 3 }, 201)).data;
    const prior = await bid(a, "BOS");
    const stale = await bid(b, "BOS");
    const alternate = await bid(b, "LVJ");
    assert.equal(stale.valid, true);
    await write(`/free-agents/${a.id}/award`, { bidId: prior.id });
    const listing = async () => (await admin("/free-agents")).freeAgents.find((row) => row.id === b.id);
    const before = await listing();
    assert.equal(before.bids[0].valid, false);
    assert.equal((await write(`/free-agents/${b.id}/award`, { bidId: stale.id }, 409)).error.code, "BID_UNAVAILABLE");
    assert.deepEqual(await listing(), before);
    assert.equal((await get("/players/" + b.player.slug)).contract, null);
    await write(`/free-agents/${b.id}/award`, { bidId: alternate.id });
    assert.deepEqual((await listing()).bids.map((e) => e.status), ["REJECTED", "APPROVED"]);
    assert.equal((await get("/players/" + b.player.slug)).contract.salaryCost, 3);
    const team = await get("/teams/LVJ");
    assert.equal(team.cap.used, 3);
    assert.equal(team.roster[0].slug, b.player.slug);
  }));
}

await test("Rank published games and qualify players using regular season minutes", () => runCase(publishedGames));
