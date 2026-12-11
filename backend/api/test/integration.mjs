import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { existsSync } from "node:fs";
import { join, resolve } from "node:path";
import { createServer } from "node:net";
import { DatabaseSync } from "node:sqlite";
import { setTimeout as sleep } from "node:timers/promises";

const dbPath = resolve(process.argv[2]);
const executable = resolve(process.argv[3]);
const migrations = resolve("prisma/migrations");
const token = "nba-api-test";
const fixturePlayers = ["api-fixture-agent-a", "api-fixture-agent-b", "api-fixture-agent-c"];
const fixtureProspects = ["api-fixture-prospect-a", "api-fixture-prospect-b", "api-fixture-prospect-c"];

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
    const prospects = fixtureProspects.map((slug, i) => insertProspect.get(addPlayer(slug), 1001 + i).id);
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
      UPDATE DraftPick SET status='FORFEITED', ownerTeamId=NULL
      WHERE draftYear=2026 AND COALESCE(originalPickNumber,0) NOT IN (1,2);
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
    return { prospects, tradablePick, season };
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
      SNAPSHOT_DIR: join(dbPath, "..", "office-snapshots"),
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

async function stop() {
  if (app?.exitCode === null) {
    app.kill("SIGTERM");
    await exited;
  }
  app = null;
}

async function publicAndRecovery() {
  const teamsResponse = await call("/teams");
  const teams = teamsResponse.value;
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
  assert.equal((await get("/draft")).year, 2026);
  assert.ok((await get("/free-agents")).freeAgents.some((row) => row.player.slug === fixturePlayers[0]));
  assert.deepEqual((await get("/transactions?team=LAL")).transactions, []);
  assert.deepEqual((await get("/popularity")).history, []);
  await call("/games/999999", { code: 404 });
  await call("/players?limit=0", { code: 400 });
  await call("/not-a-route", { code: 404 });
  await call("/admin/overview", { code: 401 });
  await call("/admin/settings", { headers: { Authorization: "Bearer wrong" }, code: 401 });
  assert.equal((await admin("/overview")).status.phase, "EXPANSION_DRAFT");
  await write("/settings", { salaryCap: 100, reason: "Rehearsal cap" }, 400, "PATCH");
  await write("/settings", { salaryCap: 100, rosterMax: 20, reason: "Rehearsal cap", confirmation: "CAPS" }, 200, "PATCH");
  assert.equal((await admin("/settings")).salaryCap, 100);
  const status = await call("/status");
  const edit = await write("/popularity", { value: 55, reason: "Rehearsal adjustment", actorNote: "Office" });
  assert.equal(edit.data.newValue, 55);
  const changed = await call("/status", { headers: { "If-None-Match": status.headers.get("etag") } });
  assert.equal(changed.value.popularity, 55);
  assert.notEqual(changed.headers.get("etag"), status.headers.get("etag"));
  const audited = await admin("/audit?kind=POPULARITY_EDIT");
  assert.equal(audited.entries[0].actorNote, "Office");
  await write(`/audit/${edit.auditId}/undo`);
  assert.equal((await get("/status")).popularity, 50);
  const snap = await write("/snapshots", { reason: "Before test adjustment" }, 201);
  await write("/popularity", { value: 59, reason: "Test rollback" });
  assert.ok((await admin("/snapshots")).snapshots.some((s) => s.id === snap.auditId));
  assert.ok((await admin(`/snapshots/${snap.auditId}`)).affectedEntries.length > 0);
  await write(`/snapshots/${snap.auditId}/rollback`, { confirmation: "DROP", reason: "Wrong confirmation" }, 400);
  await write(`/snapshots/${snap.auditId}/rollback`, { confirmation: "ROLLBACK", reason: "Rehearsal" });
  assert.equal((await get("/status")).popularity, 50);
  assert.ok((await admin("/audit")).entries.find((entry) => entry.id === edit.auditId).rolledBackById);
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
  state = (await write("/expansion/picks", { playerSlug: first.slug, team: state.onTheClock }, 201)).data;
  assert.equal(state.picks.length, 1);
  state = (await write("/expansion/picks/undo")).data;
  assert.equal(state.picks.length, 0);
  assert.equal(state.onTheClock, state.firstTeam);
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
  assert.equal(board.picks.length, 64);
  const first = board.picks.find((pick) => pick.id === board.onTheClock);
  assert.equal(first.status, "UNRESOLVED");
  await write(`/draft/picks/${first.id}/select`, { prospectId: fixture.prospects[0] }, 409);
  await write(`/draft/picks/${first.id}`, { ownerTeam: first.originalTeam, status: "AVAILABLE", reason: "Protection conveyed" }, 200, "PATCH");
  const pick = (id, prospect, moraleBoost) => write(`/draft/picks/${id}/select`, { prospectId: prospect, moraleBoost });
  let state = (await pick(first.id, fixture.prospects[0], true)).data;
  assert.equal(state.picks.find((p) => p.id === first.id).moraleBoost, true);
  assert.equal((await write("/draft/picks/undo")).data.onTheClock, first.id);
  state = (await pick(first.id, fixture.prospects[0], true)).data;
  await write("/draft/reset", { confirmation: "RESET" });
  state = (await pick(first.id, fixture.prospects[0], true)).data;
  state = (await pick(state.onTheClock, fixture.prospects[1], false)).data;
  assert.equal(state.onTheClock, null);
  assert.equal((await admin("/draft")).picks.filter((p) => p.status === "USED").length, 2);
  const bos = (await get("/teams/BOS")).roster[0];
  const lal = (await get("/teams/LAL")).roster[0];
  const move = await write("/teams/BOS/roster",
    { playerSlug: lal.slug, fromTeam: "LAL", reason: "Fixture roster correction" }, 200, "PATCH");
  assert.ok(move.data.some((player) => player.slug === lal.slug));
  await write("/teams/BOS/roster",
    { playerSlug: lal.slug, fromTeam: "LAL", reason: "Stale source roster" }, 409, "PATCH");
  await write(`/audit/${move.auditId}/undo`);
  assert.equal((await get(`/players/${lal.slug}`)).player.team, "LAL");
  const { id, abbreviation } = fixture.tradablePick;
  const opposite = abbreviation === "LAL" ? "BOS" : "LAL";
  const proposal = {
    participants: [{ team: "BOS", signed: true }, { team: "LAL", signed: false }],
    assets: [
      { fromTeam: "BOS", toTeam: "LAL", playerSlug: bos.slug },
      { fromTeam: "LAL", toTeam: "BOS", playerSlug: lal.slug },
      { fromTeam: abbreviation, toTeam: opposite, pickId: id },
    ],
    notes: "Fixture trade",
  };
  const preview = await write("/trades/validate", proposal);
  assert.equal(preview.valid, false);
  assert.ok(preview.issues.some((issue) => issue.code === "MISSING_SIGNATURE"));
  const trade = (await write("/trades", proposal, 201)).data;
  assert.equal((await admin(`/trades/${trade.id}`)).status, "PENDING");
  assert.ok((await admin("/trades?status=PENDING")).trades.some((row) => row.id === trade.id));
  await write(`/trades/${trade.id}/approve`, {}, 409);
  const approval = await write(`/trades/${trade.id}/approve`, { signatures: ["BOS", "LAL"] });
  assert.equal(approval.data.checklist.length, 3);
  assert.equal((await get(`/players/${bos.slug}`)).player.team, "LAL");
  assert.equal((await get("/transactions?team=LAL&kind=TRADE_APPROVED")).transactions.length, 1);
  await write(`/trades/${trade.id}/revert`, { reason: "Fixture revert" });
  assert.equal((await get(`/players/${bos.slug}`)).player.team, "BOS");
  const rejected = (await write("/trades", proposal, 201)).data;
  assert.equal((await write(`/trades/${rejected.id}/reject`, { reason: "Fixture rejection" })).data.status, "REJECTED");
  return proposal;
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
  await write(`/free-agents/${released.data.id}/close`, { reason: "Fixture closure" });
  return roster[0].slug;
}

async function job(mode, confirmation = {}, { cancel = false } = {}) {
  const preview = await write("/simulate/preview", { mode });
  assert.ok(preview.gameCount > 0);
  let result = await write("/simulate", { mode, ...confirmation }, 202);
  if (cancel) await write(`/simulate/${result.id}/cancel`);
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
  const day = await job("DAY");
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
  await job("TO_END_OF_SEASON", { confirmation: "FINISH" });
  assert.equal((await get("/status")).tradeDeadlinePassed, true);
  const deadline = await write("/trades/validate", proposal);
  assert.ok(deadline.issues.some((issue) => issue.code === "TRADE_DEADLINE"));
  assert.equal((await advance("REGULAR_SEASON")).data.phase, "PLAY_IN");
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
  assert.equal((await get(`/players/${injured.slug}`)).player.injured, true);
  const next = await job("NEXT_GAME");
  assert.equal((await get(`/players/${injured.slug}`)).player.injured, true);
  const held = await get(`/games/${next.gameIds[0]}`);
  assert.equal(held.game.status, "SCHEDULED");
  assert.equal(held.game.homeScore, null);
  assert.deepEqual(held.home.lines, []);
  assert.ok((await admin("/playoffs")).games.some((g) => g.id === held.game.id && g.status === "FINAL"));
  await advance("PLAY_IN", 409);
  await write("/playoffs/reveal", { gameIds: next.gameIds });
  assert.equal((await get(`/games/${held.game.id}`)).game.status, "FINAL");
  assert.equal((await get(`/players/${injured.slug}`)).player.injured, false);
  const rest = await job("FINISH_ROUND", { confirmed: true });
  await write("/playoffs/reveal", { gameIds: rest.gameIds });
  assert.equal((await get("/playoffs")).playIn.length, 6);
  assert.equal((await advance("PLAY_IN")).data.phase, "PLAYOFFS");
  const series = await job("FINISH_SERIES", { confirmed: true });
  assert.ok(series.completedGames >= 4);
  assert.ok((await get("/playoffs")).series.every((s) => s.winnerTeam === null));
  await write("/playoffs/reveal", { gameIds: series.gameIds });
  assert.ok((await get("/playoffs")).series.some((s) => s.winnerTeam));
  const finish = await job("FINISH_PLAYOFFS", { confirmation: "FINISH" });
  await write("/playoffs/reveal", { gameIds: finish.gameIds });
  assert.equal((await get("/playoffs")).series.length, 15);
  assert.equal((await advance("PLAYOFFS")).data.phase, "COMPLETE");
  assert.equal((await advance("COMPLETE")).data.seasonYear, 2027);
  assert.equal((await get(`/players/${expiredSlug}`)).contract, null);
  assert.equal((await advance("OFFSEASON")).data.phase, "DRAFT_LOTTERY");
  const lottery = (await write("/lottery/run")).data.lottery;
  assert.equal(lottery.slots.length, 16);
  assert.deepEqual((await get("/draft")).lottery.slots, []);
  assert.equal((await write("/lottery/reveal")).data.lottery.revealedCount, 1);
  const partial = await get("/draft");
  assert.deepEqual(partial.lottery.slots, lottery.slots.slice(0, 1));
  assert.equal(partial.picks.filter((p) => p.pickNumber !== null).length, 49);
  await write("/lottery/reveal", { count: 15 });
  assert.equal((await get("/draft")).lottery.slots.length, 16);
  assert.equal((await advance("DRAFT_LOTTERY")).data.phase, "DRAFT");
}

try {
  const fixture = prepare();
  await start();
  const teams = await publicAndRecovery();
  await expansion(teams);
  const proposal = await draftAndTrades(fixture);
  const firstSeason = await advance("DRAFT", [200, 503]);
  if (firstSeason.data) {
    const expiredSlug = await freeAgencyAndTeams();
    await engineFlow(proposal, expiredSlug);
    console.log("HTTP smoke passed with regular season, play-in, playoffs, and the next lottery.");
  } else {
    assert.equal(firstSeason.error.code, "UNAVAILABLE");
    assert.equal(existsSync("backend/engine/engine.mli"), false, "The engine library is present but the API did not link it");
    await stop();
    database((db) => {
      db.prepare("UPDATE SimSeason SET phase='REGULAR_SEASON' WHERE id=?").run(fixture.season);
    });
    await start();
    await freeAgencyAndTeams();
    const unavailable = await write("/simulate", { mode: "DAY" }, 503);
    assert.equal(unavailable.error.code, "UNAVAILABLE");
    console.log("HTTP smoke passed on the API-only build. Engine routes reported unavailable.");
  }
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
