import { expect, it } from "vitest";
import { createClient } from "./create-client";
import { createFixtureTransport } from "./mock";
import regular from "./fixtures/regular.json";
import { leaderStats, type Game, type PlayerCard } from "./types";

const demo = createClient(createFixtureTransport("regular"));

it("filters recorded schedules before choosing a default day and paginates team history across days", async () => {
  const all = await demo.schedule({ team: "LAL" });
  expect(all.day).toBeNull();
  expect(new Set(all.games.map(({ day }) => day)).size).toBeGreaterThan(1);
  expect(all.games).toEqual(
    [...all.games].sort((a, b) => a.day - b.day || a.id - b.id),
  );
  expect(
    all.games.every(({ homeTeam, awayTeam }) =>
      [homeTeam, awayTeam].includes("LAL"),
    ),
  ).toBe(true);
  await expect(
    demo.schedule({ team: "LAL", limit: 1, offset: 1 }),
  ).resolves.toMatchObject({ games: [all.games[1]], nextOffset: 2 });

  const postseason = createClient(createFixtureTransport("playoffs"));
  const playIn = await postseason.schedule({ stage: "PLAY_IN" });
  expect(playIn.games.length).toBeGreaterThan(0);
  expect(playIn.day).toBeLessThan(214);
  expect(playIn.games.every(({ stage }) => stage === "PLAY_IN")).toBe(true);
  await expect(
    postseason.schedule({ stage: "PLAYOFFS" }),
  ).resolves.toMatchObject({
    day: 214,
    games: [
      expect.objectContaining({
        homeTeam: "MIL",
        awayTeam: "LAC",
        homeScore: 112,
        awayScore: 99,
      }),
    ],
  });
});

it("matches display names and folded slugs and keeps the recorded catalog in live pagination order", async () => {
  for (const q of ["  Luka Dončić  ", "LUKA-DONCIC", "luka doncic"]) {
    await expect(demo.players({ q })).resolves.toMatchObject({
      players: [expect.objectContaining({ slug: "luka-doncic" })],
    });
  }
  const [cam] = (await demo.players({ q: "cam-christie" })).players;
  if (!cam) throw new Error("Expected Cam Christie in the recorded catalog.");
  expect(cam.slug).toBe("cameron-christie");
  expect(cam.activeSalaryCost).toBe(cam.salaryCost);
  for (const [q, slug] of [
    ["herbert-jones", "herb-jones"],
    ["moritz-wagner", "moe-wagner"],
  ] as const) {
    await expect(demo.players({ q })).resolves.toMatchObject({
      players: [{ slug }],
    });
  }
  const found = await demo.players({ q: "lonzo-ball", pool: "FREE_AGENT" });
  const profile = await demo.player("lonzo-ball");
  expect(found.players[0]).toEqual({
    ...profile.player,
    birthDate: profile.bio.birthDate,
    heightInches: profile.bio.heightInches,
    weightLbs: profile.bio.weightLbs,
    draftYear: profile.bio.draftClassYear ?? profile.bio.draftYear,
  });
  expect(profile.player.activeSalaryCost).toBeNull();
  expect((await demo.players()).players).toHaveLength(50);
  expect((await demo.players()).nextOffset).toBe(50);
  const all: PlayerCard[] = [];
  let offset: number | null = 0;
  do {
    const response = await demo.players({ limit: 100, offset });
    if (response.nextOffset !== null) {
      expect(response.players.length).toBeGreaterThan(0);
      expect(response.nextOffset).toBe(offset + response.players.length);
      expect(response.nextOffset).toBeLessThan(regular.players.length);
    }
    all.push(...response.players);
    offset = response.nextOffset;
  } while (offset !== null);
  expect(new Set(all.map(({ id }) => id)).size).toBe(all.length);
  expect(all).toHaveLength(regular.players.length);
  expect(all.length).toBeGreaterThan(500);
  expect(all).toEqual(
    [...all].sort((a, b) => {
      const asciiLower = (name: string) =>
        name.replace(/[A-Z]/g, (letter) => letter.toLowerCase());
      const left = asciiLower(a.name);
      const right = asciiLower(b.name);
      return left < right ? -1 : left > right ? 1 : a.id - b.id;
    }),
  );
  expect(all.every((card) => !Object.hasOwn(card, "rotationOrder"))).toBe(true);
});

it("follows the leader stat default and rejects invalid stats and pagination", async () => {
  const fixture = createFixtureTransport("regular");
  const api = createClient(fixture);
  const points = await api.leaders({ stat: "PTS" });
  expect(points.leaders.length).toBeGreaterThan(0);
  await expect(api.leaders()).resolves.toEqual(points);
  await expect(fixture("/leaders", { query: { stat: "" } })).resolves.toEqual(
    points,
  );
  await expect(
    fixture("/leaders", { query: { stat: "GOALS" } }),
  ).rejects.toMatchObject({
    status: 400,
    code: "INVALID_REQUEST",
    details: { field: "stat" },
  });
  await expect(api.players({ limit: 101 })).rejects.toMatchObject({
    status: 400,
    details: { field: "limit" },
  });
  await expect(api.schedule({ offset: -1 })).rejects.toMatchObject({
    status: 400,
    details: { field: "offset" },
  });
});

it("refuses Office routes, authenticated requests, and writes even on recorded paths", async () => {
  const fixture = createFixtureTransport("regular");
  for (const options of [
    { method: "POST" as const },
    { token: "staff" },
    { body: {} },
  ]) {
    await expect(fixture("/status", options)).rejects.toMatchObject({
      status: 405,
      code: "FIXTURE_READ_ONLY",
    });
  }
  await expect(fixture("/admin/overview")).rejects.toMatchObject({
    status: 405,
  });
});

it("validates the league and team responses in each recording", async () => {
  for (const phase of [
    "draft",
    "on-the-clock",
    "regular",
    "playoffs",
  ] as const) {
    const api = createClient(createFixtureTransport(phase));
    expect((await api.status()).seasonYear).toBe(2026);
    expect(await api.teams()).toHaveLength(32);
  }
  expect((await demo.standings()).seasonYear).toBe(2026);
  expect((await demo.playoffs()).seasonYear).toBe(2026);
});

it("uses the corresponding opening prospect and rostered profile in each draft scene", async () => {
  const opening = createClient(createFixtureTransport("draft"));
  const clock = createClient(createFixtureTransport("on-the-clock"));
  const first = await opening.draft();
  const next = await clock.draft();
  expect(first.picks.find(({ id }) => id === first.onTheClock)).toMatchObject({
    pickNumber: 1,
    playerName: null,
  });
  expect(first.prospects[0]?.player).toMatchObject({
    slug: "aj-dybantsa",
    team: null,
    prospect: true,
  });
  expect(first.prospects).toHaveLength(64);
  for (const { player } of first.prospects)
    expect(player).toMatchObject({
      openingSalaryCost: 1,
      activeSalaryCost: null,
    });
  expect((await opening.player("aj-dybantsa")).player).toMatchObject({
    team: null,
    openingSalaryCost: 1,
    activeSalaryCost: null,
  });
  expect(next.picks.find(({ pickNumber }) => pickNumber === 1)).toMatchObject({
    ownerTeam: "WAS",
    playerName: "AJ Dybantsa",
    status: "USED",
  });
  expect(next.picks.find(({ id }) => id === next.onTheClock)?.pickNumber).toBe(
    2,
  );
  expect(
    next.prospects.find(({ player }) => player.slug === "aj-dybantsa"),
  ).toBeUndefined();
  expect(await clock.player("aj-dybantsa")).toMatchObject({
    player: { team: "WAS", openingSalaryCost: 1, activeSalaryCost: 1 },
    bio: { draftYear: 2026, draftPickNumber: 1 },
  });
  await expect(opening.team("BOS")).rejects.toMatchObject({ status: 404 });
});

it("serves phase-specific standings and box scores for showcase game links", async () => {
  const postseason = createClient(createFixtureTransport("playoffs"));
  const board = await postseason.playoffs();
  const first = (await postseason.standings()).conferences[0]?.teams[0];
  if (!first)
    throw new Error(
      "The postseason fixture needs at least one team in the standings.",
    );
  expect(first.wins).toBeTypeOf("number");
  expect(first.losses).toBeTypeOf("number");
  expect(first.wins + first.losses).toBe(82);
  async function check(api: typeof demo, games: Game[]) {
    expect(games.length).toBeGreaterThan(0);
    await Promise.all(
      games.map(async (game) => {
        const detail = await api.game(String(game.id));
        expect(detail.game).toEqual(game);
        if (game.revealed) {
          if (game.homeScore === null || game.awayScore === null)
            throw new Error("Expected a recorded final score.");
          expect(detail.home.lines.length).toBeGreaterThan(0);
          expect(detail.home.totals?.points).toBe(game.homeScore);
          expect(detail.away.totals?.points).toBe(game.awayScore);
          expect(detail.home.totals?.plusMinus).toBe(
            game.homeScore - game.awayScore,
          );
          expect(detail.away.totals?.plusMinus).toBe(
            game.awayScore - game.homeScore,
          );
        } else {
          expect(game).toMatchObject({
            status: "SCHEDULED",
            homeScore: null,
            awayScore: null,
            overtimePeriods: 0,
          });
          expect(detail).toMatchObject({
            home: { lines: [], totals: null },
            away: { lines: [], totals: null },
            injuries: [],
          });
        }
      }),
    );
  }
  const bracket = [
    ...board.playIn,
    ...board.series.flatMap(({ games }) => games),
  ];
  for (const day of new Set(bracket.map(({ day }) => day))) {
    const { games } = await postseason.schedule({ day });
    const byId = (a: Game, b: Game) => a.id - b.id;
    expect(games.sort(byId)).toEqual(
      bracket.filter((game) => game.day === day).sort(byId),
    );
    await check(postseason, games);
  }
  expect(
    (await demo.schedule({ day: 8 })).games.some(({ revealed }) => !revealed),
  ).toBe(true);
  for (let day = 1; day <= 8; day++)
    await check(demo, (await demo.schedule({ day })).games);
  expect(
    (await demo.draft()).picks.find(({ pickNumber }) => pickNumber === 1)
      ?.playerName,
  ).toBe("AJ Dybantsa");
  const boxes = await Promise.all(
    (await demo.schedule({ day: 7 })).games.map(({ id }) =>
      demo.game(String(id)),
    ),
  );
  const injuries = boxes.flatMap(({ injuries }) => injuries);
  expect(injuries.length).toBeGreaterThan(0);
  expect(injuries.every(({ playerName }) => !!playerName)).toBe(true);
});

it("keeps transaction and popularity history consistent across the regular rehearsal", async () => {
  const page = await demo.transactions({ limit: 100 });
  expect(page.nextOffset).toBe(100);
  const rest = await demo.transactions({ offset: 100 });
  expect(rest.nextOffset).toBeNull();
  const transactions = [...page.transactions, ...rest.transactions];
  for (const { game, home, away, injuries } of Object.values(
    regular.gameDetails,
  )) {
    for (const { playerSlug } of injuries) {
      const box = [home, away].find(({ lines }) =>
        lines.some((line) => line.playerSlug === playerSlug),
      );
      expect(transactions).toContainEqual(
        expect.objectContaining({
          kind: "INJURY_EDIT",
          playerSlug,
          simDay: game.day,
          teams: [box?.team],
        }),
      );
    }
  }
  for (const abbr of Object.keys(regular.teamProfiles)) {
    const team = await demo.team(abbr);
    expect(team.transactions).toEqual(
      transactions.filter(({ teams }) => teams.includes(abbr)).slice(0, 10),
    );
  }
  expect(new Set(transactions.map(({ kind }) => kind)).size).toBeGreaterThan(2);
  const team = await demo.team("SEA");
  expect(team.transactions.length).toBeGreaterThan(0);
  expect(team.transactions).toEqual(
    transactions.filter(({ teams }) => teams.includes("SEA")).slice(0, 10),
  );
  const popularity = await demo.popularity();
  expect(popularity.history).toEqual([
    expect.objectContaining({ previousValue: 50, newValue: 56 }),
  ]);
  expect(popularity.nextOffset).toBeNull();
});

it("serves complete rankings and distinguishes opening costs from active contracts", async () => {
  expect(Object.keys(regular.leaders).sort()).toEqual([...leaderStats].sort());
  for (const stat of leaderStats) {
    const full = await demo.leaders({ stat, limit: 100 });
    expect(full.leaders).toHaveLength(100);
    for (const limit of [5, undefined, 25]) {
      expect((await demo.leaders({ stat, limit })).leaders).toEqual(
        full.leaders.slice(0, limit ?? 20),
      );
    }
  }
  const agents = await demo.freeAgents();
  expect(agents.seasonYear).toBe(2026);
  expect(
    agents.freeAgents.find(({ player }) => player.slug === "lonzo-ball")
      ?.player,
  ).toMatchObject({ openingSalaryCost: 2, activeSalaryCost: null });
  expect((await demo.player("jayson-tatum")).player).toMatchObject({
    openingSalaryCost: 4,
    activeSalaryCost: 4,
  });
  for (const slug of Object.keys(regular.playerProfiles))
    await demo.player(slug);
});

it("rejects invalid filters and out-of-recording years and matches entire routes", async () => {
  const read = createFixtureTransport("regular");
  for (const [route, field, value] of [
    ["/schedule", "stage", "PRE"],
    ["/transactions", "kind", "WRONG"],
    ["/players", "pool", "NBA"],
    ["/players", "position", "G"],
    ["/players", "q", "é".repeat(41)],
    ["/players", "q", "a\0b"],
    ["/schedule", "team", "bos"],
    ["/draft", "year", "2025"],
    ["/status", "extra", "1"],
  ] as const)
    await expect(
      read(route, { query: { [field]: value } }),
    ).rejects.toMatchObject({ status: 400, details: { field } });
  for (const route of ["/players", "/schedule", "/transactions"]) {
    await expect(read(route, { query: { team: "ZZZ" } })).rejects.toMatchObject(
      { status: 404 },
    );
  }
  for (const route of ["/teams/BOS/x", "/players/lonzo-ball/x", "/games/1/x"])
    await expect(read(route)).rejects.toMatchObject({ status: 404 });
  for (const route of ["/teams/lal", "/players/not%20valid", "/games/0"])
    await expect(read(route)).rejects.toMatchObject({ status: 400 });
  expect(await demo.game("0001")).toEqual(await demo.game("1"));
  expect(await read("/draft", { query: { year: "2026" } })).toEqual(
    await demo.draft(),
  );
  await expect(read("/draft", { query: { year: 2027 } })).rejects.toMatchObject(
    { status: 404 },
  );
  await expect(
    read("/draft", { query: { year: 2026, season: 2026 } }),
  ).rejects.toMatchObject({ status: 400 });
});

it("pages newest popularity changes first in chronological order within each page", async () => {
  const original = regular.popularity.history;
  const [first] = original;
  if (!first) throw new Error("Expected a recorded popularity change.");
  const history = [1, 2, 3].map((id) => ({ ...first, id }));
  regular.popularity.history = history;
  try {
    expect(await demo.popularity(undefined, { limit: 2 })).toEqual({
      value: 56,
      history: history.slice(1),
      nextOffset: 2,
    });
    expect(await demo.popularity(undefined, { limit: 2, offset: 2 })).toEqual({
      value: 56,
      history: history.slice(0, 1),
      nextOffset: null,
    });
  } finally {
    regular.popularity.history = original;
  }
});
