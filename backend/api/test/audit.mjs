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
  const limits = (values, status) => write("/settings", { confirmation: "CAPS", reason: "Test expansion", ...values }, status, "PATCH");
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
  await limits({ salaryCap: 11 });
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
  await write("/draft/picks/" + draft.onTheClock + "/select", { prospectId });
  assert.ok(await pool("ROSTER"));
  assert.equal(await pool("PROSPECT"), false);
  const { bio } = await profile();
  assert.equal(bio.draftYear, 2027);
  assert.equal(bio.draftPickNumber, 1);
  await write("/draft/picks/undo");
  assert.equal((await profile()).bio.draftYear, null);
  assert.equal((await profile()).bio.draftPickNumber, null);
  assert.ok(await pool("PROSPECT"));
  await write("/draft/picks/" + draft.onTheClock, { status: "FORFEITED", reason: "Pass" }, 200, "PATCH");
  database(db => db.exec(`
    UPDATE DraftPick SET status='FORFEITED' WHERE draftYear=2027;
    UPDATE DraftProspect SET draftYear=2028 WHERE draftYear=2027 AND scoutingRank=64;
  `));
  await write("/phase/advance", { expectedPhase: "DRAFT", confirmation: "ADVANCE" });
  assert.equal(await pool("PROSPECT"), false);
  assert.ok((await get("/draft?year=2027")).prospects.some(p => p.id === prospectId));
  await write("/free-agents", { playerSlug: draft.prospects.at(-1).player.slug }, 409);
  await write("/free-agents", { playerSlug: "api-fixture-prospect-2026-1" }, 201);
  const agent = (await write("/free-agents", { playerSlug: slug }, 201)).data;
  assert.ok(await pool("FREE_AGENT"));
  const bid = (await write("/free-agents/" + agent.id + "/bids", { team: "SEA", salaryCost: 1 }, 201)).data;
  await write("/free-agents/" + agent.id + "/award", { bidId: bid.id });
  assert.ok(await pool("ROSTER"));
  assert.equal(await pool("FREE_AGENT"), false);
  await write("/players/" + slug + "/release", { reason: "Reopen" });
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
