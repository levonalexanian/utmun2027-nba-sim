import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import { expect } from "@playwright/test";
import type {
  ApiProblem,
  Audit,
  Bid,
  Draft,
  FreeAgent,
  OfficeFreeAgent,
  TeamDetail,
  Transaction,
  Schedule,
  SimulationJob,
  SimulationPreview,
  Status,
  Write,
} from "../src/api/types";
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
import { lottery, saveOpeningOrder } from "./offseason";
import { seedSeason, test, unlock } from "./scenario";
import {
  finishedJob,
  readJob,
  release,
  simulate,
  startSimulation,
} from "./season";

test.describe("lottery disclosure", () => {
  test.use({
    seed: {
      apply: (db) => {
        simulationSeed.apply(db);
        seedSeason(db, "DRAFT");
        db.exec(`
        UPDATE SimSeason SET phase='OFFSEASON' WHERE startYear=2027;
        UPDATE DraftPick SET status='FORFEITED' WHERE draftYear=2026;
      `);
      },
    },
  });

  test.beforeEach(async ({ page: office }) => {
    await unlock(office);
    await advance(office, 2026, "Regular season");
    await simulate(office, "To end of season", { games: 1312 });
    await advance(office, 2026, "Play in");
    await release(
      office,
      (await simulate(office, "Finish round", { games: 6 })).gameIds,
    );
    await advance(office, 2026, "Playoffs");
    await release(office, (await simulate(office, "Finish playoffs")).gameIds);
    await advance(office, 2026, "Complete");
    await advance(office, 2027, "Offseason");
  });

  test("refreshes a stale lottery without revealing a second slot", async ({
    page: office,
  }) => {
    await advance(office, 2027, "Draft lottery");
    await office.goto("/office/draft");
    await button(office, "Run lottery").click();
    await officeResponse(office, "/lottery/run", () =>
      confirm(office, "Run lottery"),
    );
    const reveal = button(office, /^Reveal pick #16 /);
    await expect(reveal).toBeEnabled();
    const competing = await office.request.post("/api/admin/lottery/reveal", {
      headers: { Authorization: "Bearer " + officeToken() },
      data: { count: 1, expectedSeasonYear: 2027, expectedRevealedCount: 0 },
    });
    expect(competing.status()).toBe(200);
    const { error } = await officeResponse<{ error: ApiProblem }>(
      office,
      "/lottery/reveal",
      () => reveal.click(),
      { status: 409 },
    );
    expect(error.message).toContain("The lottery has changed.");
    await expect(button(office, /^Reveal pick #15 /)).toBeEnabled();
    expect(
      (await officeGet<Draft>(office, "/draft")).lottery.revealedCount,
    ).toBe(1);
  });

  test("reveals each slot to an already-open projector", async ({
    page: office,
    baseURL,
    browser,
  }) => {
    assert(baseURL, "The conference requires a Playwright base URL.");
    const audience = await browser.newContext({ baseURL });
    try {
      const delegate = await audience.newPage();
      const projector = await audience.newPage();
      await delegate.clock.install();
      await projector.clock.install();
      await lottery(office, delegate, projector, 2027);
    } finally {
      await audience.close();
    }
  });
});

test("rolls back a reading while public Chromium readers revalidate", async ({
  page: office,
  baseURL,
  browser,
}) => {
  await unlock(office, "/office/audit");
  assert(baseURL, "The conference requires a Playwright base URL.");
  const audience = await browser.newContext({ baseURL });
  try {
    const projector = await audience.newPage();
    await projector.goto("/screen/popularity");
    const strip = projector.locator(".status-strip");
    await expect(strip).toContainText(/POP\s+50/i);
    const read = () =>
      projector.evaluate(async () => {
        const response = await fetch("/api/status", { cache: "no-cache" });
        return {
          status: response.status,
          etag: response.headers.get("ETag"),
          body: (await response.json()) as Status,
        };
      });
    const session = await audience.newCDPSession(projector);
    await session.send("Network.enable");
    const requests = new Set<string>();
    const validators = new Map<string, string>();
    const statuses = new Map<string, number>();
    session.on("Network.requestWillBeSent", ({ request, requestId }) => {
      if (request.url.endsWith("/api/status")) requests.add(requestId);
    });
    session.on(
      "Network.requestWillBeSentExtraInfo",
      ({ headers, requestId }) => {
        for (const key in headers)
          if (key.toLowerCase() === "if-none-match")
            validators.set(requestId, String(headers[key]));
      },
    );
    session.on(
      "Network.responseReceivedExtraInfo",
      ({ requestId, statusCode }) => statuses.set(requestId, statusCode),
    );
    const before = await read();
    expect(before).toMatchObject({
      status: 200,
      etag: expect.any(String),
      body: { popularity: 50 },
    });
    async function revalidate() {
      requests.clear();
      expect(await read()).toEqual(before);
      await expect
        .poll(() =>
          [...requests].some(
            (id) =>
              validators.get(id) === before.etag && statuses.get(id) === 304,
          ),
        )
        .toBe(true);
    }
    await revalidate();
    const reason = "Before the new reading";
    const snapshot = panel(office, "Manual snapshot");
    await snapshot.getByLabel("Reason").fill(reason);
    const { auditId } = await officeResponse<Write<Audit>>(
      office,
      "/snapshots",
      () => button(snapshot, "Save snapshot").click(),
      { status: 201 },
    );

    await office.goto("/office/popularity");
    await office.getByLabel("New reading").fill("67");
    await office.getByLabel("Reason", exact).fill("Ticket sales rose");
    await button(office, "Publish reading").click();
    await officeResponse(office, "/popularity", () =>
      confirm(office, "Publish reading"),
    );
    const updated = await read();
    expect(updated).toMatchObject({ status: 200, body: { popularity: 67 } });
    expect(updated.etag).not.toBe(before.etag);
    await expect(strip).toContainText(/POP\s+67/i);

    await office.goto("/office/audit");
    await button(
      office.getByRole("row").filter({ hasText: reason }),
      `Roll back to here · #${String(auditId)}`,
    ).click();
    await expect(
      office.getByRole("dialog").getByText(/67|Ticket sales rose/),
    ).toBeVisible();
    await officeResponse(office, `/snapshots/${String(auditId)}/rollback`, () =>
      confirm(office, "Roll back", "ROLLBACK", [
        "Rollback reason",
        "Restore the previous reading",
      ]),
    );
    await expect(strip).toContainText(/POP\s+50/i);
    await revalidate();
  } finally {
    await audience.close();
  }
});

test.describe("draft recovery", () => {
  test.use({
    seed: {
      apply: (db) => {
        seedSeason(db, "DRAFT");
      },
    },
  });

  test("undoes and resets an announced selection in front of the projector", async ({
    page: office,
    baseURL,
    browser,
  }) => {
    await unlock(office, "/office/draft");
    assert(baseURL, "The conference requires a Playwright base URL.");
    const audience = await browser.newContext({ baseURL });
    try {
      const projector = await audience.newPage();
      const delegate = await audience.newPage();
      const board = await saveOpeningOrder(office);
      const pick = board.picks.find(({ id }) => id === board.onTheClock);
      assert(pick, "Expected a pick on the clock.");
      await projector.goto("/screen/draft");
      await expect(
        projector.getByText("Pick 1 · Round 1", exact),
      ).toBeVisible();

      expect(pick.status).toBe("AVAILABLE");
      async function select(pickId: number) {
        await button(office, "#1 AJ Dybantsa SF").click();
        await button(office, "Select AJ Dybantsa").click();
        const { data } = await officeResponse<Write<Draft>>(
          office,
          `/draft/picks/${String(pickId)}/select`,
          () => confirm(office, "Confirm pick"),
        );
        expect(data.picks.find(({ id }) => id === pickId)?.playerSlug).toBe(
          "aj-dybantsa",
        );
        await expect(
          projector.getByText("Pick 2 · Round 1", exact),
        ).toBeVisible();
        await expect(projector.getByText("AJ Dybantsa", exact)).toBeVisible();
      }

      await select(pick.id);
      await button(office, "Undo last pick").click();
      const { data: undone } = await officeResponse<Write<Draft>>(
        office,
        "/draft/picks/undo",
        () => confirm(office, "Undo pick"),
      );
      expect(undone.onTheClock).toBe(pick.id);
      expect(
        undone.prospects.some(({ player }) => player.slug === "aj-dybantsa"),
      ).toBe(true);
      await expect(
        projector.getByText("Pick 1 · Round 1", exact),
      ).toBeVisible();
      await expect(
        projector.getByText("No selections announced.", exact),
      ).toBeVisible();

      await select(pick.id);
      await button(office, "Reset draft").click();
      const dialog = office.getByRole("dialog", { name: "Reset the draft?" });
      await expect(button(dialog, "Reset draft")).toBeDisabled();
      await officeResponse(office, "/draft/reset", () =>
        confirm(office, "Reset draft", "RESET"),
      );

      const restored = await publicRead<Draft>(
        delegate,
        "/draft",
        "/api/draft",
      );
      expect(
        restored.prospects.some(({ player }) => player.slug === "aj-dybantsa"),
      ).toBe(true);
      expect(
        restored.picks.find(({ id }) => id === pick.id)?.playerSlug,
      ).toBeNull();
      await expect(
        projector.getByText("No selections announced.", exact),
      ).toBeVisible();
    } finally {
      await audience.close();
    }
  });
});

test.describe("free-agent privacy", () => {
  test.use({
    seed: {
      apply: (db) => {
        seedSeason(db, "FREE_AGENCY");
        db.exec(`
        INSERT INTO FreeAgent(seasonId, playerId, status)
        SELECT s.id, p.id, 'AVAILABLE' FROM Player p JOIN SimSeason s ON s.startYear=2027
        WHERE p.slug IN ('lonzo-ball', 'ben-simmons');
        INSERT INTO FreeAgentAllowedTeam (freeAgentId, teamId)
        SELECT f.id, t.id FROM FreeAgent f JOIN SimSeason s ON s.id=f.seasonId AND s.startYear=2027
        JOIN Player p ON p.id=f.playerId AND p.slug='ben-simmons' JOIN Team t ON t.abbreviation='SEA';
        UPDATE SimSeason SET salaryCap=(
          SELECT SUM(c.salaryCost) FROM PlayerContract c JOIN RosterSpot r ON c.playerId=r.playerId
          JOIN Team t ON t.id=r.teamId WHERE t.abbreviation='BOS'
        ) WHERE startYear=2027;
      `);
      },
    },
  });

  test("keeps bids private and preserves rejected offers without changing prior bids", async ({
    page: office,
    baseURL,
    browser,
  }) => {
    await unlock(office, "/office/free-agency");
    assert(baseURL, "The conference requires a Playwright base URL.");
    const audience = await browser.newContext({ baseURL });
    try {
      const delegate = await audience.newPage();
      const readListings = () =>
        publicRead<{ freeAgents: FreeAgent[] }>(
          delegate,
          "/free-agents",
          "/api/free-agents",
        );
      const { freeAgents } = await readListings();
      const unrestricted = freeAgents.find(
        ({ player }) => player.slug === "lonzo-ball",
      );
      const restricted = freeAgents.find(
        ({ player }) => player.slug === "ben-simmons",
      );
      assert(unrestricted && restricted, "Expected both free-agent fixtures.");
      expect(unrestricted.allowedTeams).toEqual([]);
      expect(restricted.allowedTeams).toEqual(["SEA"]);

      async function bid<T>(
        listing: FreeAgent,
        team: string,
        amount: number,
        status: number,
      ) {
        const card = panel(office, listing.player.name);
        await card
          .getByRole("combobox", { name: "Team", ...exact })
          .selectOption(team);
        await card.getByLabel("Bid salary").fill(String(amount));
        await card.getByLabel("Bid note").fill("Scenario offer");
        return officeResponse<T>(
          office,
          `/free-agents/${String(listing.id)}/bids`,
          () => button(card, "Record bid").click(),
          { status },
        );
      }
      const restrictedTeams = panel(office, restricted.player.name).getByRole(
        "combobox",
        { name: "Team", ...exact },
      );
      const options = restrictedTeams.locator("option");
      await expect(options).toHaveCount(2);
      await expect(options.nth(0)).toHaveAttribute("value", "");
      await expect(options.nth(1)).toHaveAttribute("value", "SEA");
      const ineligible = await office.request.post(
        `/api/admin/free-agents/${String(restricted.id)}/bids`,
        {
          headers: { Authorization: "Bearer " + officeToken() },
          data: {
            expectedBidRound: 1,
            team: "BOS",
            salaryCost: 1,
            notes: "Scenario offer",
          },
        },
      );
      expect(ineligible.status()).toBe(409);
      const invalid = (await ineligible.json()) as { error: ApiProblem };
      expect(invalid.error).toMatchObject({
        code: "CONFLICT",
        message: "This team is ineligible to bid on this player.",
      });
      const cap = await bid<{ error: ApiProblem }>(unrestricted, "BOS", 1, 409);
      expect(cap.error).toMatchObject({
        code: "CAP_EXCEEDED",
        details: { team: "BOS", overBy: 1 },
      });

      const search = office.getByLabel("Find a free agent");
      await search.fill("Simmons");
      await search.clear();
      await expect(
        panel(office, "Lonzo Ball").getByLabel("Bid salary"),
      ).toHaveValue("1");
      await expect(
        panel(office, "Lonzo Ball").getByLabel("Bid note"),
      ).toHaveValue("Scenario offer");
      await expect(
        panel(office, "Lonzo Ball").getByRole("alert"),
      ).toBeVisible();
      const pool = panel(delegate, "Available pool").getByRole("listitem");
      await expect(pool).toHaveCount(2);
      await expect(pool.filter({ hasText: "Ben Simmons" })).toContainText(
        /Eligible\s*SEA/,
      );
      await expect(pool.filter({ hasText: "Lonzo Ball" })).toContainText(
        "Unrestricted",
      );
      const initial = await pool.allTextContents();
      const accepted: Write<Bid>[] = [];
      for (const [team, attempt, amount] of [
        ["SEA", 1, 1],
        ["LVJ", 1, 2],
        ["SEA", 2, 3],
      ] as const) {
        const result = await bid<Write<Bid>>(unrestricted, team, amount, 201);
        expect(result.data).toMatchObject({
          team,
          attempt,
          salaryCost: amount,
          notes: "Scenario offer",
        });
        accepted.push(result);
      }
      const readPrivate = async () => {
        const { freeAgents } = await officeGet<{
          freeAgents: OfficeFreeAgent[];
        }>(office, "/free-agents");
        return freeAgents.find(({ id }) => id === unrestricted.id);
      };
      const beforeRejection = await readPrivate();
      expect(beforeRejection?.bids).toEqual(
        accepted.map(({ data }, index) =>
          index === 0
            ? {
                ...data,
                status: "WITHDRAWN",
                valid: false,
                capRoomAfter: null,
                decidedAt: expect.any(String),
              }
            : data,
        ),
      );
      const card = panel(office, unrestricted.player.name);
      await card
        .getByRole("combobox", { name: "Team", ...exact })
        .selectOption("SEA");
      await card.getByLabel("Bid salary").fill("4");
      await card.getByLabel("Bid note").fill("Scenario offer");
      await expect(button(card, "Record bid")).toBeDisabled();
      const third = await office.request.post(
        `/api/admin/free-agents/${String(unrestricted.id)}/bids`,
        {
          headers: { Authorization: "Bearer " + officeToken() },
          data: {
            expectedBidRound: 1,
            team: "SEA",
            salaryCost: 4,
            notes: "Scenario offer",
          },
        },
      );
      expect(third.status()).toBe(409);
      const rejected = (await third.json()) as { error: ApiProblem };
      expect(rejected.error).toMatchObject({
        code: "BID_LIMIT",
        message: "This team already used both bids for this player.",
      });
      await expect(card.getByLabel("Bid salary")).toHaveValue("4");
      await expect(card.getByLabel("Bid note")).toHaveValue("Scenario offer");
      await expect(
        card.getByRole("combobox", { name: "Team", ...exact }),
      ).toHaveValue("SEA");
      await expect(card.getByRole("table").locator("tbody tr")).toHaveCount(3);
      await expect(card.getByRole("alert")).toContainText(
        rejected.error.message,
      );

      expect(await readPrivate()).toEqual(beforeRejection);
      const { entries } = await officeGet<{ entries: Audit[] }>(
        office,
        "/audit?kind=FREE_AGENT_BID",
      );
      const { transactions } = (await (
        await delegate.request.get("/api/transactions")
      ).json()) as { transactions: Transaction[] };
      const team = (await (
        await delegate.request.get("/api/teams/SEA")
      ).json()) as TeamDetail;
      for (const { auditId } of accepted) {
        expect(entries.map(({ id }) => id)).toContain(auditId);
        expect(
          [...transactions, ...team.transactions].map(({ id }) => id),
        ).not.toContain(auditId);
      }
      await delegate.waitForResponse(
        (response) =>
          response.url().endsWith("/api/free-agents") && response.ok(),
        { timeout: 22_000 },
      );
      await expect(pool).toHaveText(initial);
      await expect(delegate.locator("body")).not.toContainText(
        "Scenario offer",
      );
      expect(await readListings()).toEqual({
        seasonYear: 2027,
        maxIndividualSalary: 4,
        freeAgents,
      });
      await expect(
        delegate.getByRole("heading", { name: "Free agents" }),
      ).toBeVisible();
      await expect(delegate.getByRole("table", { name: /bid/i })).toHaveCount(
        0,
      );
    } finally {
      await audience.close();
    }
  });
});

const simulationSeed = {
  apply: (db: DatabaseSync) => {
    seedSeason(db, "FREE_AGENCY");
    db.exec(`
    WITH pool AS (
      SELECT r.playerId, ROW_NUMBER() OVER (ORDER BY t.abbreviation) AS place
      FROM OpeningRosterSpot r JOIN Team t ON t.id=r.teamId WHERE r.rotationOrder=9
    )
    UPDATE RosterSpot SET
      teamId=(SELECT t.id FROM Team t WHERE t.abbreviation=CASE (SELECT place FROM pool WHERE playerId=RosterSpot.playerId) % 2
        WHEN 0 THEN 'SEA' ELSE 'LVJ' END),
      rotationOrder=NULL, isStarter=0
    WHERE playerId IN (SELECT playerId FROM pool WHERE place <= 24);
  `);
  },
};

test.describe("season simulation", () => {
  test.use({ seed: simulationSeed });

  test("requires a new confirmation if another operator advances a day", async ({
    page: office,
  }) => {
    await unlock(office);
    await advance(office, 2027, "Regular season");
    await office.goto("/office/simulate");
    await button(office, "Week").click();
    await expect(
      office.getByText("Simulates 56 games, days 1–7."),
    ).toBeVisible();
    await button(office, "Start simulation").click();
    await expect(office.getByRole("dialog")).toContainText("days 1–7");
    const other = await office.context().newPage();
    try {
      await unlock(other);
      await simulate(other, "Day", { games: 8 });
    } finally {
      await other.close();
    }
    const { error } = await officeResponse<{ error: ApiProblem }>(
      office,
      "/simulate",
      () => confirm(office, "Simulate"),
      { status: 409 },
    );
    expect(error.code).toBe("SIMULATION_PLAN_STALE");
    await expect(
      office.getByText("Simulates 56 games, days 2–8."),
    ).toBeVisible();
    await expect(office.getByRole("dialog")).toHaveCount(0);
    await button(office, "Start simulation").click();
    await expect(office.getByRole("dialog")).toContainText("days 2–8");
    await button(office.getByRole("dialog"), "Cancel").click();
    expect(
      await (await office.request.get("/api/status")).json(),
    ).toMatchObject({ simDay: 1 });
  });

  test("cancels a multi-batch run and resumes without replaying committed games", async ({
    page: office,
    scenario,
  }) => {
    await unlock(office);
    await advance(office, 2027, "Regular season");
    const first = await simulate(office, "Day", { games: 8 });
    expect(first.toDay).toBe(1);

    const lock = new DatabaseSync(scenario.database);
    let job: SimulationJob;
    try {
      lock.exec("BEGIN IMMEDIATE");
      job = await startSimulation(office, "To end of season");
      expect(job.fromDay).toBe(first.toDay + 1);
      expect(job.gameCount).toBeGreaterThan(0);
      expect(await readJob(office, job.id)).toMatchObject({
        status: "RUNNING",
        completedBatches: 0,
      });
      const cancellation = await officeResponse<SimulationJob>(
        office,
        `/simulate/${String(job.id)}/cancel`,
        () => button(office, "Cancel after this batch").click(),
      );
      expect(cancellation.id).toBe(job.id);
    } finally {
      lock.close();
    }
    const stopped = await finishedJob(office, "To end of season", job.id);
    expect(stopped).toMatchObject({
      status: "CANCELLED",
      completedBatches: 0,
      completedGames: 0,
      gameIds: [],
      toDay: first.toDay,
    });
    await expect(panel(office, "Simulation result")).toContainText(
      "Cancelled · 0 games committed",
    );
    const status = await office.request.get("/api/status");
    expect(status.status()).toBe(200);
    expect(await status.json()).toMatchObject({ simDay: first.toDay });

    const resumed = await simulate(office, "To end of season", {
      games: job.gameCount,
    });
    expect(resumed.fromDay).toBe(stopped.toDay + 1);
    expect(resumed.toDay).toBe(job.toDay);
    expect(new Set([...first.gameIds, ...resumed.gameIds]).size).toBe(
      first.completedGames + job.gameCount,
    );
  });
});

test.describe("an idle opening day", () => {
  test.use({ seed: simulationSeed });

  test("advances an idle date and runs the next scheduled day without a confirmation", async ({
    page: office,
    baseURL,
    browser,
    scenario,
  }) => {
    await unlock(office);
    await advance(office, 2027, "Regular season");
    const db = new DatabaseSync(scenario.database);
    try {
      db.exec(`
        UPDATE Game SET day=(SELECT MAX(day) + 1 FROM Game WHERE stage='REGULAR_SEASON')
        WHERE stage='REGULAR_SEASON' AND day=1;
      `);
    } finally {
      db.close();
    }
    await office.goto("/office/simulate");
    assert(baseURL, "The conference requires a Playwright base URL.");
    const audience = await browser.newContext({ baseURL });
    try {
      const projector = await audience.newPage();
      await projector.goto("/screen/results");
      const header = projector.locator(".status-strip");
      await expect(header).toContainText("Day 0");

      const preview = await officeResponse<SimulationPreview>(
        office,
        "/simulate/preview",
        () => office.reload(),
      );
      expect(preview).toMatchObject({
        mode: "DAY",
        fromDay: 1,
        toDay: 1,
        upperBound: false,
        gameCount: 0,
      });
      await expect(
        office.getByText(
          "Advances the calendar through day 1. No games are scheduled in this span.",
        ),
      ).toBeVisible();
      await expect(button(office, "Start simulation")).toBeEnabled();
      const settled = await simulate(office, "Day", { games: 0 });
      expect(settled, settled.error?.message).toMatchObject({
        status: "COMPLETED",
        fromDay: 1,
        toDay: 1,
        completedGames: 0,
        gameIds: [],
      });
      await expect(header).toContainText("Day 1");

      const day = await office.request.get("/api/schedule?day=2");
      expect(day.status()).toBe(200);
      const { games } = (await day.json()) as Schedule;
      expect(games.length).toBeGreaterThan(0);
      await expect(
        office.getByText(`Simulates ${String(games.length)} games, days 2–2.`),
      ).toBeVisible();
      const next = await simulate(office, "Day", { games: games.length });
      expect(next).toMatchObject({ fromDay: 2, toDay: 2 });
      await expect(header).toContainText("Day 2");
    } finally {
      await audience.close();
    }
  });
});

test("scrolls standings inside the active conference table on a phone", async ({
  page,
}) => {
  await page.setViewportSize({ width: 320, height: 744 });
  await page.goto("/standings");
  const east = page.getByRole("tab", { name: "Eastern" });
  const west = page.getByRole("tab", { name: "Western" });
  await expect(east).toBeVisible();
  const eastTable = page
    .getByRole("tabpanel", { name: "Eastern" })
    .getByRole("table");
  const westTable = page
    .getByRole("tabpanel", { name: "Western" })
    .getByRole("table");
  await expect(eastTable).toBeVisible();
  await expect(westTable).toBeHidden();
  await east.press("ArrowRight");
  await expect(west).toBeFocused();
  await expect(westTable).toBeVisible();
  await expect(eastTable).toBeHidden();

  const region = page
    .getByRole("tabpanel", { name: "Western" })
    .getByRole("region", { name: "Western Conference" });
  await expect(region).toHaveCSS("overflow-x", /auto|scroll/);
  const initial = await region.evaluate((element) => element.scrollLeft);
  await region.hover({ position: { x: 150, y: 100 } });
  await page.mouse.wheel(180, 0);
  await expect
    .poll(() => region.evaluate((element) => element.scrollLeft))
    .toBeGreaterThan(initial);
  expect(
    await page.evaluate(
      () =>
        window.scrollX === 0 &&
        document.documentElement.scrollWidth ===
          document.documentElement.clientWidth,
    ),
  ).toBe(true);
  await shot(page, "phone-western-standings");
});
