import assert from "node:assert/strict";
import { connect } from "node:net";
import { copyFileSync, existsSync, mkdtempSync, readdirSync, rmSync, utimesSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { test } from "node:test";
import { launchServer, spawnServer } from "../../bin/test/server.mjs";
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
        const server = await spawnServer(executable, { ...process.env,
          BIND_ADDRESS: address, ADMIN_TOKEN: value, CREDENTIALS_DIRECTORY: "",
          DB_PATH: join(dir, "db"), MIGRATIONS_DIR: resolve("prisma/migrations"),
          APP_ENV: address === "0.0.0.0" ? "development" : "production",
        });
        try {
          assert.deepEqual(await server.waitForExit(5000), [1, null], server.log());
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

rehearsal("Lock, pick and undo preserve a feasible expansion board", async ({ get, write, database }) => {
  const board = () => get("/admin/expansion");
  const pick = (draft, player, status) => write("/expansion/picks", { playerSlug: player.slug, team: draft.onTheClock }, status);
  await write("/expansion/coin-toss", {}, 409);
  assert.equal((await board()).onTheClock, null);
  assert.equal((await board()).firstTeam, null);
  assert.deepEqual((await get("/admin/audit")).entries, []);
  const save = (playerSlugs, status) => write("/expansion/protections/ATL", { playerSlugs }, status, "PUT");
  const slugs = (await get("/teams/ATL")).roster.map(p => p.slug);
  for (const values of [slugs.slice(0, 7), slugs.slice(0, 9), Array(8).fill(slugs[0])])
    assert.equal((await save(values, 400)).error.details.field, "playerSlugs");
  const saved = await save(slugs.slice(0, 8));
  await save(slugs.slice(0, 8), 409);
  assert.equal((await get("/admin/audit")).entries[0].id, saved.auditId);
  database(db => db.exec(`
    INSERT OR IGNORE INTO ExpansionProtection(seasonId, teamId, playerId, slot)
      SELECT currentSeasonId,teamId,playerId,rotationOrder FROM RosterSpot, LeagueSettings WHERE rotationOrder<=8;
    UPDATE PlayerContract SET salaryCost=2 WHERE playerId IN (SELECT playerId FROM RosterSpot
      JOIN Team ON Team.id=teamId WHERE abbreviation='ATL' AND rotationOrder>8);
  `));
  const limits = (values, status) => write("/settings", { expectedSeasonYear: 2026, confirmation: "CAPS", reason: "Test expansion", ...values }, status, "PATCH");
  await limits({ maxIndividualSalary: 1 });
  assert.deepEqual((await write("/expansion/lock", {}, 409)).error.details.teams, ["ATL"]);
  assert.ok(!(await board()).available.some(p => p.team === "ATL"));
  await limits({ maxIndividualSalary: 2, salaryCap: 12 });
  await write("/expansion/lock");
  await limits({ maxIndividualSalary: 1 }, 409);
  let draft = (await write("/expansion/coin-toss")).data;
  const audit = await get("/admin/audit");
  await pick(draft, draft.available.find(p => p.team === "ATL"), 409);
  assert.deepEqual(await board(), draft);
  assert.deepEqual(await get("/admin/audit"), audit);
  assert.equal((await get("/teams/ATL")).roster.length, 15);
  assert.equal((await get("/teams/" + draft.firstTeam)).roster.length, 0);
  for (let i = 0; i < 2; ++i) draft = (await pick(draft, draft.available.find(p => p.salaryCost === 1), 201)).data;
  const expectedPickId = draft.picks.at(-1).id;
  await write("/expansion/picks/undo", { expectedPickId });
  await write("/expansion/picks/undo", { expectedPickId }, 409);
  draft = await board();
  assert.equal(draft.picks.length, 1);
  while (draft.picks.length < 24) draft = (await pick(draft, draft.available.find(p => p.salaryCost === 1), 201)).data;
  await limits({ salaryCap: 11, rosterMin: 11 });
  await write("/expansion/picks/undo", { expectedPickId: draft.picks.at(-1).id }, 409);
  assert.equal((await board()).picks.length, 24);
});

rehearsal("Draft selections, undo and unsigned classes follow the live player pool", async ({ get, write, database }) => {
  database(db => db.exec(`
    UPDATE LeagueSettings SET currentSeasonId=(SELECT id FROM SimSeason WHERE startYear=2027);
    UPDATE SimSeason SET phase='DRAFT' WHERE startYear=2027;
    UPDATE DraftPick SET pickNumber=1 WHERE draftYear=2027 AND round=1 AND originalTeamId=(SELECT id FROM Team WHERE abbreviation='SEA');
  `));
  const draft = await get("/admin/draft");
  const { id: prospectId, player: { slug } } = draft.prospects[0];
  const profile = () => get("/players/" + slug);
  const pool = async name => (await get("/players?q=" + slug + "&pool=" + name)).players.some(p => p.slug === slug);
  assert.ok(await pool("PROSPECT"));
  await write("/draft/picks/" + draft.onTheClock + "/select", { prospectId, expectedOwnerTeam: "SEA" });
  assert.ok(await pool("ROSTER"));
  assert.equal(await pool("PROSPECT"), false);
  const { bio } = await profile();
  assert.equal(bio.draftYear, 2027);
  assert.equal(bio.draftPickNumber, 1);
  await write("/draft/picks/undo");
  assert.equal((await profile()).bio.draftYear, null);
  assert.equal((await profile()).bio.draftPickNumber, null);
  assert.ok(await pool("PROSPECT"));
  await write("/draft/picks/" + draft.onTheClock, { status: "FORFEITED", expectedStatus: "AVAILABLE", expectedOwnerTeam: "SEA", reason: "Pass" }, 200, "PATCH");
  database(db => db.exec(`
    UPDATE DraftPick SET status='FORFEITED' WHERE draftYear=2027;
    UPDATE DraftProspect SET draftYear=2028 WHERE draftYear=2027 AND scoutingRank=64;
  `));
  await write("/phase/advance", { expectedPhase: "DRAFT", expectedSeasonYear: 2026, confirmation: "ADVANCE" }, 409);
  await write("/phase/advance", { expectedPhase: "DRAFT", expectedSeasonYear: 2027, confirmation: "ADVANCE" });
  assert.equal(await pool("PROSPECT"), false);
  assert.ok((await get("/draft?year=2027")).prospects.some(p => p.id === prospectId));
  await write("/free-agents", { playerSlug: draft.prospects.at(-1).player.slug }, 409);
  await write("/free-agents", { playerSlug: "api-fixture-prospect-2026-1" }, 201);
  const agent = (await write("/free-agents", { playerSlug: slug }, 201)).data;
  assert.ok(await pool("FREE_AGENT"));
  const bid = (await write("/free-agents/" + agent.id + "/bids", { expectedBidRound: 1, team: "SEA", salaryCost: 1 }, 201)).data;
  const path = "/free-agents/" + agent.id;
  const competing = (await write(path + "/bids", { expectedBidRound: 1, team: "LVJ", salaryCost: 1 }, 201)).data;
  const rejected = await write(path + "/reject", { bidId: competing.id, reason: "Declined" });
  assert.equal(rejected.data.status, "REJECTED");
  assert.ok(rejected.data.decidedAt);
  assert.equal(rejected.data.valid, false);
  await write(path + "/reject", { bidId: competing.id }, 409);
  await write(path + "/award", { bidId: competing.id }, 409);
  assert.equal((await write(path + "/bids", { expectedBidRound: 1, team: "LVJ", salaryCost: 2 }, 201)).data.attempt, 2);
  assert.equal((await get("/admin/free-agents")).freeAgents.find(a => a.id === agent.id)
    .bids.find(b => b.id === bid.id).status, "PENDING");
  assert.ok(!(await get("/transactions")).transactions.some(t => t.id === rejected.auditId));
  await write(path + "/award", { bidId: bid.id });
  assert.ok(await pool("ROSTER"));
  assert.equal(await pool("FREE_AGENT"), false);
  await write("/players/" + slug + "/release", { fromTeam: "SEA", reason: "Reopen" });
  assert.ok(await pool("FREE_AGENT"));
});

rehearsal("Page each player pool once and match secondary positions and display names", async ({ get, database }) => {
  const ids = new Set();
  for (const pool of ["ROSTER", "FREE_AGENT", "PROSPECT"]) {
    let offset = 0;
    do {
      const page = await get("/players?pool=" + pool + "&limit=37&offset=" + offset);
      for (const player of page.players) {
        assert.ok(!ids.has(player.id));
        assert.ok(pool === "ROSTER" ? player.team : pool === "FREE_AGENT" ? player.freeAgent : player.prospect);
        ids.add(player.id);
      }
      offset = page.nextOffset;
    } while (offset !== null);
  }
  assert.equal(ids.size, database(db => db.prepare("SELECT COUNT(*) AS n FROM Player").get().n));
  const secondary = database(db => db.prepare(`SELECT p.slug,t.abbreviation,p.secondaryPosition FROM Player p
    JOIN RosterSpot r ON r.playerId=p.id JOIN Team t ON t.id=r.teamId WHERE p.secondaryPosition<>p.position LIMIT 1`).get());
  const page = await get("/players?team=" + secondary.abbreviation + "&position=" + secondary.secondaryPosition);
  assert.ok(page.players.some(p => p.slug === secondary.slug));
  assert.equal((await get("/players?q=cam-christie")).players[0].slug, "cameron-christie");
}, { synthetic: false });

rehearsal("Rank only qualifying regular season appearances and weight shooting by attempts", async ({ get, database }) => {
  const players = database(db => {
    const roster = db.prepare("SELECT playerId,teamId FROM RosterSpot WHERE teamId=(SELECT id FROM Team WHERE abbreviation='BOS') ORDER BY playerId LIMIT 4").all();
    const home = roster[0].teamId;
    const away = db.prepare("SELECT id FROM Team WHERE abbreviation='LAL'").get().id;
    const game = db.prepare(`INSERT INTO Game(seasonId,stage,day,homeTeamId,awayTeamId,status,seed,homeScore,awayScore,playInSlot,revealedAt)
      SELECT currentSeasonId,?,?,?,?,'FINAL',1,99,98,?,? FROM LeagueSettings RETURNING id`);
    const line = db.prepare(`INSERT INTO BoxScoreLine VALUES (?,?,?,0,?,?,?,0,0,0,0,0,0,0,0,?,?,?,?,?,?,0)`);
    for (let i = 1; i <= 35; ++i) {
      const { id } = game.get(i === 35 ? "PLAY_IN" : "REGULAR_SEASON", i, home, away, i === 35 ? "E-7-8" : null, i === 34 ? null : 1);
      if (i > 2 && i < 34) continue;
      roster.forEach(({ playerId }, index) => {
        const dnp = index === 3 && i === 2;
        const makes = dnp || index === 2 ? 0 : 1;
        const attempts = makes && i === 2 ? 4 : makes;
        line.run(id, playerId, home, dnp ? 0 : 10, dnp ? "Rest" : null, 4 * makes, makes, attempts, makes, attempts, makes, attempts);
      });
    }
    return roster.map(p => p.playerId);
  });
  for (const stat of ["FG_PCT", "THREE_PCT", "FT_PCT"]) {
    const { minGames, leaders } = await get("/leaders?stat=" + stat);
    assert.equal(minGames, 2);
    assert.deepEqual(leaders.map(l => [l.rank, l.player.id, l.value, l.games]), [[1, players[0], 0.4, 2], [2, players[1], 0.4, 2]]);
    assert.deepEqual((await get("/leaders?limit=1&stat=" + stat)).leaders, leaders.slice(0, 1));
  }
  assert.deepEqual((await get("/leaders")).leaders.map(l => l.player.id), players.slice(0, 3));
});

rehearsal("Validate complete trades and refuse stale approvals and replaced contracts", async ({ get, write, database, fixture }) => {
  database(db => db.exec("UPDATE SimSeason SET phase='FREE_AGENCY' WHERE startYear=2026"));
  const participants = ["BOS", "LAL"].map(team => ({ team, signed: true }));
  const outgoing = { playerSlug: "api-fixture-bos-1", fromTeam: "BOS", toTeam: "LAL" };
  const incoming = { playerSlug: "api-fixture-lal-1", fromTeam: "LAL", toTeam: "BOS" };
  const pick = { fromTeam: "BOS", toTeam: "LAL", pickId: fixture.tradablePick.id };
  const swap = { participants, assets: [outgoing, incoming], notes: "private paper agreement", actorNote: "private actor" };
  const team = { team: "SEA", signed: true };
  for (const [patch, field] of [
    [{ participants: [team] }, "participants"],
    [{ participants: [...participants, team, team] }, "participants"],
    [{ participants: [...participants, participants[0]] }, "participants"],
    [{ participants: [...participants, team] }, "participants[2].team"],
    [{ participants: [...participants, { ...team, team: "XXX" }], assets: [outgoing, { ...incoming, toTeam: "XXX" }] }, "participants[2].team"],
    [{ assets: [] }, "assets"],
    [{ assets: Array(65).fill(pick) }, "assets"],
    [{ assets: [outgoing, outgoing] }, "assets"],
    [{ assets: [pick, pick] }, "assets"],
    [{ assets: [outgoing, { ...incoming, pickId: 1 }] }, "assets[1]"],
    [{ assets: [outgoing, { ...pick, toTeam: "SEA" }] }, "assets[1].toTeam"],
    [{ assets: [outgoing, { ...pick, pickId: 999999 }] }, "assets[1].pickId"],
    [{ assets: [outgoing, { ...incoming, playerSlug: "no-such-player" }] }, "assets[1].playerSlug"],
    [{ actorNote: 42 }, "actorNote"], [{ actorNote: "a".repeat(301) }, "actorNote"],
  ]) {
    for (const action of ["validate", "approve"])
      assert.equal((await write("/trades/" + action, { ...swap, ...patch }, 400)).error.details.field, field);
  }
  for (const overrideReason of ["\u00a0", "\u2003", "\u3000"])
    await write("/trades/approve", { participants, assets: [outgoing], overrideReason }, 400);
  const unsigned = [participants[0], { team: "LAL", signed: false }];
  const mixed = await write("/trades/approve", { participants: unsigned, assets: [outgoing], overrideReason: "Cap" }, 409);
  assert.match(mixed.error.message, /signed/);
  assert.deepEqual((await get("/admin/trades")).trades, []);
  assert.deepEqual((await get("/admin/audit")).entries, []);
  const pending = await write("/trades", swap, 201);
  const pendingPick = await write("/trades", { participants, assets: [pick] }, 201);
  const approved = await write("/trades/approve", { ...swap, assets: [...swap.assets, pick] }, 201);
  const stale = await write("/trades/validate", { ...swap, assets: [outgoing, { ...incoming, playerSlug: "api-fixture-lal-2" }] });
  assert.deepEqual(stale.teams, []);
  assert.deepEqual(stale.issues.map(i => i.code), ["ASSET_UNAVAILABLE"]);
  for (const { data: { id } } of [pending, pendingPick]) {
    const failed = await write("/trades/" + id + "/approve", { overrideReason: "No" }, 409);
    assert.equal(failed.error.details.issues[0].code, "ASSET_UNAVAILABLE");
    assert.equal((await get("/admin/trades/" + id)).status, "PENDING");
  }
  const checkFeed = async () => {
    const items = (await get("/transactions?team=BOS&limit=10")).transactions;
    assert.deepEqual((await get("/teams/BOS")).transactions, items);
    for (const item of items) assert.deepEqual(Object.keys(item).sort(),
      ["createdAt", "id", "kind", "playerSlug", "seasonYear", "simDay", "summary", "teams"]);
    return items;
  };
  const publicItems = await checkFeed();
  assert.deepEqual(publicItems.map(x => x.id), [approved.auditId]);
  assert.match(publicItems[0].summary, /Fixture BOS player 1 from BOS to LAL/);
  assert.match(publicItems[0].summary, /BOS 2027 round 1 pick from BOS to LAL/);
  assert.equal(pendingPick.data.assets[0].originalTeam, "BOS");
  assert.ok(!JSON.stringify(publicItems).includes("private"));
  assert.equal((await get("/admin/audit?team=BOS")).entries.length, 3);
  const release = await write("/players/" + outgoing.playerSlug + "/release", { fromTeam: outgoing.toTeam, reason: "Contract expired" });
  const listing = "/free-agents/" + release.data.id;
  const bid = await write(listing + "/bids", { expectedBidRound: 1, team: "LAL", salaryCost: 4 }, 201);
  const signing = await write(listing + "/award", { bidId: bid.data.id });
  const failed = await write("/trades/" + approved.data.id + "/revert", { reason: "Correct" }, 409);
  assert.equal(failed.error.code, "TRADE_DEPENDENCY");
  assert.equal(failed.error.details.auditId, release.auditId);
  const current = (await get("/players/" + outgoing.playerSlug)).player;
  assert.equal(current.team, "LAL");
  assert.equal(current.salaryCost, 4);
  await write("/audit/" + signing.auditId + "/undo");
  await checkFeed();
});

rehearsal("Reversal keeps its deadline exception but rechecks lineups and season", async ({ get, write, database }) => {
  database(db => db.exec("UPDATE SimSeason SET phase='REGULAR_SEASON' WHERE startYear=2026"));
  const swap = {
    participants: ["BOS", "LAL"].map(team => ({ team, signed: true })),
    assets: [{ playerSlug: "api-fixture-bos-1", fromTeam: "BOS", toTeam: "LAL" },
      { playerSlug: "api-fixture-lal-1", fromTeam: "LAL", toTeam: "BOS" }],
  };
  const trade = await write("/trades/approve", swap, 201);
  const revert = status => write("/trades/" + trade.data.id + "/revert", { reason: "Correct the swap" }, status);
  database(db => db.exec(`
    UPDATE SimSeason SET phase='PLAY_IN',tradeDeadlinePassed=1 WHERE startYear=2026;
    INSERT INTO Injury(playerId,seasonId,description,gamesOut,gamesRemaining)
      SELECT p.id,l.currentSeasonId,'Temporary',1,1 FROM Player p,LeagueSettings l
      WHERE p.slug LIKE 'api-fixture-bos-%' AND p.slug NOT IN ('api-fixture-bos-2','api-fixture-bos-3','api-fixture-bos-4','api-fixture-bos-5');
  `));
  assert.equal((await revert(409)).error.details.issues[0].code, "LINEUP_UNAVAILABLE");
  database(db => db.exec("DELETE FROM Injury; UPDATE LeagueSettings SET currentSeasonId=(SELECT id FROM SimSeason WHERE startYear=2027)"));
  await revert(409);
  database(db => db.exec("UPDATE LeagueSettings SET currentSeasonId=(SELECT id FROM SimSeason WHERE startYear=2026)"));
  await revert(200);
  assert.match((await get("/transactions")).transactions[0].summary, /Reversed.*Fixture BOS player 1 from LAL to BOS/);
  assert.equal((await get("/players/api-fixture-bos-1")).player.team, "BOS");
});

rehearsal("Prune only expired references and undo partial restores atomically", async ({ get, write, database, snapshots }) => {
  await write("/snapshots", { reason: "Invalid", actorNote: " " }, 400);
  assert.equal(existsSync(snapshots), false);
  await write("/snapshots", { reason: "Before edit" }, 201);
  const unrelated = join(snapshots, "a".repeat(32) + ".db");
  writeFileSync(unrelated, "other database");
  utimesSync(unrelated, 1, 1);
  const change = await write("/settings", { expectedSeasonYear: 2026, salaryCap: 47, confirmation: "CAPS", reason: "Trial" }, 200, "PATCH");
  assert.ok(existsSync(unrelated));
  const files = readdirSync(snapshots);
  const audit = await get("/admin/audit");
  database(db => db.exec(`CREATE TRIGGER fail_rollback BEFORE INSERT ON LeagueTransaction
    WHEN NEW.kind='ROLLBACK' BEGIN SELECT RAISE(ABORT,'fixture rollback error'); END`));
  const path = "/audit/" + change.auditId + "/undo";
  await write(path, {}, 500);
  assert.deepEqual(await get("/admin/audit"), audit);
  assert.equal((await get("/admin/settings")).salaryCap, 47);
  assert.deepEqual(readdirSync(snapshots), files);
  database(db => db.exec("DROP TRIGGER fail_rollback"));
  await write(path);
  assert.equal((await get("/admin/settings")).salaryCap, 45);
});

rehearsal("Reject swapped checkpoints with and without stored digests", async ({ request, write, database, snapshots, get }) => {
  const first = await write("/snapshots", { reason: "Before change" }, 201);
  await write("/popularity", { value: 71, reason: "After first" });
  const last = await write("/snapshots", { reason: "After change" }, 201);
  const point = id => database(db => db.prepare("SELECT snapshotFile,snapshotDigest FROM LeagueTransaction WHERE id=?").get(id));
  const saved = point(first.auditId);
  assert.match(saved.snapshotDigest, /^[a-f0-9]{64}$/);
  copyFileSync(join(snapshots, point(last.auditId).snapshotFile), join(snapshots, saved.snapshotFile));
  const path = "/snapshots/" + first.auditId;
  for (const legacy of [false, true]) {
    if (legacy) database(db => db.exec("UPDATE LeagueTransaction SET snapshotDigest=NULL"));
    assert.equal((await request("/admin" + path, { status: 409 })).value.error.code, "SNAPSHOT_INVALID");
    const failed = await write(path + "/rollback", { revision: last.auditId, confirmation: "ROLLBACK", reason: "Restore" }, 409);
    assert.equal(failed.error.code, "SNAPSHOT_INVALID");
    assert.equal((await get("/status")).popularity, 71);
  }
});

rehearsal("Reject a stale rollback and explain discarded edits in its audit", async ({ get, write }) => {
  const snap = await write("/snapshots", { reason: "Before edit" }, 201);
  const path = "/snapshots/" + snap.auditId;
  const preview = await get("/admin" + path);
  const edit = await write("/popularity", { value: 75, reason: "Another operator" });
  const body = { confirmation: "ROLLBACK", reason: "Restore" };
  await write(path + "/rollback", body, 400);
  const failed = await write(path + "/rollback", { ...body, revision: preview.revision }, 409);
  assert.equal(failed.error.code, "ROLLBACK_IMPACT_CHANGED");
  assert.equal((await get("/status")).popularity, 75);
  const latest = await get("/admin" + path);
  assert.equal(latest.revision, edit.auditId);
  await write(path + "/rollback", { ...body, revision: latest.revision });
  const entry = (await get("/admin/audit")).entries[0];
  assert.equal(entry.before.actions[0].id, edit.auditId);
  assert.equal(entry.before.actions[0].summary, "Another operator");
  assert.equal(entry.after.popularity, 50);
});

rehearsal("Team pages separate ownerless future rights from tradable holdings", async ({ database, get }) => {
  const rights = database(db => db.prepare(`
    SELECT d.id,t.abbreviation AS team,d.protectionNotes FROM DraftPick d JOIN Team t ON t.id=d.originalTeamId
    WHERE d.ownerTeamId IS NULL AND d.status='UNRESOLVED' AND d.draftYear>2028
  `).all());
  assert.ok(rights.length);
  for (const { id, team, protectionNotes } of rights) {
    const { picks, unassignedPicks } = await get("/teams/" + team);
    assert.ok(!picks.some(p => p.id === id));
    const pick = unassignedPicks.find(p => p.id === id);
    assert.equal(pick.originalTeam, team);
    assert.equal(pick.ownerTeam, null);
    assert.equal(pick.protectionNotes, protectionNotes);
  }
}, { synthetic: false });
