import { expect, type Page } from "@playwright/test";
import type { ApiProblem, Audit, Game, GameDetail, Playoffs, Schedule, Settings, SimulationJob, Standings, TeamDetail, Trade, TradeAsset, Write } from "../src/api/types";
import { publicPoll } from "../src/ui/polling";
import { advance, button, confirm, exact, officeResponse, panel, publicRead, shot } from "./office";

export async function setRosterLimit(office: Page, limit: number, reason: string) {
  await office.goto("/office/settings");
  await office.getByLabel("Maximum roster size").fill(String(limit));
  await office.getByLabel("Reason", exact).fill(reason);
  await button(office, "Save league limits").click();
  const { data } = await officeResponse<Write<Settings>>(office, "/settings", () => confirm(office, "Save limits"), { method: "PATCH" });
  expect(data.rosterMax).toBe(limit);
  await office.reload();
  await expect(office.getByLabel("Maximum roster size")).toHaveValue(String(limit));
}

async function trade(office: Page, delegate: Page, scenario: "three-team" | "override" | "closed") {
  await office.goto("/office/trades");
  const teams = scenario === "three-team" ? ["BOS", "PHI", "TOR"] : ["BOS", "PHI"];
  const transfers = scenario === "three-team" ? [
    { fromTeam: "BOS", toTeam: "TOR", playerSlug: "baylor-scheierman", name: "Baylor Scheierman" },
    { fromTeam: "PHI", toTeam: "BOS", playerSlug: "adem-bona", name: "Adem Bona" },
    { fromTeam: "TOR", toTeam: "PHI", playerSlug: "jamal-shead", name: "Jamal Shead" },
  ] : scenario === "override"
    ? [{ fromTeam: "BOS", toTeam: "PHI", playerSlug: "neemias-queta", name: "Neemias Queta" }]
    : [
      { fromTeam: "BOS", toTeam: "PHI", playerSlug: "sam-hauser", name: "Sam Hauser" },
      { fromTeam: "PHI", toTeam: "BOS", playerSlug: "tyrese-maxey", name: "Tyrese Maxey" },
    ];
  if (teams.length === 3) {
    await button(office, "Add third team").click();
    await expect(button(office, "Add third team")).toHaveCount(0);
  }
  for (const [index, team] of teams.entries()) {
    await office.getByRole("combobox", { name: "Team " + (index + 1), ...exact }).selectOption(team);
  }
  for (const { fromTeam, toTeam, name } of transfers) {
    const column = panel(office, fromTeam);
    await column.getByRole("checkbox", { name: new RegExp("^" + name + " \\d cost$") }).check();
    if (teams.length === 3) await column.getByRole("combobox", { name: `Send ${name} to`, ...exact }).selectOption(toTeam);
  }
  const assets: TradeAsset[] = transfers.map(({ fromTeam, toTeam, playerSlug }) => ({ fromTeam, toTeam, playerSlug }));
  if (scenario === "three-team") {
    const url = "/teams/BOS";
    const before = await publicRead<TeamDetail>(delegate, url, "/api" + url);
    const pick = before.picks.find(({ year, round, originalTeam }) => year === 2027 && round === 1 && originalTeam === "BOS")!;
    expect(pick.status).toBe("AVAILABLE");
    const column = panel(office, "BOS");
    await column.getByText(/^Draft picks ·/).click();
    await column.getByRole("checkbox", { name: /2027 · Round 1.*BOS/ }).check();
    await column.getByRole("combobox", { name: "Send 2027 · Round 1 via BOS to", ...exact }).selectOption("PHI");
    assets.push({ fromTeam: "BOS", toTeam: "PHI", pickId: pick.id });
  }
  await expect(button(office, "Approve trade")).toBeDisabled();
  for (const team of teams) await panel(office, team).getByLabel(`JPD signature recorded for ${team}`, exact).check();
  if (scenario === "closed") {
    await expect(office.getByText("The trade deadline has passed. New trades are closed.", exact)).toBeVisible();
    await expect(office.getByText("The trade deadline has passed.", exact)).toBeVisible();
    await expect(button(office, "Approve trade")).toBeDisabled();
    await expect(button(office, "Override with reason")).toHaveCount(0);
    await expect(button(office, "Save as pending")).toBeDisabled();
    const response = await office.request.post("/api/admin/trades", {
      headers: { Authorization: "Bearer " + process.env.E2E_ADMIN_TOKEN },
      data: { participants: teams.map((team) => ({ team, signed: true })), assets },
    });
    expect(response.status()).toBe(409);
    const { error } = await response.json() as { error: ApiProblem };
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
    ? confirm(office, "Approve with override", undefined, ["Public override reason", reason])
    : confirm(office, "Approve trade"), { status: 201 });
  expect(data.status).toBe("APPROVED");
  expect(data.assets).toHaveLength(assets.length);
  expect(data.assets).toEqual(expect.arrayContaining(assets.map((asset) => expect.objectContaining(asset))));
  await expect(panel(office, "Cards to swap").getByRole("listitem")).toHaveCount(assets.length);
  await shot(office, override ? "03-trade-override" : "03-three-team-trade");
  for (const asset of assets) {
    const read = (team: string) => publicRead<TeamDetail>(delegate, "/teams/" + team, "/api/teams/" + team);
    const before = await read(asset.fromTeam);
    const after = await read(asset.toTeam);
    if (asset.playerSlug) {
      expect(before.roster.some(({ slug }) => slug === asset.playerSlug)).toBe(false);
      expect(after.roster.some(({ slug }) => slug === asset.playerSlug)).toBe(true);
      await expect(panel(delegate, "Roster").locator('a[href="/players/' + asset.playerSlug + '"]')).toBeVisible();
    } else {
      expect(before.picks.some(({ id }) => id === asset.pickId)).toBe(false);
      expect(after.picks.find(({ id }) => id === asset.pickId)?.ownerTeam).toBe(asset.toTeam);
    }
  }
  if (override) {
    await office.goto("/office/audit");
    await expect(office.getByRole("row").filter({ hasText: reason })).toBeVisible();
  }
}

const modes = {
  Day: false,
  Week: true,
  "To deadline": "FINISH",
  "To end of season": "FINISH",
  "Next game": false,
  "Finish series": true,
  "Finish round": true,
  "Finish playoffs": "FINISH",
} as const;
type Mode = keyof typeof modes;

export async function startSimulation(office: Page, mode: Mode) {
  await office.goto("/office/simulate");
  await button(office.getByRole("group", { name: "Simulation span" }), mode).click();
  await expect(office.getByText(/^(Simulates \d+ games?|Advances the calendar)/)).toBeVisible();
  const start = button(office, "Start simulation");
  await expect(start).toBeEnabled();
  const confirmation = modes[mode];
  return officeResponse<SimulationJob>(office, "/simulate", async () => {
    await start.click();
    if (confirmation) await confirm(office, "Simulate", typeof confirmation === "string" ? confirmation : undefined);
  }, { status: 202 });
}

export async function finishedJob(office: Page, mode: Mode, id: number) {
  let result: SimulationJob | undefined;
  await expect.poll(async () => {
    const response = await office.request.get(`/api/admin/simulate/${id}`, {
      headers: { Authorization: "Bearer " + process.env.E2E_ADMIN_TOKEN },
    });
    expect(response.status(), `Simulation ${mode} job ${id}`).toBe(200);
    result = await response.json() as SimulationJob;
    expect(result.id).toBe(id);
    return result.status;
  }, { message: `Simulation ${mode} job ${id} should finish`, timeout: 100_000 }).not.toBe("RUNNING");
  await expect(panel(office, "Simulation result")).toBeVisible();
  return result!;
}

export async function simulate(office: Page, mode: Mode, options: { games?: number } = {}) {
  const job = await startSimulation(office, mode);
  const result = await finishedJob(office, mode, job.id);
  expect(result.status, result.error?.message).toBe("COMPLETED");
  expect(result.completedGames).toBe(result.gameIds.length);
  if (options.games === undefined) expect(result.completedGames).toBeGreaterThan(0);
  else expect(result.completedGames).toBe(options.games);
  return result;
}

export async function release(office: Page, ids: number[]) {
  await button(office, "Reveal " + ids.length + (ids.length === 1 ? " game" : " games")).click();
  const { data } = await officeResponse<Write<{ revealedGameIds: number[] }>>(office, "/playoffs/reveal",
    () => confirm(office, "Reveal results"));
  expect([...data.revealedGameIds].sort((a, b) => a - b)).toEqual([...ids].sort((a, b) => a - b));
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
    await simulate(office, "To end of season", { games: 1312 });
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
  const detail = await publicRead<GameDetail>(delegate, "/games/" + id, "/api/games/" + id);
  const { game, home, away, injuries } = detail;
  if (revealed) {
    expect(game).toMatchObject({ status: "FINAL", revealed: true });
    expect(home.totals?.points).toBe(game.homeScore);
    expect(away.totals?.points).toBe(game.awayScore);
    await expect(delegate.getByRole("heading", { name: / box score$/ })).toHaveCount(2, { timeout: publicPoll + 10_000 });
    for (const box of [home, away]) {
      expect(box.lines.length).toBeGreaterThanOrEqual(5);
      const starter = box.lines.find(({ isStarter }) => isStarter)!;
      const row = panel(delegate, box.team + " box score").getByRole("row").filter({ hasText: starter.playerName });
      await expect(row.getByRole("cell").nth(1)).toHaveText(String(starter.points));
    }
  } else {
    expect(game).toMatchObject({ status: "SCHEDULED", revealed: false, homeScore: null, awayScore: null, overtimePeriods: 0 });
    expect([home.lines, away.lines, injuries]).toEqual([[], [], []]);
    expect(home.totals).toBeNull();
    expect(away.totals).toBeNull();
    await expect(delegate.getByText("Box scores appear after the league releases the final result.")).toBeVisible();
    await expect(delegate.getByRole("heading", { name: / box score$/ })).toHaveCount(0);
  }
  return detail;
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
  const { gameIds } = await simulate(office, "Finish round", { games: 6 });
  const [id] = gameIds;
  expect(id).toBeDefined();
  await verifyGame(delegate, id!, false);
  for (const [page, route] of [[delegate, "/playoffs"], [projector, "/screen/bracket"]] as const) {
    const hidden = await postseasonBoard(page, route);
    expect(hidden.playIn.every(({ homeScore, awayScore }) => homeScore === null && awayScore === null)).toBe(true);
    expect(hidden.playIn).toHaveLength(4);
    expect(hidden.series).toHaveLength(0);
  }
  await release(office, gameIds);
  await verifyGame(delegate, id!, true);
  expect((await postseasonBoard(delegate, "/playoffs")).playIn.filter(({ revealed }) => revealed)).toHaveLength(6);
  await shot(delegate, year + "-play-in-revealed");
}

async function snapshotAndRollback(office: Page, delegate: Page, projector: Page) {
  await office.goto("/office/audit");
  const reason = "Checkpoint before the semifinal session";
  const snapshot = panel(office, "Manual snapshot");
  await snapshot.getByLabel("Reason").fill(reason);
  const checkpoint = await officeResponse<Write<Audit>>(office, "/snapshots", () => button(snapshot, "Save snapshot").click(), { status: 201 });

  const { gameIds: [id] } = await simulate(office, "Next game", { games: 1 });
  const { game: hidden } = await verifyGame(delegate, id!, false);
  for (const [page, route] of [[delegate, "/playoffs"], [projector, "/screen/bracket"]] as const) {
    const board = await postseasonBoard(page, route);
    expect(board.series).toHaveLength(12);
    const semifinals = board.series.filter(({ round }) => round === "CONFERENCE_SEMIFINALS");
    expect(semifinals.map(({ slot }) => slot).sort()).toEqual(["E-SF1", "E-SF2", "W-SF1", "W-SF2"]);
    expect(semifinals.every(({ higherSeedWins, lowerSeedWins, winnerTeam }) =>
      higherSeedWins === 0 && lowerSeedWins === 0 && winnerTeam === null)).toBe(true);
    expect(semifinals.flatMap(({ games }) => games).find(({ id: gameId }) => gameId === id)).toEqual(hidden);
  }
  await shot(projector, "06-playoffs-result-held");
  await release(office, [id!]);
  const revealed = await verifyGame(delegate, id!, true);
  const matchup = projector.getByRole("article", { name: new RegExp("^(?=.*" + hidden.homeTeam + ")(?=.*" + hidden.awayTeam + ")") });
  const higherSeed = (await matchup.getAttribute("aria-label"))!.split(" versus ")[0];
  const { game: final } = revealed;
  const winner = final.homeScore! > final.awayScore! ? final.homeTeam : final.awayTeam;
  await expect(matchup.locator("strong")).toHaveText(winner === higherSeed ? ["1", "0"] : ["0", "1"]);
  await shot(projector, "07-playoffs-first-reveal");

  await office.goto("/office/audit");
  await button(office.getByRole("row").filter({ hasText: reason }), `Roll back to here · #${checkpoint.auditId}`).click();
  await expect(office.getByRole("dialog").getByText("Revealed postseason results.")).toBeVisible();
  await officeResponse(office, `/snapshots/${checkpoint.auditId}/rollback`, () => confirm(office, "Roll back", "ROLLBACK",
    ["Rollback reason", "Replay the first Conference playoff game"]));
  await expect(office.getByText("Snapshot restored.", exact)).toBeVisible();
  await delegate.reload();
  await verifyGame(delegate, id!, false);
  await expect(matchup.locator("strong")).toHaveText(["0", "0"]);
  await shot(office, "08-playoffs-rollback-audit");

  const replay = await simulate(office, "Next game", { games: 1 });
  expect(replay.gameIds).toEqual([id]);
  await release(office, [id!]);
  expect(await verifyGame(delegate, id!, true)).toEqual(revealed);
}

export async function postseason(office: Page, delegate: Page, projector: Page, year: number) {
  await playIn(office, delegate, projector, year);
  await advance(office, year, "Playoffs");
  if (year === 2026) {
    const firstRound = await simulate(office, "Finish round");
    await release(office, firstRound.gameIds);
    await snapshotAndRollback(office, delegate, projector);
  }

  const closing = await simulate(office, "Finish playoffs");
  const held = await postseasonBoard(delegate, "/playoffs");
  const firstRound = ["E-1-8", "E-2-7", "E-3-6", "E-4-5", "W-1-8", "W-2-7", "W-3-6", "W-4-5"];
  const semifinals = ["E-SF1", "E-SF2", "W-SF1", "W-SF2"];
  expect(held.series.map(({ slot }) => slot).sort()).toEqual(year === 2026 ? [...firstRound, ...semifinals].sort() : firstRound);
  const unreleased = held.series.filter(({ round }) => year !== 2026 || round !== "FIRST_ROUND");
  expect(unreleased).toHaveLength(year === 2026 ? 4 : 8);
  expect(unreleased.every(({ winnerTeam }) => winnerTeam === null)).toBe(true);
  const finalId = closing.gameIds.at(-1)!;
  const privateResponse = await office.request.get("/api/admin/playoffs", { headers: { Authorization: "Bearer " + process.env.E2E_ADMIN_TOKEN } });
  expect(privateResponse.status()).toBe(200);
  const { games } = await privateResponse.json() as { games: Game[] };
  const privateFinal = games.find(({ id }) => id === finalId)!;
  expect(privateFinal).toMatchObject({ status: "FINAL", revealed: false, homeScore: expect.any(Number), awayScore: expect.any(Number) });
  const day = "/api/schedule?stage=PLAYOFFS&day=" + privateFinal.day;
  const hiddenDay = await publicRead<Schedule>(delegate, "/schedule?day=" + privateFinal.day, day);
  expect(hiddenDay.games.some(({ id }) => id === finalId)).toBe(false);
  await projector.goto("/screen/bracket");
  await projector.bringToFront();
  await expect(projector.getByRole("article").first()).toBeVisible();
  await expect(projector.getByRole("article", { name: new RegExp(`^(?=.*${privateFinal.homeTeam})(?=.*${privateFinal.awayTeam})`) })).toHaveCount(0);
  await release(office, closing.gameIds);
  const revealedDay = await publicRead<Schedule>(delegate, "/schedule?day=" + privateFinal.day, day);
  expect(revealedDay.games.find(({ id }) => id === finalId)).toEqual({ ...privateFinal, revealed: true });
  const board = await postseasonBoard(delegate, "/playoffs");
  expect(board.series.map(({ slot }) => slot).sort()).toEqual([...firstRound, ...semifinals, "E-CF", "W-CF", "FINALS"].sort());
  for (const series of board.series) {
    expect(Math.max(series.higherSeedWins, series.lowerSeedWins)).toBe(4);
    expect(series.winnerTeam).toBeTruthy();
  }
  const final = board.series.find(({ round }) => round === "FINALS")!;
  const finalPanel = projector.getByRole("article", { name: final.higherSeedTeam + " versus " + final.lowerSeedTeam });
  const winningRow = finalPanel.locator(".series-team").filter({ has: projector.getByText(final.winnerTeam!, exact) });
  await expect(winningRow.getByLabel("Series winner")).toBeVisible();
  await shot(delegate, year + "-playoff-bracket");
  await shot(projector, year + "-championship-projector");
  await advance(office, year, "Complete");
}
