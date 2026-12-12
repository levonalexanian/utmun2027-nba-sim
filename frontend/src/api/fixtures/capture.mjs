import assert from "node:assert/strict";
import { writeFile } from "node:fs/promises";
import { setTimeout as sleep } from "node:timers/promises";

const [openingUrl, playoffUrl] = process.argv.slice(2).map((value) => new URL(value));
const token = process.env.CAPTURE_ADMIN_TOKEN;
assert(token && openingUrl && playoffUrl, "Supply two scratch server origins and CAPTURE_ADMIN_TOKEN.");
for (const url of [openingUrl, playoffUrl]) assert.equal(url.hostname, "127.0.0.1");

async function request(origin, path, body, method = body === undefined ? "GET" : "POST") {
  const headers = path.startsWith("/admin/") ? { Authorization: "Bearer " + token } : {};
  if (method !== "GET") headers["Content-Type"] = "application/json";
  for (let attempt = 0; attempt < 4; attempt++) {
    const response = await fetch(new URL("/api" + path, origin), {
      method, headers, body: method === "GET" ? undefined : JSON.stringify(body ?? {}),
    });
    if (response.status === 429) {
      const wait = Number(response.headers.get("Retry-After"));
      await response.arrayBuffer();
      await sleep(1000 * Math.max(1, wait));
      continue;
    }
    if (!response.ok) throw new Error(`${method} ${path}: ${response.status} ${await response.text()}`);
    return response.json();
  }
  throw new Error(`Rate limit exceeded for ${method} ${path}`);
}

const read = (path) => request(openingUrl, path);
const admin = (path, body = {}, method = "POST") => request(openingUrl, "/admin" + path, body, method);
const advance = (expectedPhase) => admin("/phase/advance", { confirmation: "ADVANCE", expectedSeasonYear: 2026, expectedPhase });
const slots = [
  { team: "SEA", round: 1, pickNumber: 16 }, { team: "LVJ", round: 1, pickNumber: 24 },
  { team: "SEA", round: 2, pickNumber: 48 }, { team: "LVJ", round: 2, pickNumber: 56 },
];
const stats = ["PTS", "REB", "AST", "STL", "BLK", "TOV", "MIN", "FG_PCT", "THREE_PCT", "FT_PCT"];
const teamsToProfile = ["BOS", "TOR", "LAL", "OKC", "SEA", "LVJ"];
const playersToProfile = ["jayson-tatum", "lebron-james", "luka-doncic", "nikola-jokic", "aj-dybantsa", "lonzo-ball"];

async function paginate(get, path, key) {
  const items = [];
  let offset = 0;
  do {
    const page = await get(`${path}?limit=100&offset=${offset}`);
    items.push(...page[key]);
    offset = page.nextOffset;
  } while (offset !== null);
  return items;
}

async function index(keys, load) {
  return Object.fromEntries(await Promise.all(keys.map(async (key) => [key, await load(key)])));
}

function format(value, depth = 0) {
  if (value === null || typeof value !== "object" || depth > 3) return JSON.stringify(value);
  const array = Array.isArray(value);
  const [open, close] = array ? ["[", "]"] : ["{", "}"];
  const items = Object.entries(value).map(([key, val]) =>
    "  ".repeat(depth + 1) + (array ? "" : JSON.stringify(key) + ": ") + format(val, depth + 1));
  return items.length ? open + "\n" + items.join(",\n") + "\n" + "  ".repeat(depth) + close : open + close;
}

async function save(name, recording) {
  await writeFile(new URL(name + ".json", import.meta.url), format(recording) + "\n");
}

assert.deepEqual(await read("/status"), {
  seasonYear: 2026, phase: "EXPANSION_DRAFT", simDay: 0, popularity: 50, tradeDeadlinePassed: false,
});
const { teams } = await read("/teams");
const existing = teams.filter(({ isExpansion }) => !isExpansion);
for (const { abbreviation } of existing) {
  const { roster } = await read("/teams/" + abbreviation);
  await admin("/expansion/protections/" + abbreviation, { playerSlugs: roster.slice(0, 8).map(({ slug }) => slug) }, "PUT");
}
await admin("/expansion/lock");
let expansion = (await admin("/expansion/coin-toss")).data;
for (const { abbreviation } of existing.slice(0, 24)) {
  const { slug } = expansion.available.find(({ team }) => team === abbreviation);
  expansion = (await admin("/expansion/picks", { playerSlug: slug, team: expansion.onTheClock })).data;
}
await advance("EXPANSION_DRAFT");
await admin("/settings", { expectedSeasonYear: 2026, rosterMax: 28, reason: "Opening draft rehearsal" }, "PATCH");
let board = (await admin("/draft/order", { expansionPicks: slots }, "PUT")).data;
async function select(first) {
  const pick = board.picks.find(({ id }) => id === board.onTheClock);
  if (pick.status === "UNRESOLVED") {
    await admin(`/draft/picks/${pick.id}`, {
      expectedStatus: "UNRESOLVED", ownerTeam: pick.ownerTeam ?? pick.originalTeam, status: "AVAILABLE", reason: "Opening draft rehearsal ruling",
    }, "PATCH");
  }
  const prospect = board.prospects[0];
  board = (await admin(`/draft/picks/${pick.id}/select`, { expectedOwnerTeam: pick.ownerTeam ?? pick.originalTeam, prospectId: prospect.id, moraleBoost: first })).data;
  return board.picks.find(({ id }) => id === pick.id);
}

const draft = {
  status: await read("/status"), teams: await read("/teams"), draft: await read("/draft"),
  player: await read("/players/aj-dybantsa"),
};
const selection = await select(true);
assert.equal(selection.playerSlug, draft.player.player.slug);
await save("draft", {
  ...draft,
  firstPick: { selection, onTheClock: board.onTheClock, player: await read("/players/aj-dybantsa") },
});
while (board.onTheClock !== null) await select(false);
await advance("DRAFT");
const { planVersion } = await admin("/simulate/preview", { mode: "WEEK" });
let job = await admin("/simulate", { mode: "WEEK", confirmed: true, planVersion });
while (job.status === "RUNNING") {
  await sleep(30);
  job = await request(openingUrl, "/admin/simulate/" + job.id);
}
assert.equal(job.status, "COMPLETED", JSON.stringify(job));
await admin("/popularity", { value: 56, reason: "Opening week drew a larger audience." });

const schedule = await index([1, 2, 3, 4, 5, 6, 7, 8], (day) => read("/schedule?day=" + day));
const teamProfiles = await index(teamsToProfile, (team) => read("/teams/" + team));
const playerProfiles = await index(playersToProfile, (player) => read("/players/" + player));
const regularIds = [...new Set([
  ...Object.values(schedule).flatMap(({ games }) => games),
  ...Object.values(teamProfiles).flatMap(({ recentGames }) => recentGames),
  ...Object.values(playerProfiles).flatMap(({ gameLog }) => gameLog.map(({ game }) => game)),
].map(({ id }) => id))];
await save("regular", {
  status: await read("/status"), teams: await read("/teams"), standings: await read("/standings"),
  draft: await read("/draft"), playoffs: await read("/playoffs"), popularity: await read("/popularity"),
  freeAgents: await read("/free-agents"), teamProfiles, playerProfiles, schedule,
  leaders: await index(stats, (stat) => read("/leaders?stat=" + stat)),
  gameDetails: await index(regularIds, (id) => read("/games/" + id)),
  players: await paginate(read, "/players", "players"),
  transactions: await paginate(read, "/transactions", "transactions"),
});

const playoffRead = (path) => request(playoffUrl, path);
const playoffs = await playoffRead("/playoffs");
const finals = playoffs.series.find(({ round }) => round === "FINALS");
assert(finals?.games.some(({ homeTeam, awayTeam, homeScore, awayScore }) =>
  homeTeam === "MIL" && awayTeam === "LAC" && homeScore === 112 && awayScore === 99));
const postseasonGames = [...playoffs.playIn, ...playoffs.series.flatMap(({ games }) => games)];
await save("playoffs", {
  status: await playoffRead("/status"), teams: await playoffRead("/teams"), standings: await playoffRead("/standings"),
  playoffs, schedule: await index([...new Set(postseasonGames.map(({ day }) => day))], (day) => playoffRead("/schedule?day=" + day)),
  gameDetails: await index(postseasonGames.map(({ id }) => id), (id) => playoffRead("/games/" + id)),
});
