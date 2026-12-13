import assert from "node:assert/strict";
import { expect, type Page } from "@playwright/test";
import type {
  ApiProblem,
  Audit,
  Game,
  GameDetail,
  Playoffs,
  Schedule,
  Settings,
  SimulationJob,
  Standings,
  TeamDetail,
  Trade,
  TradeAsset,
  Write,
} from "../src/api/types";
import { isRecord } from "../src/api/transport";
import { publicPoll } from "../src/ui/polling";
import {
  advance,
  button,
  confirm,
  exact,
  officeGet,
  officeResponse,
  officeToken,
  panel,
  publicRead,
  shot,
} from "./office";

export async function setRosterLimit(
  office: Page,
  limit: number,
  reason: string,
) {
  await office.goto("/office/settings");
  await office.getByLabel("Maximum roster size").fill(String(limit));
  await office.getByLabel("Reason", exact).fill(reason);
  await button(office, "Save league limits").click();
  const { data } = await officeResponse<Write<Settings>>(
    office,
    "/settings",
    () => confirm(office, "Save limits"),
    { method: "PATCH" },
  );
  expect(data.rosterMax).toBe(limit);
  await office.reload();
  await expect(office.getByLabel("Maximum roster size")).toHaveValue(
    String(limit),
  );
}

async function trade(
  office: Page,
  delegate: Page,
  scenario: "three-team" | "override" | "closed",
) {
  await office.goto("/office/trades");
  const teams =
    scenario === "three-team" ? ["BOS", "PHI", "TOR"] : ["BOS", "PHI"];
  const transfers =
    scenario === "three-team"
      ? [
          {
            fromTeam: "BOS",
            toTeam: "TOR",
            playerSlug: "baylor-scheierman",
            name: "Baylor Scheierman",
          },
          {
            fromTeam: "PHI",
            toTeam: "BOS",
            playerSlug: "adem-bona",
            name: "Adem Bona",
          },
          {
            fromTeam: "TOR",
            toTeam: "PHI",
            playerSlug: "jamal-shead",
            name: "Jamal Shead",
          },
        ]
      : scenario === "override"
        ? [
            {
              fromTeam: "BOS",
              toTeam: "PHI",
              playerSlug: "neemias-queta",
              name: "Neemias Queta",
            },
          ]
        : [
            {
              fromTeam: "BOS",
              toTeam: "PHI",
              playerSlug: "sam-hauser",
              name: "Sam Hauser",
            },
            {
              fromTeam: "PHI",
              toTeam: "BOS",
              playerSlug: "tyrese-maxey",
              name: "Tyrese Maxey",
            },
          ];
  if (teams.length === 3) {
    await button(office, "Add third team").click();
    await expect(button(office, "Add third team")).toHaveCount(0);
  }
  for (const [index, team] of teams.entries()) {
    await office
      .getByRole("combobox", { name: "Team " + String(index + 1), ...exact })
      .selectOption(team);
  }
  for (const { fromTeam, toTeam, name } of transfers) {
    const column = panel(office, fromTeam);
    await column
      .getByRole("checkbox", { name: new RegExp("^" + name + " \\d cost$") })
      .check();
    if (teams.length === 3)
      await column
        .getByRole("combobox", { name: `Send ${name} to`, ...exact })
        .selectOption(toTeam);
  }
  const assets: TradeAsset[] = transfers.map(
    ({ fromTeam, toTeam, playerSlug }) => ({ fromTeam, toTeam, playerSlug }),
  );
  if (scenario === "three-team") {
    const url = "/teams/BOS";
    const before = await publicRead<TeamDetail>(delegate, url, "/api" + url);
    const pick = before.picks.find(
      ({ year, round, originalTeam }) =>
        year === 2027 && round === 1 && originalTeam === "BOS",
    );
    assert(
      pick,
      "Boston should control its 2027 first-round pick before the trade.",
    );
    expect(pick.status).toBe("AVAILABLE");
    const column = panel(office, "BOS");
    await column.getByText(/^Draft picks ·/).click();
    await column.getByRole("checkbox", { name: /2027 · Round 1.*BOS/ }).check();
    await column
      .getByRole("combobox", {
        name: "Send 2027 · Round 1 via BOS to",
        ...exact,
      })
      .selectOption("PHI");
    assets.push({ fromTeam: "BOS", toTeam: "PHI", pickId: pick.id });
  }
  await expect(button(office, "Approve trade")).toBeDisabled();
  for (const team of teams) {
    if (team === "TOR") {
      await expect(
        office.getByText("TOR has not signed.", exact),
      ).toBeVisible();
      await expect(
        office.getByRole("status").filter({ hasText: "Trade issues" }),
      ).toHaveText("Trade issues · TOR · TOR has not signed.");
      await expect(button(office, "Approve trade")).toBeDisabled();
      await expect(button(office, "Override with reason")).toHaveCount(0);
    }
    await panel(office, team)
      .getByLabel(`JPD signature recorded for ${team}`, exact)
      .check();
  }
  if (scenario === "closed") {
    await expect(
      office.getByText(
        "The trade deadline has passed. New trades are closed.",
        exact,
      ),
    ).toBeVisible();
    await expect(
      office.getByText("The trade deadline has passed.", exact),
    ).toBeVisible();
    await expect(button(office, "Approve trade")).toBeDisabled();
    await expect(button(office, "Override with reason")).toHaveCount(0);
    await expect(button(office, "Save as pending")).toBeDisabled();
    const response = await office.request.post("/api/admin/trades", {
      headers: { Authorization: "Bearer " + officeToken() },
      data: {
        participants: teams.map((team) => ({ team, signed: true })),
        assets,
      },
    });
    expect(response.status()).toBe(409);
    const { error } = (await response.json()) as { error: ApiProblem };
    expect(error).toMatchObject({
      code: "TRADE_INVALID",
      message: "The trade deadline has passed.",
    });
    await shot(office, "05-trade-deadline");
    return;
  }
  const override = scenario === "override";
  const reason = "Dais approved a temporary roster exception";
  if (override) {
    await expect(
      office.getByText(
        /^PHI would have \d+ players, outside the 12–15 range\./,
      ),
    ).toBeVisible();
  } else {
    await expect(
      office.getByText("✓ League checks passed", exact),
    ).toBeVisible();
  }
  await button(
    office,
    override ? "Override with reason" : "Approve trade",
  ).click();
  const { data } = await officeResponse<Write<Trade>>(
    office,
    "/trades/approve",
    () =>
      override
        ? confirm(office, "Approve with override", undefined, [
            "Public override reason",
            reason,
          ])
        : confirm(office, "Approve trade"),
    { status: 201 },
  );
  expect(data.status).toBe("APPROVED");
  expect(data.assets).toHaveLength(assets.length);
  expect(data.assets).toEqual(
    expect.arrayContaining(
      assets.map((asset) => expect.objectContaining(asset)),
    ),
  );
  await expect(
    panel(office, "Cards to swap").getByRole("listitem"),
  ).toHaveCount(assets.length);
  await shot(office, override ? "03-trade-override" : "03-three-team-trade");
  const details = new Map<string, TeamDetail>();
  for (const team of teams) {
    if (new URL(delegate.url()).pathname === "/teams/" + team)
      await delegate.reload();
    details.set(
      team,
      await publicRead<TeamDetail>(
        delegate,
        "/teams/" + team,
        "/api/teams/" + team,
      ),
    );
    for (const asset of assets.filter(({ toTeam }) => toTeam === team)) {
      if (asset.playerSlug)
        await expect(
          panel(delegate, "Roster").locator(
            'a[href="/players/' + asset.playerSlug + '"]',
          ),
        ).toBeVisible();
    }
  }
  for (const asset of assets) {
    const source = details.get(asset.fromTeam);
    const destination = details.get(asset.toTeam);
    assert(source && destination, "Expected both teams in the proposed trade.");
    if (asset.playerSlug) {
      expect(source.roster.some(({ slug }) => slug === asset.playerSlug)).toBe(
        false,
      );
      expect(
        destination.roster.some(({ slug }) => slug === asset.playerSlug),
      ).toBe(true);
    } else {
      expect(source.picks.some(({ id }) => id === asset.pickId)).toBe(false);
      expect(
        destination.picks.find(({ id }) => id === asset.pickId)?.ownerTeam,
      ).toBe(asset.toTeam);
    }
  }
  if (override) {
    await office.goto("/office/audit");
    await expect(
      office.getByRole("row").filter({ hasText: reason }),
    ).toBeVisible();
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

export async function startSimulation(
  office: Page,
  mode: Mode,
  seriesId?: number,
) {
  await office.goto("/office/simulate");
  await button(
    office.getByRole("group", { name: "Simulation span" }),
    mode,
  ).click();
  if (seriesId !== undefined) {
    const [response] = await Promise.all([
      office.waitForResponse((response) => {
        if (!response.url().endsWith("/api/admin/simulate/preview"))
          return false;
        const body: unknown = response.request().postDataJSON();
        return isRecord(body) && body.seriesId === seriesId;
      }),
      office
        .getByRole("combobox", { name: "Series", ...exact })
        .selectOption(String(seriesId)),
    ]);
    expect(response.status()).toBe(200);
    expect(await response.json()).toMatchObject({
      mode: "FINISH_SERIES",
      planVersion: expect.any(String),
    });
  }
  if (mode === "Week")
    await expect(
      office.getByText("Simulates 56 games, days 1–7.", exact),
    ).toBeVisible();
  await expect(
    office.getByText(/^(Simulates \d+ games?|Advances the calendar)/),
  ).toBeVisible();
  const start = button(office, "Start simulation");
  await expect(start).toBeEnabled();
  const confirmation = modes[mode];
  const submission = office.waitForRequest((request) =>
    request.url().endsWith("/api/admin/simulate"),
  );
  const job = await officeResponse<SimulationJob>(
    office,
    "/simulate",
    async () => {
      await start.click();
      if (confirmation)
        await confirm(
          office,
          "Simulate",
          typeof confirmation === "string" ? confirmation : undefined,
        );
      else await expect(office.getByRole("dialog")).toHaveCount(0);
    },
    { status: 202 },
  );
  const body: unknown = (await submission).postDataJSON();
  assert(isRecord(body), "Expected a simulation submission.");
  expect(body.planVersion).toMatch(/^[a-f0-9]{64}$/);
  expect(body.seriesId).toBe(seriesId);
  expect(job.mode).toBe(mode.toUpperCase().replaceAll(" ", "_"));
  return job;
}

export async function readJob(office: Page, id: number) {
  const job = await officeGet<SimulationJob>(office, "/simulate/" + String(id));
  expect(job.id).toBe(id);
  return job;
}

export async function finishedJob(office: Page, mode: Mode, id: number) {
  const poll: { result?: SimulationJob } = {};
  await expect
    .poll(
      async () => {
        const result = await readJob(office, id);
        poll.result = result;
        return result.status;
      },
      {
        message: `Simulation ${mode} job ${String(id)} should finish`,
        timeout: 100_000,
      },
    )
    .not.toBe("RUNNING");
  await expect(panel(office, "Simulation result")).toBeVisible();
  assert(poll.result, "The simulation should return a job result.");
  return poll.result;
}

export async function simulate(
  office: Page,
  mode: Mode,
  options: { games?: number; seriesId?: number } = {},
) {
  const job = await startSimulation(office, mode, options.seriesId);
  const result = await finishedJob(office, mode, job.id);
  expect(result.status, result.error?.message).toBe("COMPLETED");
  expect(result.mode).toBe(job.mode);
  expect(result.completedGames).toBe(result.gameIds.length);
  if (options.games === undefined)
    expect(result.completedGames).toBeGreaterThan(0);
  else expect(result.completedGames).toBe(options.games);
  return result;
}

export async function release(office: Page, ids: number[]) {
  await button(
    office,
    "Reveal " + String(ids.length) + (ids.length === 1 ? " game" : " games"),
  ).click();
  const { data } = await officeResponse<Write<{ revealedGameIds: number[] }>>(
    office,
    "/playoffs/reveal",
    () => confirm(office, "Reveal results"),
  );
  expect([...data.revealedGameIds].sort((a, b) => a - b)).toEqual(
    [...ids].sort((a, b) => a - b),
  );
}

export async function regularSeason(
  office: Page,
  delegate: Page,
  projector: Page,
  year: number,
) {
  await advance(office, year, "Regular season");
  if (year === 2026) {
    await trade(office, delegate, "three-team");
    await setRosterLimit(
      office,
      15,
      "Apply the standard roster limit for the trade review",
    );
    await trade(office, delegate, "override");
    await setRosterLimit(
      office,
      28,
      "Restore the roster allowance for the conference",
    );
  }
  const early =
    year === 2026 ? await simulate(office, "Week", { games: 56 }) : undefined;
  if (early) {
    expect(early).toMatchObject({ mode: "WEEK", fromDay: 1, toDay: 7 });
    const week = await Promise.all(
      Array.from({ length: 7 }, async (_, index) => {
        const response = await delegate.request.get(
          "/api/schedule?day=" + String(index + 1),
        );
        return ((await response.json()) as Schedule).games.map(({ id }) => id);
      }),
    );
    expect(new Set(early.gameIds)).toEqual(new Set(week.flat()));
  }
  const closing =
    year === 2026
      ? await simulate(office, "To deadline")
      : await simulate(office, "To end of season", { games: 1312 });
  expect((early?.completedGames ?? 0) + closing.completedGames).toBe(1312);
  if (early) {
    expect(closing).toMatchObject({
      mode: "TO_DEADLINE",
      fromDay: 8,
      toDay: 164,
      completedGames: 1256,
    });
    expect(new Set([...early.gameIds, ...closing.gameIds]).size).toBe(1312);
    await trade(office, delegate, "closed");
  }
  const standings = await publicRead<Standings>(
    delegate,
    "/standings",
    "/api/standings",
  );
  const rows = standings.conferences.flatMap(({ teams }) => teams);
  expect(standings.seasonYear).toBe(year);
  expect(
    standings.conferences.map(({ conference }) => conference).sort(),
  ).toEqual(["EAST", "WEST"]);
  expect(new Set(rows.map(({ team }) => team)).size).toBe(32);
  expect(rows).toHaveLength(32);
  for (const row of rows) expect(row.wins + row.losses).toBe(82);
  await expect(delegate.getByRole("table")).toHaveCount(2);
  await shot(delegate, String(year) + "-regular-standings");
  await projector.setViewportSize({ width: 1280, height: 720 });
  await projector.goto("/screen/standings");
  await expect(projector.getByRole("table")).toHaveCount(2);
  for (const { conference, teams } of standings.conferences) {
    expect(teams).toHaveLength(16);
    for (const page of [delegate, projector]) {
      const name =
        conference === "EAST" ? /Eastern Conference/ : /Western Conference/;
      const body = page.getByRole("table", { name }).locator("tbody tr");
      await expect(body).toHaveCount(16);
      expect(
        await body.evaluateAll((rows) =>
          rows.map((row) => [
            row.children[0]?.textContent,
            row.querySelector(".team-chip")?.textContent,
            row.children[2]?.textContent,
            row.children[3]?.textContent,
          ]),
        ),
      ).toEqual(
        teams.map(({ seed, team, wins, losses }) => [
          String(seed),
          team,
          String(wins),
          String(losses),
        ]),
      );
      if (page === projector) {
        for (const element of [body.last(), body.last().locator("td").last()]) {
          await expect(element).toBeVisible();
          expect(
            await element.evaluate((node) => {
              const rect = node.getBoundingClientRect();
              return (
                rect.top >= 0 &&
                rect.left >= 0 &&
                rect.bottom <= innerHeight &&
                rect.right <= innerWidth
              );
            }),
          ).toBe(true);
        }
      }
    }
  }
  await shot(projector, String(year) + "-standings-projector");

  const id = lastGame(closing);
  const { game } = await verifyGame(delegate, id, true);
  if (year === 2026) {
    await shot(delegate, "04-regular-box-score");
    await projector.goto("/screen/results");
    await expect(
      projector.getByText("Day " + String(game.day), exact).first(),
    ).toBeVisible();
    const tile = projector.getByRole("article", {
      name: new RegExp(
        `^${game.awayTeam} ${String(game.awayScore)}, ${game.homeTeam} ${String(game.homeScore)}`,
      ),
    });
    await expect(tile.locator(".score")).toHaveText([
      String(game.awayScore),
      String(game.homeScore),
    ]);
    await shot(projector, "04-results-projector");
  }
}

function lastGame(job: SimulationJob) {
  const id = job.gameIds.at(-1);
  if (id === undefined)
    throw new Error(`No games committed by ${job.mode} job ${String(job.id)}`);
  return id;
}

async function verifyGame(delegate: Page, id: number, revealed: boolean) {
  const detail = await publicRead<GameDetail>(
    delegate,
    "/games/" + String(id),
    "/api/games/" + String(id),
  );
  const { game, home, away, injuries } = detail;
  if (revealed) {
    expect(game).toMatchObject({ status: "FINAL", revealed: true });
    expect(home.totals?.points).toBe(game.homeScore);
    expect(away.totals?.points).toBe(game.awayScore);
    await expect(
      delegate.getByRole("heading", { name: / box score$/ }),
    ).toHaveCount(2, { timeout: publicPoll + 10_000 });
    for (const box of [home, away]) {
      const starters = box.lines.filter(({ isStarter }) => isStarter);
      expect(starters).toHaveLength(5);
      const group = panel(delegate, box.team + " box score")
        .locator("tbody")
        .filter({ hasText: "Starters" });
      await expect(group.getByRole("link")).toHaveCount(5);
      for (const player of starters) {
        const row = group.getByRole("row").filter({
          has: delegate.locator(`a[href="/players/${player.playerSlug}"]`),
        });
        await expect(row.getByRole("cell").nth(1)).toHaveText(
          String(player.points),
        );
      }
    }
  } else {
    expect(game).toMatchObject({
      status: "SCHEDULED",
      revealed: false,
      homeScore: null,
      awayScore: null,
      overtimePeriods: 0,
    });
    expect([home.lines, away.lines, injuries]).toEqual([[], [], []]);
    expect(home.totals).toBeNull();
    expect(away.totals).toBeNull();
    await expect(
      delegate.getByText(
        "Box scores appear after the league releases the final result.",
      ),
    ).toBeVisible();
    await expect(
      delegate.getByRole("heading", { name: / box score$/ }),
    ).toHaveCount(0);
  }
  return detail;
}

async function postseasonBoard(page: Page, route: string) {
  const board = await publicRead<Playoffs>(page, route, "/api/playoffs");
  const games = [
    ...board.playIn,
    ...board.series.flatMap(({ games }) => games),
  ];
  for (const game of games.filter(({ revealed }) => !revealed)) {
    expect(game).toMatchObject({
      status: "SCHEDULED",
      homeScore: null,
      awayScore: null,
      overtimePeriods: 0,
    });
  }
  return board;
}

async function playIn(
  office: Page,
  delegate: Page,
  projector: Page,
  year: number,
) {
  await advance(office, year, "Play in");
  const { gameIds } = await simulate(office, "Finish round", { games: 6 });
  const [id] = gameIds;
  if (!id) throw new Error("The play-in has no games.");
  await verifyGame(delegate, id, false);
  const held = await postseasonBoard(delegate, "/playoffs");
  await projector.goto("/screen/bracket");
  expect(held.playIn.map(({ playInSlot }) => playInSlot).sort()).toEqual([
    "E-7-8",
    "E-9-10",
    "W-7-8",
    "W-9-10",
  ]);
  expect(held.playIn.every(({ revealed }) => !revealed)).toBe(true);
  expect(held.series).toHaveLength(0);
  async function checkTiles(games: Game[]) {
    for (const page of [delegate, projector]) {
      const tiles = page.locator(
        page === delegate ? ".score-tile" : ".screen-playin [role=group]",
      );
      await expect(tiles).toHaveCount(games.length, {
        timeout: publicPoll + 5000,
      });
      for (const game of games) {
        const label = game.revealed
          ? `${game.awayTeam} ${String(game.awayScore)}, ${game.homeTeam} ${String(game.homeScore)}. Final`
          : `${game.awayTeam} at ${game.homeTeam}. Scheduled`;
        const tile = tiles.and(page.locator(`[aria-label*="${label}"]`));
        await expect(tile).toBeVisible();
        if (game.revealed) {
          await expect(tile).toContainText(String(game.homeScore));
          await expect(tile).toContainText(String(game.awayScore));
        }
      }
    }
  }
  await checkTiles(held.playIn);
  await release(office, gameIds);
  const { playIn } = await postseasonBoard(delegate, "/playoffs");
  expect(
    playIn
      .filter(({ revealed }) => revealed)
      .map(({ id }) => id)
      .sort(),
  ).toEqual([...gameIds].sort());
  for (const side of ["E", "W"]) {
    const game = (slot: string) => {
      const match = playIn.find(
        ({ playInSlot }) => playInSlot === side + "-" + slot,
      );
      assert(match, "Expected a game for " + side + "-" + slot);
      return match;
    };
    const top = game("7-8"),
      bottom = game("9-10"),
      decider = game("8-SEED");
    assert(
      top.homeScore !== null &&
        top.awayScore !== null &&
        bottom.homeScore !== null &&
        bottom.awayScore !== null,
      "Expected final play-in scores.",
    );
    expect(new Set([decider.homeTeam, decider.awayTeam])).toEqual(
      new Set([
        top.homeScore > top.awayScore ? top.awayTeam : top.homeTeam,
        bottom.homeScore > bottom.awayScore ? bottom.homeTeam : bottom.awayTeam,
      ]),
    );
  }
  await checkTiles(playIn);
  const box = await delegate.context().newPage();
  try {
    await verifyGame(box, id, true);
  } finally {
    await box.close();
  }
  await shot(delegate, String(year) + "-play-in-revealed");
}

async function snapshotAndRollback(
  office: Page,
  delegate: Page,
  projector: Page,
) {
  await office.goto("/office/audit");
  const reason = "Checkpoint before the semifinal session";
  const snapshot = panel(office, "Manual snapshot");
  await snapshot.getByLabel("Reason").fill(reason);
  const checkpoint = await officeResponse<Write<Audit>>(
    office,
    "/snapshots",
    () => button(snapshot, "Save snapshot").click(),
    { status: 201 },
  );

  const id = lastGame(await simulate(office, "Next game", { games: 1 }));
  const { game: hidden } = await verifyGame(delegate, id, false);
  const board = await postseasonBoard(delegate, "/playoffs");
  await projector.goto("/screen/bracket");
  for (const page of [delegate, projector]) {
    const matchup = page.getByRole("article", {
      name: new RegExp(`^(?=.*${hidden.homeTeam})(?=.*${hidden.awayTeam})`),
    });
    await expect(matchup.locator("strong")).toHaveText(["0", "0"]);
    await expect(matchup.getByLabel("Series winner")).toHaveCount(0);
  }
  expect(board.series).toHaveLength(12);
  const semifinals = board.series.filter(
    ({ round }) => round === "CONFERENCE_SEMIFINALS",
  );
  expect(semifinals.map(({ slot }) => slot).sort()).toEqual([
    "E-SF1",
    "E-SF2",
    "W-SF1",
    "W-SF2",
  ]);
  expect(
    semifinals.every(
      ({ higherSeedWins, lowerSeedWins, winnerTeam }) =>
        higherSeedWins === 0 && lowerSeedWins === 0 && winnerTeam === null,
    ),
  ).toBe(true);
  expect(
    semifinals
      .flatMap(({ games }) => games)
      .find(({ id: gameId }) => gameId === id),
  ).toEqual(hidden);
  await shot(projector, "06-playoffs-result-held");
  await release(office, [id]);
  const result = await postseasonBoard(delegate, "/playoffs");
  const scored = result.series.find(({ id }) => id === hidden.seriesId);
  assert(scored, "Expected the released playoff series.");
  const delegateSeries = delegate.getByRole("article", {
    name: scored.higherSeedTeam + " versus " + scored.lowerSeedTeam,
  });
  await expect(delegateSeries.locator("strong")).toHaveText(
    [String(scored.higherSeedWins), String(scored.lowerSeedWins)],
    { timeout: publicPoll + 5000 },
  );
  const revealed = await verifyGame(delegate, id, true);
  const matchup = projector.getByRole("article", {
    name: new RegExp(
      "^(?=.*" + hidden.homeTeam + ")(?=.*" + hidden.awayTeam + ")",
    ),
  });
  const label = await matchup.getAttribute("aria-label");
  assert(label, "Expected the projector matchup to have an accessible name.");
  const [higherSeed] = label.split(" versus ");
  const { game: final } = revealed;
  assert(
    final.homeScore !== null && final.awayScore !== null,
    "Expected both final scores after the reveal.",
  );
  const winner =
    final.homeScore > final.awayScore ? final.homeTeam : final.awayTeam;
  await expect(matchup.locator("strong")).toHaveText(
    winner === higherSeed ? ["1", "0"] : ["0", "1"],
  );
  await shot(projector, "07-playoffs-first-reveal");

  await office.goto("/office/audit");
  await button(
    office.getByRole("row").filter({ hasText: reason }),
    `Roll back to here · #${String(checkpoint.auditId)}`,
  ).click();
  await expect(
    office.getByRole("dialog").getByText("Revealed postseason results."),
  ).toBeVisible();
  await officeResponse(
    office,
    `/snapshots/${String(checkpoint.auditId)}/rollback`,
    () =>
      confirm(office, "Roll back", "ROLLBACK", [
        "Rollback reason",
        "Replay the first conference semifinal game",
      ]),
  );
  await expect(office.getByText("Snapshot restored.", exact)).toBeVisible();
  await delegate.reload();
  await verifyGame(delegate, id, false);
  await expect(matchup.locator("strong")).toHaveText(["0", "0"]);
  await shot(office, "08-playoffs-rollback-audit");

  const replay = await simulate(office, "Next game", { games: 1 });
  expect(replay.gameIds).toEqual([id]);
  await release(office, [id]);
  expect(await verifyGame(delegate, id, true)).toEqual(revealed);
}

export async function postseason(
  office: Page,
  delegate: Page,
  projector: Page,
  year: number,
) {
  await playIn(office, delegate, projector, year);
  await advance(office, year, "Playoffs");
  if (year === 2026) {
    const scheduled = await officeGet<{ games: Game[] }>(office, "/playoffs");
    const seriesId = scheduled.games.filter(
      (game) => game.stage === "PLAYOFFS" && game.status === "SCHEDULED",
    )[1]?.seriesId;
    if (!seriesId) throw new Error("Expected a second first-round series.");
    const series = await simulate(office, "Finish series", { seriesId });
    expect(series.completion?.completedSeriesIds).toEqual([seriesId]);
    const state = await officeGet<{ games: Game[] }>(office, "/playoffs");
    const finals = state.games.filter(
      (game) => game.stage === "PLAYOFFS" && game.status === "FINAL",
    );
    expect(finals.map(({ id }) => id).sort()).toEqual(
      [...series.gameIds].sort(),
    );
    expect(finals.every((game) => game.seriesId === seriesId)).toBe(true);
    await release(office, series.gameIds);
    const firstRound = await simulate(office, "Finish round");
    await release(office, firstRound.gameIds);
    await snapshotAndRollback(office, delegate, projector);
  }

  const before = await postseasonBoard(delegate, "/playoffs");
  const closing = await simulate(office, "Finish playoffs");
  const held = await postseasonBoard(delegate, "/playoffs");
  expect(held).toEqual(before);
  const firstRound = [
    "E-1-8",
    "E-2-7",
    "E-3-6",
    "E-4-5",
    "W-1-8",
    "W-2-7",
    "W-3-6",
    "W-4-5",
  ];
  const semifinals = ["E-SF1", "E-SF2", "W-SF1", "W-SF2"];
  expect(held.series.map(({ slot }) => slot).sort()).toEqual(
    year === 2026 ? [...firstRound, ...semifinals].sort() : firstRound,
  );
  const unreleased = held.series.filter(
    ({ round }) => year !== 2026 || round !== "FIRST_ROUND",
  );
  expect(unreleased).toHaveLength(year === 2026 ? 4 : 8);
  expect(unreleased.every(({ winnerTeam }) => winnerTeam === null)).toBe(true);
  const finalId = lastGame(closing);
  const { games } = await officeGet<{ games: Game[] }>(office, "/playoffs");
  const privateFinal = games.find(({ id }) => id === finalId);
  assert(privateFinal, "Expected the final game in the private schedule.");
  expect(privateFinal).toMatchObject({
    status: "FINAL",
    revealed: false,
    homeScore: expect.any(Number),
    awayScore: expect.any(Number),
  });
  const day = "/api/schedule?stage=PLAYOFFS&day=" + String(privateFinal.day);
  const hiddenDay = await publicRead<Schedule>(delegate, day.slice(4), day);
  expect(hiddenDay.games.some(({ id }) => id === finalId)).toBe(false);
  await expect(
    delegate.getByText("No games are scheduled for these filters."),
  ).toBeVisible();
  await projector.goto("/screen/bracket");
  await projector.bringToFront();
  await expect(projector.getByRole("article").first()).toBeVisible();
  await expect(
    projector.getByRole("article", {
      name: new RegExp(
        `^(?=.*${privateFinal.homeTeam})(?=.*${privateFinal.awayTeam})`,
      ),
    }),
  ).toHaveCount(0);
  await release(office, closing.gameIds);
  const revealedDay = await publicRead<Schedule>(delegate, day.slice(4), day);
  await expect(
    delegate.locator(`a[href="/games/${String(finalId)}"] .score`),
  ).toHaveText(
    [String(privateFinal.awayScore), String(privateFinal.homeScore)],
    { timeout: publicPoll + 5000 },
  );
  expect(revealedDay.games.find(({ id }) => id === finalId)).toEqual({
    ...privateFinal,
    revealed: true,
  });
  const board = await postseasonBoard(delegate, "/playoffs");
  expect(board.series.map(({ slot }) => slot).sort()).toEqual(
    [...firstRound, ...semifinals, "E-CF", "W-CF", "FINALS"].sort(),
  );
  const released = (board: Playoffs) =>
    board.series.flatMap(({ games }) =>
      games.filter(({ revealed }) => revealed).map(({ id }) => id),
    );
  expect(released(board).sort()).toEqual(
    [...released(before), ...closing.gameIds].sort(),
  );
  for (const series of board.series) {
    const victories = series.games.map((game) => {
      expect(game).toMatchObject({
        status: "FINAL",
        revealed: true,
        homeScore: expect.any(Number),
        awayScore: expect.any(Number),
      });
      assert(
        game.homeScore !== null && game.awayScore !== null,
        "Expected a final score.",
      );
      return game.homeScore > game.awayScore ? game.homeTeam : game.awayTeam;
    });
    const high = victories.filter(
      (team) => team === series.higherSeedTeam,
    ).length;
    const low = victories.filter(
      (team) => team === series.lowerSeedTeam,
    ).length;
    expect(Math.max(high, low)).toBe(4);
    expect(Math.min(high, low)).toBeLessThan(4);
    const champion = high === 4 ? series.higherSeedTeam : series.lowerSeedTeam;
    expect(series).toMatchObject({
      higherSeedWins: high,
      lowerSeedWins: low,
      winnerTeam: champion,
    });
    if (series.round === "FINALS")
      for (const page of [delegate, projector]) {
        const finalPanel = page.getByRole("article", {
          name: series.higherSeedTeam + " versus " + series.lowerSeedTeam,
        });
        const winningRow = finalPanel
          .locator(".series-team")
          .filter({ has: page.getByText(champion, exact) });
        await expect(winningRow.getByLabel("Series winner")).toBeVisible({
          timeout: publicPoll + 5000,
        });
        await expect(finalPanel.getByLabel("Series winner")).toHaveCount(1);
      }
  }
  await shot(delegate, String(year) + "-playoff-bracket");
  await shot(projector, String(year) + "-championship-projector");
  await advance(office, year, "Complete");
}
