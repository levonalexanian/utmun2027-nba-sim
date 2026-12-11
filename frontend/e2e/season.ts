import { expect, type Page } from "@playwright/test";
import type { ApiProblem, GameDetail, Playoffs, SimulationJob, Standings, Trade, Write } from "../src/api/types";
import { advance, button, confirm, exact, officeResponse, panel, publicRead, shot } from "./office";

export async function setRosterLimit(office: Page, limit: number, reason: string) {
  await office.goto("/office/settings");
  await office.getByLabel("Maximum roster size").fill(String(limit));
  await office.getByLabel("Reason", exact).fill(reason);
  await button(office, "Save league limits").click();
  await officeResponse(office, "/settings", () => confirm(office, "Save limits"), { method: "PATCH" });
}

async function trade(office: Page, delegate: Page, scenario: "three-team" | "override" | "closed") {
  await office.goto("/office/trades");
  const teams = scenario === "three-team" ? ["BOS", "PHI", "TOR"] : ["BOS", "PHI"];
  const senders = scenario === "override" ? [teams[0]!] : teams;
  if (teams.length === 3) {
    await button(office, "Add third team").click();
    await expect(button(office, "Add third team")).toHaveCount(0);
  }
  for (const [index, team] of teams.entries()) {
    await office.getByRole("combobox", { name: "Team " + (index + 1), ...exact }).selectOption(team);
  }
  for (const [index, team] of senders.entries()) {
    const column = panel(office, team);
    const player = column.getByRole("checkbox", { name: / 1 cost$/ }).first();
    await player.check();
    if (teams.length === 3) await column.getByRole("combobox", { name: /^Send .* to$/ }).selectOption(teams[(index + 1) % teams.length]!);
  }
  await expect(button(office, "Approve trade")).toBeDisabled();
  for (const team of teams) await panel(office, team).getByLabel("JPD signature recorded").check();
  if (scenario === "closed") {
    await expect(office.getByText("The trade deadline has passed. New trades are closed.", exact)).toBeVisible();
    await expect(office.getByText("The trade deadline has passed.", exact)).toBeVisible();
    await expect(button(office, "Approve trade")).toBeDisabled();
    await expect(button(office, "Override with reason")).toHaveCount(0);
    const { error } = await officeResponse<{ error: ApiProblem }>(office, "/trades",
      () => button(office, "Save as pending").click(), { status: 409 });
    expect(error).toMatchObject({ code: "TRADE_INVALID", message: "The trade deadline has passed." });
    await shot(office, "05-trade-deadline");
    return;
  }
  const override = scenario === "override";
  const reason = "Dais approved a temporary roster exception";
  if (override) {
    await expect(office.getByText(/^PHI would have \d+ players, outside the 12–15 range\./)).toBeVisible();
  } else {
    await expect(office.getByText("✓ League checks passed", exact)).toBeVisible();
  }
  await button(office, override ? "Override with reason" : "Approve trade").click();
  const { data } = await officeResponse<Write<Trade>>(office, "/trades/approve", () => override
    ? confirm(office, "Approve with override", undefined, ["Override reason", reason])
    : confirm(office, "Approve trade"));
  expect(data.status).toBe("APPROVED");
  expect(data.assets.map(({ fromTeam, toTeam }) => [fromTeam, toTeam])).toEqual(
    expect.arrayContaining(senders.map((team, index) => [team, teams[(index + 1) % teams.length]])));
  await expect(panel(office, "Cards to swap").getByRole("listitem")).toHaveCount(senders.length);
  await shot(office, override ? "03-trade-override" : "03-three-team-trade");
  for (const asset of data.assets) {
    await delegate.goto("/teams/" + asset.toTeam);
    await expect(panel(delegate, "Roster").locator('a[href="/players/' + asset.playerSlug + '"]')).toBeVisible();
  }
  if (override) {
    await office.goto("/office/audit");
    await expect(office.getByRole("row").filter({ hasText: reason })).toBeVisible();
  }
}

async function simulate(office: Page, mode: string, options: { phrase?: string; games?: number } = {}) {
  await office.goto("/office/simulate");
  await button(office.getByRole("group", { name: "Simulation span" }), mode).click();
  await expect(office.getByText(/^Simulates \d+ games?/)).toBeVisible();
  const start = button(office, "Start simulation");
  const [job, final] = await Promise.all([
    officeResponse<SimulationJob>(office, "/simulate", async () => {
      await start.click();
      if (mode !== "Next game") await confirm(office, "Simulate", options.phrase);
    }),
    office.waitForResponse(async (response) => {
      if (!/^\/api\/admin\/simulate\/\d+$/.test(new URL(response.url()).pathname) || !response.ok()) return false;
      const data = await response.json() as SimulationJob;
      return data.status !== "RUNNING";
    }, { timeout: 100_000 }),
  ]);
  await expect(panel(office, "Simulation result")).toBeVisible();
  const result = await final.json() as SimulationJob;
  expect(result.id).toBe(job.id);
  expect(result.status, result.error?.message).toBe("COMPLETED");
  expect(result.completedGames).toBeGreaterThan(0);
  if (options.games !== undefined) expect(result.completedGames).toBe(options.games);
  return result;
}

async function release(office: Page, count: number) {
  await button(office, "Reveal " + count + (count === 1 ? " game" : " games")).click();
  const { data } = await officeResponse<Write<{ revealedGameIds: number[] }>>(office, "/playoffs/reveal",
    () => confirm(office, "Reveal results"));
  expect(data.revealedGameIds).toHaveLength(count);
}

export async function regularSeason(office: Page, delegate: Page, projector: Page, year: number) {
  await advance(office, year, "Regular season");
  if (year === 2026) {
    await trade(office, delegate, "three-team");
    await setRosterLimit(office, 15, "Apply the standard roster limit for the trade review");
    await trade(office, delegate, "override");
    await setRosterLimit(office, 28, "Restore the roster allowance for the conference");
  }
  const early = year === 2026 ? await simulate(office, "Week") : undefined;
  const closing = year === 2026 ? await simulate(office, "To deadline") :
    await simulate(office, "To end of season", { phrase: "FINISH", games: 1312 });
  expect((early?.completedGames ?? 0) + closing.completedGames).toBe(1312);
  if (year === 2026) await trade(office, delegate, "closed");
  const standings = await publicRead<Standings>(delegate, "/standings", "/api/standings");
  const rows = standings.conferences.flatMap(({ teams }) => teams);
  expect(rows).toHaveLength(32);
  for (const row of rows) expect(row.wins + row.losses).toBe(82);
  await expect(delegate.getByRole("table")).toHaveCount(2);
  await shot(delegate, year + "-regular-standings");
  await projector.goto("/screen/standings");
  await expect(projector.getByRole("table")).toHaveCount(2);
  await shot(projector, year + "-standings-projector");

  const id = closing.gameIds.at(-1)!;
  await verifyGame(delegate, id!, true);
  if (year === 2026) {
    await shot(delegate, "04-regular-box-score");
    await projector.goto("/screen/results");
    await expect(projector.getByRole("article").first()).toBeVisible();
    await shot(projector, "04-results-projector");
  }
}

async function verifyGame(delegate: Page, id: number, revealed: boolean) {
  const { game, home, away, injuries } = await publicRead<GameDetail>(delegate, "/games/" + id, "/api/games/" + id);
  if (revealed) {
    expect(game).toMatchObject({ status: "FINAL", revealed: true });
    expect(home.totals?.points).toBe(game.homeScore);
    expect(away.totals?.points).toBe(game.awayScore);
    await expect(delegate.getByRole("heading", { name: / box score$/ })).toHaveCount(2);
  } else {
    expect(game).toMatchObject({ status: "SCHEDULED", revealed: false, homeScore: null, awayScore: null, overtimePeriods: 0 });
    expect([home.lines, away.lines, injuries]).toEqual([[], [], []]);
    expect(home.totals).toBeNull();
    expect(away.totals).toBeNull();
    await expect(delegate.getByText("Box scores appear after the league releases the final result.")).toBeVisible();
    await expect(delegate.getByRole("heading", { name: / box score$/ })).toHaveCount(0);
  }
  return game;
}

async function postseasonBoard(page: Page, route: string) {
  const board = await publicRead<Playoffs>(page, route, "/api/playoffs");
  const games = [...board.playIn, ...board.series.flatMap(({ games }) => games)];
  for (const game of games.filter(({ revealed }) => !revealed)) {
    expect(game).toMatchObject({ status: "SCHEDULED", homeScore: null, awayScore: null, overtimePeriods: 0 });
  }
  return board;
}

async function playIn(office: Page, delegate: Page, projector: Page, year: number) {
  await advance(office, year, "Play in");
  const { gameIds: [id] } = await simulate(office, "Finish round", { games: 6 });
  expect(id).toBeDefined();
  await verifyGame(delegate, id!, false);
  for (const [page, route] of [[delegate, "/playoffs"], [projector, "/screen/bracket"]] as const) {
    const hidden = await postseasonBoard(page, route);
    expect(hidden.playIn.every(({ homeScore, awayScore }) => homeScore === null && awayScore === null)).toBe(true);
    expect(hidden.playIn).toHaveLength(4);
    expect(hidden.series).toHaveLength(0);
  }
  await release(office, 6);
  await verifyGame(delegate, id!, true);
  expect((await postseasonBoard(delegate, "/playoffs")).playIn.filter(({ revealed }) => revealed)).toHaveLength(6);
  await shot(delegate, year + "-play-in-revealed");
}

async function snapshotAndRollback(office: Page, delegate: Page, projector: Page) {
  await office.goto("/office/audit");
  const reason = "Checkpoint before the semifinal session";
  const snapshot = panel(office, "Manual snapshot");
  await snapshot.getByLabel("Reason").fill(reason);
  await officeResponse(office, "/snapshots", () => button(snapshot, "Save snapshot").click());

  const { gameIds: [id] } = await simulate(office, "Next game", { games: 1 });
  const hidden = await verifyGame(delegate, id!, false);
  for (const [page, route] of [[delegate, "/playoffs"], [projector, "/screen/bracket"]] as const) {
    const board = await postseasonBoard(page, route);
    expect(board.series).toHaveLength(12);
    expect(board.series.filter(({ round }) => round === "CONFERENCE_SEMIFINALS")
      .every(({ higherSeedWins, lowerSeedWins, winnerTeam }) =>
        higherSeedWins === 0 && lowerSeedWins === 0 && winnerTeam === null)).toBe(true);
  }
  await shot(projector, "06-playoffs-result-held");
  await release(office, 1);
  const revealed = await verifyGame(delegate, id!, true);
  const matchup = projector.getByRole("article", { name: new RegExp("^(?=.*" + hidden.homeTeam + ")(?=.*" + hidden.awayTeam + ")") });
  const higherSeed = (await matchup.getAttribute("aria-label"))!.split(" versus ")[0];
  const winner = revealed.homeScore! > revealed.awayScore! ? revealed.homeTeam : revealed.awayTeam;
  await expect(matchup.locator("strong")).toHaveText(winner === higherSeed ? ["1", "0"] : ["0", "1"]);
  await shot(projector, "07-playoffs-first-reveal");

  await office.goto("/office/audit");
  await button(office.getByRole("row").filter({ hasText: reason }), "Roll back to here").click();
  await expect(office.getByRole("dialog").getByText("Revealed postseason results.")).toBeVisible();
  await officeResponse(office, /^\/snapshots\/\d+\/rollback$/, () => confirm(office, "Roll back", "ROLLBACK",
    ["Rollback reason", "Replay the first Conference playoff game"]));
  await expect(office.getByText("Snapshot restored.", exact)).toBeVisible();
  await verifyGame(delegate, id!, false);
  await expect(matchup.locator("strong")).toHaveText(["0", "0"]);
  await shot(office, "08-playoffs-rollback-audit");

  const replay = await simulate(office, "Next game", { games: 1 });
  expect(replay.gameIds).toEqual([id]);
  await release(office, 1);
  expect(await verifyGame(delegate, id!, true)).toEqual(revealed);
}

export async function postseason(office: Page, delegate: Page, projector: Page, year: number) {
  await playIn(office, delegate, projector, year);
  await advance(office, year, "Playoffs");
  if (year === 2026) {
    const firstRound = await simulate(office, "Finish round");
    await release(office, firstRound.completedGames);
    await snapshotAndRollback(office, delegate, projector);
  }

  const closing = await simulate(office, "Finish playoffs", { phrase: "FINISH" });
  const held = await postseasonBoard(delegate, "/playoffs");
  expect(held.series).toHaveLength(year === 2026 ? 12 : 8);
  expect(held.series.filter(({ round }) => year !== 2026 || round !== "FIRST_ROUND")
    .every(({ winnerTeam }) => winnerTeam === null)).toBe(true);
  await release(office, closing.completedGames);
  const board = await postseasonBoard(delegate, "/playoffs");
  expect(board.series).toHaveLength(15);
  for (const series of board.series) {
    expect(Math.max(series.higherSeedWins, series.lowerSeedWins)).toBe(4);
    expect(series.winnerTeam).toBeTruthy();
  }
  const final = board.series.find(({ round }) => round === "FINALS")!;
  await projector.goto("/screen/bracket");
  await expect(projector.getByRole("article", { name: final.higherSeedTeam + " versus " + final.lowerSeedTeam }).locator("[aria-label='Series winner']")).toBeVisible();
  await shot(delegate, year + "-playoff-bracket");
  await shot(projector, year + "-championship-projector");
  await advance(office, year, "Complete");
}
