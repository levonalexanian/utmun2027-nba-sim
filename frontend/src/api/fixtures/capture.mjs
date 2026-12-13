import assert from "node:assert/strict";
import { mkdtemp, readFile, rename, rm, writeFile } from "node:fs/promises";
import { isDeepStrictEqual } from "node:util";
import { setTimeout as sleep } from "node:timers/promises";

import { leaderStats } from "../types.ts";

const [openingUrl, playoffUrl] = process.argv
  .slice(2)
  .map((value) => new URL(value));
const token = process.env.CAPTURE_ADMIN_TOKEN;
assert(
  token && openingUrl && playoffUrl,
  "Supply two scratch server origins and CAPTURE_ADMIN_TOKEN.",
);
assert.notEqual(openingUrl.origin, playoffUrl.origin);
for (const url of [openingUrl, playoffUrl])
  assert.equal(url.hostname, "127.0.0.1");

async function request(
  origin,
  path,
  body,
  method = body === undefined ? "GET" : "POST",
) {
  const headers = path.startsWith("/admin/")
    ? { Authorization: "Bearer " + token }
    : {};
  if (method !== "GET") headers["Content-Type"] = "application/json";
  for (let attempt = 0; attempt < 4; attempt++) {
    const response = await fetch(new URL("/api" + path, origin), {
      method,
      headers,
      redirect: "error",
      signal: AbortSignal.timeout(15_000),
      body: method === "GET" ? undefined : JSON.stringify(body ?? {}),
    });
    if (response.status === 429) {
      const header = response.headers.get("Retry-After");
      const wait = Number.isFinite(Number(header))
        ? Number(header) * 1000
        : Date.parse(header) - Date.now();
      await response.arrayBuffer();
      assert(
        Number.isFinite(wait) && wait <= 15_000,
        "Retry-After exceeds the capture budget.",
      );
      await sleep(Math.max(1000, wait));
      continue;
    }
    if (!response.ok)
      throw new Error(
        `${method} ${path}: ${response.status} ${await response.text()}`,
      );
    return response.json();
  }
  throw new Error(`Rate limit exceeded for ${method} ${path}`);
}

const read = (path) => request(openingUrl, path);
const admin = (path, body = {}, method = "POST") =>
  request(openingUrl, "/admin" + path, body, method);
const advance = (expectedPhase) =>
  admin("/phase/advance", {
    confirmation: "ADVANCE",
    expectedSeasonYear: 2026,
    expectedPhase,
  });
const slots = [
  { team: "SEA", round: 1, pickNumber: 16 },
  { team: "LVJ", round: 1, pickNumber: 24 },
  { team: "SEA", round: 2, pickNumber: 48 },
  { team: "LVJ", round: 2, pickNumber: 56 },
];
const teamsToProfile = ["BOS", "TOR", "LAL", "OKC", "SEA", "LVJ"];
const playersToProfile = [
  "jayson-tatum",
  "lebron-james",
  "luka-doncic",
  "nikola-jokic",
  "aj-dybantsa",
  "lonzo-ball",
];

async function paginate(get, path, key) {
  const items = [];
  let offset = 0;
  do {
    const page = await get(`${path}?limit=100&offset=${offset}`);
    items.push(...page[key]);
    if (page.nextOffset !== null) assert.equal(page.nextOffset, offset + 100);
    offset = page.nextOffset;
  } while (offset !== null);
  return items;
}

async function index(keys, load) {
  return Object.fromEntries(
    await Promise.all(keys.map(async (key) => [key, await load(key)])),
  );
}

function format(value, depth = 0) {
  if (value === null || typeof value !== "object" || depth > 3)
    return JSON.stringify(value);
  const array = Array.isArray(value);
  const [open, close] = array ? ["[", "]"] : ["{", "}"];
  const items = Object.entries(value).map(
    ([key, val]) =>
      "  ".repeat(depth + 1) +
      (array ? "" : JSON.stringify(key) + ": ") +
      format(val, depth + 1),
  );
  return items.length
    ? open + "\n" + items.join(",\n") + "\n" + "  ".repeat(depth) + close
    : open + close;
}

const playoffRead = (path) => request(playoffUrl, path);
const status = await playoffRead("/status");
assert.equal(status.seasonYear, 2026);
assert.equal(status.phase, "PLAYOFFS");
assert.equal(status.simDay, 214);
const playoffs = await playoffRead("/playoffs");
const finals = playoffs.series.find(({ round }) => round === "FINALS");
const latest = finals?.games
  .filter(({ revealed }) => revealed)
  .sort((a, b) => b.day - a.day)[0];
assert(
  latest &&
    latest.day === 214 &&
    latest.seasonYear === 2026 &&
    latest.status === "FINAL" &&
    latest.homeTeam === "MIL" &&
    latest.awayTeam === "LAC" &&
    latest.homeScore === 112 &&
    latest.awayScore === 99,
);
const current = await playoffRead("/schedule");
assert.equal(current.day, 214);
assert.deepEqual(current.games, [latest]);
const postseasonGames = [
  ...playoffs.playIn,
  ...playoffs.series.flatMap(({ games }) => games),
];
const postseason = {
  status,
  teams: await playoffRead("/teams"),
  standings: await playoffRead("/standings"),
  playoffs,
  schedule: await index(
    [...new Set(postseasonGames.map(({ day }) => day))],
    (day) => playoffRead("/schedule?day=" + day),
  ),
  gameDetails: await index(
    postseasonGames.map(({ id }) => id),
    (id) => playoffRead("/games/" + id),
  ),
};

assert.deepEqual(await read("/status"), {
  seasonYear: 2026,
  phase: "EXPANSION_DRAFT",
  simDay: 0,
  popularity: 50,
  tradeDeadlinePassed: false,
});
const opening = await read("/admin/expansion");
assert.equal(opening.protectionsLockedAt, null);
assert.equal(opening.firstTeam, null);
assert.equal(opening.completedAt, null);
assert.deepEqual(opening.picks, []);
assert(
  opening.protections.every(({ playerSlugs }) => playerSlugs.length === 0),
);
assert.deepEqual((await read("/admin/audit?limit=1")).entries, []);
const { teams } = await read("/teams");
const existing = teams.filter(({ isExpansion }) => !isExpansion);
for (const { abbreviation } of existing) {
  const { roster } = await read("/teams/" + abbreviation);
  await admin(
    "/expansion/protections/" + abbreviation,
    { playerSlugs: roster.slice(0, 8).map(({ slug }) => slug) },
    "PUT",
  );
}
await admin("/expansion/lock");
let expansion = (await admin("/expansion/coin-toss")).data;
const sources = existing.slice(0, 24);
for (const index of sources.keys()) {
  const source =
    expansion.firstTeam === "SEA" ? index + (index % 2 ? -1 : 1) : index;
  const { abbreviation } = sources[source];
  const expectedTeam = source % 2 === 0 ? "LVJ" : "SEA";
  assert.equal(expansion.onTheClock, expectedTeam);
  const { slug } = expansion.available.find(
    ({ team }) => team === abbreviation,
  );
  expansion = (
    await admin("/expansion/picks", {
      playerSlug: slug,
      team: expansion.onTheClock,
    })
  ).data;
}
await advance("EXPANSION_DRAFT");
await admin(
  "/settings",
  {
    expectedSeasonYear: 2026,
    rosterMax: 28,
    reason: "Opening draft rehearsal",
  },
  "PATCH",
);
let board = (await admin("/draft/order", { expansionPicks: slots }, "PUT"))
  .data;
async function select(first) {
  const pick = board.picks.find(({ id }) => id === board.onTheClock);
  if (pick.status === "UNRESOLVED") {
    await admin(
      `/draft/picks/${pick.id}`,
      {
        expectedStatus: "UNRESOLVED",
        ownerTeam: pick.ownerTeam ?? pick.originalTeam,
        status: "AVAILABLE",
        reason: "Opening draft rehearsal ruling",
      },
      "PATCH",
    );
  }
  const prospect = board.prospects[0];
  board = (
    await admin(`/draft/picks/${pick.id}/select`, {
      expectedOwnerTeam: pick.ownerTeam ?? pick.originalTeam,
      prospectId: prospect.id,
      moraleBoost: first,
    })
  ).data;
  return board.picks.find(({ id }) => id === pick.id);
}

const draft = {
  status: await read("/status"),
  teams: await read("/teams"),
  draft: await read("/draft"),
  player: await read("/players/aj-dybantsa"),
};
const selection = await select(true);
assert.equal(selection.playerSlug, draft.player.player.slug);
const selectedPlayer = await read("/players/aj-dybantsa");
assert.equal(selectedPlayer.bio.draftYear, selection.year);
assert.equal(selectedPlayer.bio.draftPickNumber, selection.pickNumber);
const openingDraft = {
  ...draft,
  firstPick: {
    selection,
    onTheClock: board.onTheClock,
    player: selectedPlayer,
  },
};
while (board.onTheClock !== null) await select(false);
await advance("DRAFT");
const { planVersion } = await admin("/simulate/preview", { mode: "WEEK" });
let job = await admin("/simulate", {
  mode: "WEEK",
  confirmed: true,
  planVersion,
});
const deadline = Date.now() + 120_000;
while (job.status === "RUNNING") {
  assert(
    Date.now() < deadline,
    `Job ${job.id} timed out after ${job.completedBatches} batches and ${job.completedGames} games.`,
  );
  await sleep(1000);
  job = await request(openingUrl, "/admin/simulate/" + job.id);
}
assert.equal(job.status, "COMPLETED", JSON.stringify(job));
await admin("/popularity", {
  value: 56,
  reason: "Opening week drew a larger audience.",
});

const schedule = await index([1, 2, 3, 4, 5, 6, 7, 8], (day) =>
  read("/schedule?day=" + day),
);
const teamProfiles = await index(teamsToProfile, (team) =>
  read("/teams/" + team),
);
const playerProfiles = await index(playersToProfile, (player) =>
  read("/players/" + player),
);
const regularIds = [
  ...new Set(
    [
      ...Object.values(schedule).flatMap(({ games }) => games),
      ...Object.values(teamProfiles).flatMap(({ recentGames }) => recentGames),
      ...Object.values(playerProfiles).flatMap(({ gameLog }) =>
        gameLog.map(({ game }) => game),
      ),
    ].map(({ id }) => id),
  ),
];
const regular = {
  status: await read("/status"),
  teams: await read("/teams"),
  standings: await read("/standings"),
  draft: await read("/draft"),
  playoffs: await read("/playoffs"),
  popularity: await read("/popularity"),
  freeAgents: await read("/free-agents"),
  teamProfiles,
  playerProfiles,
  schedule,
  leaders: await index(leaderStats, (stat) =>
    read("/leaders?limit=100&stat=" + stat),
  ),
  gameDetails: await index(regularIds, (id) => read("/games/" + id)),
  players: await paginate(read, "/players", "players"),
  transactions: await paginate(read, "/transactions", "transactions"),
};

for (const recording of [postseason, regular]) {
  for (const { games } of Object.values(recording.schedule)) {
    for (const game of games)
      assert.deepEqual(recording.gameDetails[game.id].game, game);
  }
}
assert.equal(regular.status.simDay, 7);
for (const stat of leaderStats)
  assert.equal(regular.leaders[stat].leaders.length, 100);

const files = { draft: openingDraft, regular, playoffs: postseason };
const previous = JSON.parse(
  await readFile(new URL("playoffs.json", import.meta.url), "utf8"),
);
if (isDeepStrictEqual(previous, postseason)) delete files.playoffs;
const directory = await mkdtemp(import.meta.dirname + "/.capture-");
try {
  for (const [name, data] of Object.entries(files)) {
    await writeFile(directory + "/" + name + ".json", format(data) + "\n");
  }
  for (const name of Object.keys(files)) {
    await rename(
      directory + "/" + name + ".json",
      new URL(name + ".json", import.meta.url),
    );
  }
} finally {
  await rm(directory, { recursive: true });
}
