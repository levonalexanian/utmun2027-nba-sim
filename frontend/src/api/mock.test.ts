import { expect, it } from "vitest";
import { createClient } from "./create-client";
import { createFixtureTransport } from "./mock";
import type { Game, PlayerCard } from "./types";

const demo = createClient(createFixtureTransport("regular"));

it("filters recorded schedules before choosing a default day and paginates team history across days", async () => {
  const all = await demo.schedule({ team: "LAL" });
  expect(all.day).toBeNull();
  expect(new Set(all.games.map(({ day }) => day)).size).toBeGreaterThan(1);
  expect(all.games).toEqual([...all.games].sort((a, b) => a.day - b.day || a.id - b.id));
  expect(all.games.every(({ homeTeam, awayTeam }) => [homeTeam, awayTeam].includes("LAL"))).toBe(true);
  await expect(demo.schedule({ team: "LAL", limit: 1, offset: 1 })).resolves.toMatchObject({ games: [all.games[1]], nextOffset: 2 });

  const postseason = createClient(createFixtureTransport("playoffs"));
  const playIn = await postseason.schedule({ stage: "PLAY_IN" });
  expect(playIn.games.length).toBeGreaterThan(0);
  expect(playIn.day).toBeLessThan(214);
  expect(playIn.games.every(({ stage }) => stage === "PLAY_IN")).toBe(true);
  await expect(postseason.schedule({ stage: "PLAYOFFS" })).resolves.toMatchObject({
    day: 214, games: [expect.objectContaining({ homeTeam: "MIL", awayTeam: "LAC", homeScore: 112, awayScore: 99 })],
  });
});

it("matches display names and folded slugs and keeps the recorded catalog in live pagination order", async () => {
  for (const q of ["  Luka Dončić  ", "LUKA-DONCIC", "luka doncic"]) {
    await expect(demo.players({ q })).resolves.toMatchObject({ players: [expect.objectContaining({ slug: "luka-doncic" })] });
  }
  const cam = (await demo.players({ q: "cam-christie" })).players[0]!;
  expect(cam.slug).toBe("cameron-christie");
  expect(cam.activeSalaryCost).toBe(cam.salaryCost);
  const found = await demo.players({ q: "lonzo-ball", pool: "FREE_AGENT" });
  const profile = await demo.player("lonzo-ball");
  expect(found.players[0]).toEqual(profile.player);
  expect(profile.player.activeSalaryCost).toBeNull();
  expect((await demo.players()).players).toHaveLength(50);
  expect((await demo.players()).nextOffset).toBe(50);
  const all: PlayerCard[] = [];
  let offset: number | null = 0;
  do {
    const response = await demo.players({ limit: 100, offset });
    all.push(...response.players);
    offset = response.nextOffset;
  } while (offset !== null);
  expect(new Set(all.map(({ id }) => id)).size).toBe(all.length);
  expect(all.length).toBeGreaterThan(500);
  expect(all).toEqual([...all].sort((a, b) => {
    const asciiLower = (name: string) => name.replace(/[A-Z]/g, (letter) => letter.toLowerCase());
    const left = asciiLower(a.name);
    const right = asciiLower(b.name);
    return left < right ? -1 : left > right ? 1 : a.id - b.id;
  }));
  expect(all.every((card) => !Object.hasOwn(card, "rotationOrder"))).toBe(true);
});

it("follows the leader stat default and rejects invalid stats and pagination", async () => {
  const fixture = createFixtureTransport("regular");
  const api = createClient(fixture);
  const points = await api.leaders({ stat: "PTS" });
  expect(points.leaders.length).toBeGreaterThan(0);
  await expect(api.leaders()).resolves.toEqual(points);
  for (const stat of ["", "GOALS"]) {
    await expect(fixture("/leaders", { query: { stat } })).rejects.toMatchObject({
      status: 400, code: "INVALID_REQUEST", details: { field: "stat" },
    });
  }
  await expect(api.players({ limit: 101 })).rejects.toMatchObject({ status: 400, details: { field: "limit" } });
  await expect(api.schedule({ offset: -1 })).rejects.toMatchObject({ status: 400, details: { field: "offset" } });
});

it("refuses Office routes, authenticated requests, and writes even on recorded paths", async () => {
  const fixture = createFixtureTransport("regular");
  for (const options of [{ method: "POST" as const }, { token: "staff" }, { body: {} }]) {
    await expect(fixture("/status", options)).rejects.toMatchObject({ status: 405, code: "FIXTURE_READ_ONLY" });
  }
  await expect(fixture("/admin/overview")).rejects.toMatchObject({ status: 405 });
});

it("uses the corresponding opening prospect and rostered profile in each draft scene", async () => {
  const opening = createClient(createFixtureTransport("draft"));
  const clock = createClient(createFixtureTransport("on-the-clock"));
  const first = await opening.draft();
  const next = await clock.draft();
  expect(first.picks.find(({ id }) => id === first.onTheClock)).toMatchObject({ pickNumber: 1, playerName: null });
  expect(first.prospects[0]?.player).toMatchObject({ slug: "aj-dybantsa", team: null, prospect: true });
  expect((await opening.player("aj-dybantsa")).player.team).toBeNull();
  expect(next.picks.find(({ pickNumber }) => pickNumber === 1)).toMatchObject({
    ownerTeam: "WAS", playerName: "AJ Dybantsa", status: "USED",
  });
  expect(next.picks.find(({ id }) => id === next.onTheClock)?.pickNumber).toBe(2);
  expect(next.prospects.find(({ player }) => player.slug === "aj-dybantsa")).toBeUndefined();
  expect((await clock.player("aj-dybantsa")).player.team).toBe("WAS");
  await expect(opening.team("BOS")).rejects.toMatchObject({ status: 404 });
});

it("serves phase-specific standings and box scores for showcase game links", async () => {
  const postseason = createClient(createFixtureTransport("playoffs"));
  const board = await postseason.playoffs();
  expect((await postseason.standings()).conferences[0]?.teams[0]).toEqual(expect.objectContaining({
    wins: expect.any(Number), losses: expect.any(Number),
  }));
  const first = (await postseason.standings()).conferences[0]!.teams[0]!;
  expect(first.wins + first.losses).toBe(82);
  async function check(api: typeof demo, games: Game[]) {
    await Promise.all(games.map(async (game) => {
      const detail = await api.game(String(game.id));
      expect(detail.game).toEqual(game);
      if (game.revealed) {
        expect(detail.home.lines.length).toBeGreaterThan(0);
        expect(detail.home.totals?.points).toBe(game.homeScore);
        expect(detail.away.totals?.points).toBe(game.awayScore);
      }
    }));
  }
  await check(postseason, [...board.playIn, ...board.series.flatMap(({ games }) => games)]);
  for (let day = 1; day <= 8; day++) await check(demo, (await demo.schedule({ day })).games);
  expect((await demo.draft()).picks.find(({ pickNumber }) => pickNumber === 1)?.playerName).toBe("AJ Dybantsa");
  const boxes = await Promise.all((await demo.schedule({ day: 7 })).games.map(({ id }) => demo.game(String(id))));
  const injuries = boxes.flatMap(({ injuries }) => injuries);
  expect(injuries.length).toBeGreaterThan(0);
  expect(injuries.every(({ playerName }) => !!playerName)).toBe(true);
});

it("keeps transaction and popularity history consistent across the regular rehearsal", async () => {
  const { transactions } = await demo.transactions({ limit: 100 });
  expect(new Set(transactions.map(({ kind }) => kind)).size).toBeGreaterThan(2);
  const team = await demo.team("SEA");
  expect(team.transactions.length).toBeGreaterThan(0);
  expect(team.transactions).toEqual(transactions.filter(({ teams }) => teams.includes("SEA")).slice(0, 10));
  const popularity = await demo.popularity();
  expect(popularity.history).toEqual([expect.objectContaining({ previousValue: 50, newValue: 56 })]);
  expect(popularity.nextOffset).toBeNull();
});
