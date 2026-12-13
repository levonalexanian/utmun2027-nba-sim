import assert from "node:assert/strict";
import { expect, test } from "@playwright/test";
import playoffs from "../api/fixtures/playoffs.json" with { type: "json" };
import regular from "../api/fixtures/regular.json" with { type: "json" };

test.use({ viewport: { width: 1280, height: 720 } });

test("holds scores until release and keeps a full results board inside the canvas", async ({
  page,
}) => {
  const game = regular.gameDetails["49"].game;
  let revealed = false;
  await page.route(
    (url) => url.pathname === "/api/schedule",
    (route) =>
      route.fulfill({
        json: {
          seasonYear: game.seasonYear,
          day: 207,
          nextOffset: null,
          games: Array.from({ length: 16 }, (_, index) => ({
            ...game,
            id: index + 1,
            day: 207,
            homeScore: 109,
            awayScore: 104,
            overtimePeriods: 2,
            revealed,
          })),
        },
      }),
  );
  await page.goto("/screen/results?rotate=0.01");
  await expect(page.getByText("Day 207", { exact: true })).toBeVisible();
  await expect(
    page.getByText("Scores appear as the League Office releases the results."),
  ).toBeVisible();
  await expect(page.getByText("109", { exact: true })).toHaveCount(0);

  revealed = true;
  const scores = page.getByRole("article", { name: /Final in 2 overtimes/ });
  await expect(scores).toHaveCount(16);
  for (const score of await scores.all())
    await expect(score).toBeInViewport({ ratio: 1 });
  await expect(scores.last().getByText("109", { exact: true })).toBeInViewport({
    ratio: 1,
  });
  await expect(scores.first().getByText("Final · 2OT")).toBeVisible();
  await expect(page).toHaveURL(/\/screen\/results\?rotate=0.01$/);
});

for (const motion of ["reduce", "no-preference"] as const) {
  test(`holds queued lottery reveals through rotation with motion ${motion}`, async ({
    page,
  }) => {
    await page.emulateMedia({ reducedMotion: motion });
    const start = new Date("2026-10-20T12:00:00Z");
    await page.clock.install({ time: start });
    await page.clock.pauseAt(new Date(start.getTime() + 60_000));
    const draft = regular.draft;
    const slots = [
      { pickNumber: 16, team: "BOS" },
      { pickNumber: 15, team: "TOR" },
      { pickNumber: 14, team: "NYK" },
    ];
    let revealedCount = 1;
    await page.route("**/api/draft", (route) =>
      route.fulfill({
        json: {
          ...draft,
          picks: [],
          onTheClock: null,
          lottery: {
            ...draft.lottery,
            ran: true,
            total: 16,
            revealedCount,
            slots: slots.slice(0, revealedCount),
          },
        },
      }),
    );
    await page.goto("/screen/draft?rotate=6&room=main");
    const clock = page.locator(".screen-clock");
    const side = page.locator(".screen-draft-side");
    await expect
      .poll(async () => {
        await page.clock.runFor(100);
        return clock.getByText("Lottery reveal · No. 16").isVisible();
      })
      .toBe(true);
    await expect(clock.locator(".screen-reveal")).toHaveCSS(
      "animation-name",
      motion === "reduce" ? "none" : "reveal",
    );
    revealedCount = 3;
    await page.clock.fastForward(5000);
    await expect(clock.getByText("TOR")).toBeVisible();
    await expect(side).toContainText("2/16");
    await expect(side).not.toContainText("NYK");
    await page.clock.fastForward(2000);
    await expect(clock.getByText("TOR")).toBeVisible();
    await page.clock.fastForward(150);
    await expect(clock.getByText("NYK")).toBeVisible();
    await expect(side).toContainText("3/16");
    await page.clock.fastForward(2000);
    await expect(clock.getByText("NYK")).toBeVisible();
    await page.clock.fastForward(150);
    await expect(page).toHaveURL(/\/screen\/results\?rotate=6&room=main$/);
    await expect(
      page.getByRole("heading", { name: "Final scores" }),
    ).toBeVisible();
  });
}

test("pauses in the background and replaces history through all five boards", async ({
  page,
}) => {
  await page.clock.install();
  await page.goto("/screen?rotate=5&room=main");
  await expect(
    page.getByRole("heading", { name: "League standings" }),
  ).toBeVisible();
  const length = await page.evaluate(() => history.length);
  await page.evaluate(() => {
    Object.defineProperty(document, "hidden", {
      value: true,
      configurable: true,
    });
    document.dispatchEvent(new Event("visibilitychange"));
  });
  await page.clock.fastForward(11000);
  await expect(page).toHaveURL(/screen\?rotate=5&room=main$/);
  await page.evaluate(() => {
    Reflect.deleteProperty(document, "hidden");
    document.dispatchEvent(new Event("visibilitychange"));
  });
  for (const [path, name] of [
    ["bracket", "Playoff bracket"],
    ["draft", "Draft night"],
    ["results", "Final scores"],
    ["popularity", "League popularity"],
    ["standings", "League standings"],
  ] as const) {
    await page.clock.fastForward(5100);
    await expect(page).toHaveURL(
      new RegExp("/screen/" + path + "\\?rotate=5&room=main$"),
    );
    await expect(page.getByRole("heading", { name })).toBeVisible();
    expect(await page.evaluate(() => history.length)).toBe(length);
  }
});

test("groups play-in scores without revealing withheld results", async ({
  page,
}) => {
  await page.clock.install();
  const { playIn } = playoffs.playoffs;
  const [first] = playIn;
  if (!first) throw new Error("Expected a recorded play-in game.");
  let released = false;
  await page.route("**/api/playoffs", (route) =>
    route.fulfill({
      json: {
        seasonYear: 2026,
        series: [],
        playIn: released
          ? playIn
          : playIn.slice(0, 4).map((game) => ({ ...game, revealed: false })),
      },
    }),
  );
  await page.goto("/screen/bracket");
  await expect(page.getByRole("group", { name: /Scheduled/ })).toHaveCount(4);
  await expect(page.locator(".screen-playin")).not.toContainText(
    String(first.homeScore),
  );
  released = true;
  await page.clock.fastForward(5100);
  for (const [side, prefix] of [
    ["East", "E"],
    ["West", "W"],
  ] as const) {
    const games = playIn.filter((game) => game.playInSlot.startsWith(prefix));
    for (const [i, game] of games.entries()) {
      const label = ["Seeds 7–8", "Seeds 9–10", "Eighth-seed game"][i];
      if (!label) throw new Error("Unexpected play-in game.");
      const name = `${side} · ${label}. ${game.awayTeam} ${String(game.awayScore)}, ${game.homeTeam} ${String(game.homeScore)}. Final`;
      await expect(page.getByRole("group", { name })).toBeVisible();
    }
  }
});

test.describe("stale standings", () => {
  test.use({ hasTouch: true });
  test("keeps both legends above the retry banner at wide and 4:3 sizes", async ({
    page,
  }) => {
    await page.clock.install();
    let fail = false;
    for (const path of ["standings", "status"] as const) {
      await page.route("**/api/" + path, (route) =>
        route.fulfill(fail ? { status: 503 } : { json: regular[path] }),
      );
    }
    await page.goto("/screen/standings");
    await expect(page.locator(".screen-table tbody tr")).toHaveCount(32);
    await expect(page.locator(".status-strip")).toContainText("2026");
    fail = true;
    const failures = ["standings", "status"].map((path) =>
      page.waitForResponse("**/api/" + path),
    );
    await page.clock.fastForward(5500);
    await Promise.all(failures);
    await page.clock.fastForward(31000);
    await expect(page.getByText(/Updates interrupted/)).toHaveCount(2);
    for (const height of [720, 960]) {
      await page.setViewportSize({ width: 1280, height });
      const banner = await page.locator(".stale-notice").boundingBox();
      assert(banner, "Expected a visible stale notice.");
      const items = page.locator(
        ".screen-table tbody tr:last-child, .cutoff-legend",
      );
      await expect(items).toHaveCount(4);
      for (const item of await items.all()) {
        const rect = await item.boundingBox();
        assert(rect, "Expected a visible score card.");
        expect(rect.y + rect.height).toBeLessThanOrEqual(banner.y);
        await expect(item).toBeInViewport({ ratio: 1 });
      }
    }
  });
});

test("does not replay a withdrawn score while revalidating on remount", async ({
  page,
}) => {
  const game = regular.gameDetails["49"].game;
  let withdrawn = false;
  let release!: () => void;
  const gate = new Promise<void>((resolve) => {
    release = resolve;
  });
  await page.route("**/api/schedule*", async (route) => {
    if (withdrawn) await gate;
    await route.fulfill({
      json: {
        day: game.day,
        seasonYear: game.seasonYear,
        nextOffset: null,
        games: [{ ...game, revealed: !withdrawn }],
      },
    });
  });
  await page.goto("/screen/results");
  await expect(page.getByRole("article")).toBeVisible();
  for (const path of ["popularity", "results"]) {
    withdrawn = true;
    await page.evaluate((name) => {
      history.pushState(null, "", "/screen/" + name);
      dispatchEvent(new PopStateEvent("popstate"));
    }, path);
    await expect(
      page.getByRole("heading", {
        name: path === "results" ? "Final scores" : "League popularity",
      }),
    ).toBeVisible();
  }
  await expect(page.locator("main .skeleton").first()).toBeVisible();
  await expect(page.getByRole("article")).toHaveCount(0);
  release();
  await expect(page.getByText(/Scores appear as/)).toBeVisible();
});
