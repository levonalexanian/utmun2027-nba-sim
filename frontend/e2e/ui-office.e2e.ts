import { expect, type Page } from "@playwright/test";
import type { OfficeFreeAgent } from "../src/api/types";
import { test, unlock } from "./scenario";
import { shot } from "./office";
import regular from "../src/api/fixtures/regular.json" with { type: "json" };

async function record(page: Page, path: string, json: unknown) {
  await page.route(
    (url) => url.pathname === "/api/" + path,
    (route) => route.fulfill({ json }),
  );
}

async function checkLayout(page: Page, name: string) {
  await page.evaluate(() => document.fonts.ready);
  expect(
    await page.evaluate(
      () =>
        document.documentElement.scrollWidth -
        document.documentElement.clientWidth,
    ),
  ).toBe(0);
  const viewport = page.viewportSize();
  if (!viewport)
    throw new Error("Expected a fixed viewport for the Office layout check.");
  await shot(
    page,
    test.info().project.name + "-" + String(viewport.width) + "-" + name,
  );
}

for (const [width, height] of [
  [1280, 720],
  [1440, 900],
  [1920, 1080],
] as const) {
  test(`keeps the Office usable at ${String(width)} × ${String(height)}`, async ({
    page,
  }) => {
    await page.setViewportSize({ width, height });
    await unlock(page);
    await expect(
      page.getByRole("heading", { name: "Dashboard" }),
    ).toBeVisible();
    await page.evaluate(() => {
      history.pushState(null, "", "/office/unknown");
      dispatchEvent(new PopStateEvent("popstate"));
    });
    await expect(
      page.getByRole("heading", { name: "Office page unavailable" }),
    ).toBeVisible();
    await page.goto("/office/trades");
    const first = page.getByRole("combobox", { name: "Team 1", exact: true });
    await first.selectOption("BOS");
    await page
      .getByRole("combobox", { name: "Team 2", exact: true })
      .selectOption("PHI");
    const player = page.locator(".trade-asset-row input").first();
    await expect(player).toBeEnabled();
    await first.focus();
    for (
      let i = 0;
      i < 5 && !(await player.evaluate((el) => el === document.activeElement));
      i++
    )
      await page.keyboard.press("Tab");
    await expect(player).toBeFocused();
    await expect
      .poll(() =>
        player.evaluate((el) => {
          const box = el.getBoundingClientRect();
          return (
            document.elementFromPoint(
              box.x + box.width / 2,
              box.y + box.height / 2,
            ) === el
          );
        }),
      )
      .toBe(true);
    await checkLayout(page, "trade focus");

    const entries = regular.transactions.slice(0, 30).map((entry) => ({
      ...entry,
      rolledBackById: null,
      revertsId: null,
      hasSnapshot: false,
      recoverable: false,
      actorNote: null,
      before: null,
      after: null,
    }));
    const [latest] = entries;
    if (!latest) throw new Error("The recording has no audit entries");
    await record(page, "admin/audit", {
      entries,
      latestId: latest.id,
      nextOffset: null,
    });
    await page.goto("/office/audit");
    const table = page.getByRole("region", { name: "League Office changes" });
    await expect(table.locator("tbody tr")).toHaveCount(30);
    await table.scrollIntoViewIfNeeded();
    await table.evaluate((el) => {
      el.scrollTop = el.scrollHeight;
    });
    await expect(table.locator("tbody tr").last()).toBeInViewport();
    await expect(table.locator("thead th").first()).toBeInViewport();
    await checkLayout(page, "audit");

    const status = { ...regular.status, phase: "FREE_AGENCY" };
    await record(page, "admin/overview", {
      status,
      pendingTrades: 0,
      pendingBids: 1,
      lastSimulation: null,
      audit: [],
    });
    const [listing] = regular.freeAgents.freeAgents;
    if (!listing) throw new Error("The fixture needs a free agent to bid on.");
    const freeAgents = [
      {
        ...listing,
        player: {
          ...listing.player,
          openingSalaryCost: listing.player.salaryCost,
          activeSalaryCost: null,
        },
        status: "AVAILABLE",
        bidRound: 1,
        attemptsUsed: { SEA: 1 },
        bids: [
          {
            id: 1,
            team: "SEA",
            attempt: 1,
            salaryCost: 1,
            status: "PENDING",
            valid: true,
            capRoomAfter: 32,
            createdAt: "2027-07-01T00:00:00Z",
            decidedAt: null,
            notes:
              "The delegate confirmed the proposed salary for this season and requested that staff review the revised paperwork.",
          },
        ],
      },
    ] satisfies OfficeFreeAgent[];
    await record(page, "admin/free-agents", { seasonYear: 2026, freeAgents });
    await page.goto("/office/free-agency");
    const award = page.getByRole("button", { name: "Award", exact: true });
    await award.scrollIntoViewIfNeeded();
    await expect(award).toBeInViewport({ ratio: 1 });
    await checkLayout(page, "bids");

    status.phase = "PLAYOFFS";
    status.simDay = 176;
    const game = {
      ...regular.gameDetails["49"].game,
      day: 212,
      stage: "PLAYOFFS",
      revealed: false,
    };
    await record(page, "status", status);
    await record(page, "admin/playoffs", { seasonYear: 2026, games: [game] });
    await record(page, "admin/simulate/preview", {
      mode: "NEXT_GAME",
      planVersion: "a".repeat(64),
      gameCount: 0,
      fromDay: 213,
      toDay: 213,
      upperBound: false,
    });
    await record(page, "admin/simulate/4", {
      id: 4,
      status: "RUNNING",
      gameCount: 10,
      completedGames: 0,
      completedBatches: 0,
      upperBound: true,
      fromDay: 213,
      toDay: 220,
      mode: "FINISH_PLAYOFFS",
      gameIds: [],
      auditId: null,
      stage: null,
      injuries: null,
      completion: null,
      error: null,
    });
    await page.evaluate(() => {
      sessionStorage.setItem("league-office-simulation-job", "4");
    });
    await page.goto("/office/simulate");
    await expect(page.locator(".status-strip")).toContainText("Public day 176");
    await expect(page.getByText(/Simulated through day 212/)).toBeVisible();
    const progress = page.getByRole("progressbar");
    await progress.scrollIntoViewIfNeeded();
    await expect(progress).toBeInViewport({ ratio: 1 });
    await expect(progress).toHaveAccessibleName(/0 batches processed/);
    await expect(progress).toHaveCSS(
      "background-image",
      /repeating-linear-gradient/,
    );
    await checkLayout(page, "simulation");
  });
}
