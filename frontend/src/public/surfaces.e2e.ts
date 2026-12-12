import assert from "node:assert/strict";
import { expect, test, type Locator, type Page } from "@playwright/test";
import regular from "../api/fixtures/regular.json" with { type: "json" };
import playoffs from "../api/fixtures/playoffs.json" with { type: "json" };

const box = regular.gameDetails["49"];

async function boundsOf(locator: Locator) {
  const bounds = await locator.boundingBox();
  assert(bounds, `Expected a layout box for ${locator.toString()}.`);
  return bounds;
}

async function record(page: Page, path: string, json: unknown) {
  await page.route(
    (url) => url.pathname === `/api${path}`,
    (route) => route.fulfill({ json }),
  );
}

test("gives the More sheet native focus, searches at tablet width, and switches standings semantics", async ({
  page,
}) => {
  await page.setViewportSize({ width: 768, height: 900 });
  await record(page, "/standings", regular.standings);
  await record(page, "/teams", regular.teams);
  await page.route("**/api/players*", (route) => {
    const query = new URL(route.request().url()).searchParams.get("q");
    return route.fulfill({
      json: {
        players:
          query === "Jayson"
            ? [regular.playerProfiles["jayson-tatum"].player]
            : [],
        nextOffset: null,
      },
    });
  });
  await page.goto("/standings");

  const panel = page.getByRole("tabpanel");
  await expect(panel).toHaveCount(1);
  await expect(panel).toHaveAccessibleName("Eastern");
  await page.getByRole("tab", { name: "Eastern" }).press("ArrowLeft");
  await expect(page.getByRole("tab", { name: "Western" })).toBeFocused();
  await expect(panel).toHaveAccessibleName("Western");
  await page.getByRole("button", { name: "Division", exact: true }).click();
  await expect(page).toHaveURL(/conference=WEST&view=division/);
  await page.reload();
  await expect(panel).toHaveAccessibleName("Western");
  await expect(page.getByRole("button", { name: "Division" })).toHaveAttribute(
    "aria-pressed",
    "true",
  );
  await page.goBack();
  await expect(
    page.getByRole("button", { name: "Conference" }),
  ).toHaveAttribute("aria-pressed", "true");

  const more = page.getByRole("button", { name: "More", exact: true });
  await more.press("Enter");
  const drawer = page.getByRole("dialog", { name: "League navigation" });
  await expect(drawer.getByRole("button", { name: "Close" })).toBeFocused();
  await page.keyboard.press("Escape");
  await expect(drawer).toBeHidden();
  await expect(more).toBeFocused();

  await more.press("Enter");
  await drawer.getByRole("searchbox").fill(" Jayson ");
  await drawer.getByRole("button", { name: "Search", exact: true }).click();
  await expect(drawer).toBeHidden();
  await expect(page.getByRole("main")).toBeFocused();
  await expect(page).toHaveURL(/\/players\?q=Jayson$/);
  await expect(page.getByRole("link", { name: "Jayson Tatum" })).toBeVisible();

  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goBack();
  await expect(
    page.getByRole("heading", { name: "Eastern Conference" }),
  ).toBeVisible();
  await expect(
    page.getByRole("heading", { name: "Western Conference" }),
  ).toBeVisible();
  await expect(page.getByRole("tabpanel")).toHaveCount(0);
  await expect(page.getByRole("tablist")).toHaveCount(0);
});

test("renders one connected bracket on desktop and round tabs on a phone", async ({
  page,
}) => {
  const fixture = playoffs.playoffs;
  const first = fixture.series[0];
  const semifinal = fixture.series.find((item) => item.slot === "E-SF1");
  if (!first || !semifinal)
    throw new Error("The playoffs fixture is missing its opener or semifinal.");
  await record(page, "/playoffs", fixture);
  await page.goto("/playoffs");
  const opener = page.getByRole("article", {
    name: `${first.higherSeedTeam} versus ${first.lowerSeedTeam}`,
  });
  await expect(opener).toHaveCount(1);
  await expect(
    opener.locator("strong").first().filter({ hasText: "4" }),
  ).toBeVisible();
  await expect(
    opener.getByRole("img", { name: "Series winner" }),
  ).toBeAttached();
  const semi = page.getByRole("article", {
    name: `${semifinal.higherSeedTeam} versus ${semifinal.lowerSeedTeam}`,
  });
  await expect(semi).toBeVisible();
  await checkBracket(page, 1);
  for (const prefix of ["E", "W"]) {
    const group = page
      .getByRole("heading", {
        name:
          prefix === "E"
            ? "Eastern Conference play-in"
            : "Western Conference play-in",
      })
      .locator("..");
    const games = fixture.playIn.filter((game) =>
      game.playInSlot.startsWith(prefix),
    );
    await expect(group.getByRole("link")).toHaveCount(3);
    for (const [i, game] of games.entries()) {
      await expect(group.getByRole("link").nth(i)).toHaveAttribute(
        "href",
        `/games/${String(game.id)}`,
      );
      const name = [/Seeds 7–8/, /Seeds 9–10/, /Eighth-seed game/][i];
      if (!name) throw new Error("Unexpected play-in game.");
      await expect(group.getByRole("link").nth(i)).toHaveAccessibleName(name);
    }
  }
  await expect(page.getByRole("tablist")).toHaveCount(0);

  await page.setViewportSize({ width: 390, height: 844 });
  await expect(opener).toHaveCount(1);
  await expect(semi).toBeHidden();
  await page.getByRole("tab", { name: "Semifinals", exact: true }).click();
  await expect(semi).toBeVisible();
  await expect(semi.getByRole("img", { name: "Series winner" })).toHaveCount(1);
  await expect(page).toHaveURL(/round=CONFERENCE_SEMIFINALS/);
  await page.reload();
  await expect(semi).toBeVisible();
  await expect(page.getByRole("tabpanel").getByRole("heading")).toHaveText([
    "Eastern Conference",
    "Western Conference",
  ]);
  await semi.getByRole("button", { name: /View games/ }).press("Enter");
  const [game] = semifinal.games;
  if (!game) throw new Error("Expected a semifinal game in the recording.");
  await expect(semi.getByRole("link").first()).toHaveAttribute(
    "href",
    "/games/" + String(game.id),
  );
  await page.keyboard.press("Escape");
  await page.goBack();
  await expect(opener).toBeVisible();
});

test("guards theme storage and loads exact routes with recoverable chunk failures", async ({
  page,
}) => {
  await page.emulateMedia({ colorScheme: "light" });
  await page.addInitScript(() => {
    Object.defineProperty(window, "localStorage", {
      get: () => {
        throw new DOMException("Storage is blocked", "SecurityError");
      },
    });
  });
  await page.goto("/schedule?day=1");
  await expect(page.getByRole("heading", { name: "Schedule" })).toBeVisible();
  await expect(page.locator("html")).toHaveAttribute("data-theme", "light");
  await page.getByRole("button", { name: "Dark mode" }).click();
  await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");

  await page.goto("/screen");
  await expect(
    page.getByRole("heading", { name: "League standings" }),
  ).toBeVisible();
  await page.evaluate(() => {
    history.pushState(null, "", "/SCREEN/draft/unknown");
    dispatchEvent(new PopStateEvent("popstate"));
  });
  await expect(
    page.getByRole("heading", { name: "Projector view unavailable" }),
  ).toBeVisible();
  await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");

  const chunk = /\/assets\/routes-[^/]+\.js$/;
  const failChunk = async (route: import("@playwright/test").Route) => {
    await route.abort();
  };
  await page.route(chunk, failChunk);
  await page.goto("/screen/standings");
  const reload = page.getByRole("button", { name: "Reload page" });
  await expect(reload).toBeVisible();
  await page.unroute(chunk, failChunk);
  await reload.click();
  await expect(
    page.getByRole("heading", { name: "League standings" }),
  ).toBeVisible();
});

test("keeps box-score headers pinned and popularity notes readable on a narrow screen", async ({
  page,
}) => {
  await record(page, "/games/49", {
    ...box,
    away: {
      ...box.away,
      lines: Array.from({ length: 32 }, (_, index) => ({
        ...box.away.lines[index % box.away.lines.length],
        playerSlug: `player-${String(index)}`,
        isStarter: index < 5,
      })),
    },
  });
  await record(page, "/popularity", {
    value: 53,
    nextOffset: null,
    history: [
      {
        id: 1,
        seasonYear: 2026,
        previousValue: 50,
        newValue: 53,
        createdAt: "2026-12-11T12:00:00Z",
        reason: "A".repeat(1000),
      },
    ],
  });
  await page.setViewportSize({ width: 320, height: 650 });
  await page.goto("/games/49");
  const table = page.getByRole("region", {
    name: `${box.away.team} box score`,
    exact: true,
  });
  await expect(table).toBeVisible();
  const position = await table.evaluate((element) => {
    const heading = element.querySelector("thead th");
    if (!heading) throw new Error("Expected a box score header.");
    (element as HTMLElement).focus();
    const before = heading.getBoundingClientRect();
    element.scrollTo(160, 160);
    const after = heading.getBoundingClientRect();
    return {
      deltaX: after.x - before.x,
      deltaY: after.y - before.y,
      top: element.scrollTop,
      left: element.scrollLeft,
      outline: getComputedStyle(element).outlineWidth,
    };
  });
  expect(position).toMatchObject({
    deltaX: 0,
    deltaY: 0,
    top: 160,
    outline: "2px",
  });
  expect(position.left).toBeGreaterThan(0);
  const margin = box.game.awayScore - box.game.homeScore;
  await expect(page.locator("tfoot tr td:last-child")).toHaveText(
    [margin, -margin].map((value) =>
      value > 0 ? "+" + String(value) : String(value),
    ),
  );
  await table.evaluate((element) => {
    element.scrollLeft = element.scrollWidth;
  });
  for (const label of ["Starters", "Bench", /DNP ·/]) {
    const item = table.getByText(label).first();
    const bounds = await boundsOf(table);
    const rect = await boundsOf(item);
    expect(rect.x).toBeGreaterThanOrEqual(bounds.x);
    expect(rect.x + rect.width).toBeLessThanOrEqual(bounds.x + bounds.width);
  }
  await page.goto("/popularity");
  await expect(page.getByText("A".repeat(1000)).first()).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(
    320,
  );
  await expect(page.locator(".popularity-axis span").first()).toHaveCSS(
    "font-size",
    "12px",
  );
});

test("uses readable chip colors and visible focus in both themes", async ({
  page,
}) => {
  const fixture = regular.standings;
  const [east, west] = fixture.conferences;
  if (!east || !west)
    throw new Error("The standings fixture needs both conferences.");
  const replacement = east.teams.findIndex(({ team }) => team !== "BOS");
  await record(page, "/standings", {
    ...fixture,
    conferences: [
      {
        ...east,
        teams: east.teams.map((row, index) =>
          index === replacement ? { ...row, team: "ZZZ", streak: "W1" } : row,
        ),
      },
      west,
    ],
  });
  await record(page, "/teams", regular.teams);
  await page.goto("/standings");
  const fallback = page.getByText("ZZZ", { exact: true });
  const normal = page
    .locator(".team-chip")
    .filter({ hasText: /^BOS$/ })
    .first();
  for (const theme of ["dark", "light"]) {
    await expect(page.locator("html")).toHaveAttribute("data-theme", theme);
    for (const chip of [fallback, normal]) {
      const contrast = await chip.evaluate((element) => {
        const style = getComputedStyle(element);
        function luminance(color: string) {
          const [r, g, b] = color.match(/\d+/g) ?? [];
          if (r === undefined || g === undefined || b === undefined)
            throw new Error(`Expected an RGB color, received ${color}.`);
          function linearize(channel: string) {
            const value = Number(channel) / 255;
            return value <= 0.04045
              ? value / 12.92
              : ((value + 0.055) / 1.055) ** 2.4;
          }
          return (
            0.2126 * linearize(r) +
            0.7152 * linearize(g) +
            0.0722 * linearize(b)
          );
        }
        const a = luminance(style.color);
        const b = luminance(style.backgroundColor);
        return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
      });
      expect(contrast).toBeGreaterThanOrEqual(4.5);
    }
    const search = page.getByRole("searchbox", { name: "Search players" });
    await search.press("Tab");
    await page.keyboard.press("Shift+Tab");
    await expect(search).toBeFocused();
    await expect(search).toHaveCSS("outline-width", "2px");
    if (theme === "dark")
      await page.getByRole("button", { name: "Light mode" }).click();
  }
  const winRow = page.getByRole("row").filter({ has: fallback });
  await winRow.hover();
  await expect(winRow.getByText("W1")).toHaveCSS("color", "rgb(11, 120, 75)");
  await expect(winRow.getByText("W1").locator("..")).toHaveCSS(
    "background-color",
    "rgb(237, 234, 226)",
  );
});

test("uses the stage default before applying a team and reads historical standings for that season", async ({
  page,
}) => {
  await page.setViewportSize({ width: 390, height: 844 });
  const seen: URLSearchParams[] = [];
  const game = { ...box.game, seasonYear: 2026, day: 150, stage: "PLAYOFFS" };
  await page.route(
    (url) => url.pathname === "/api/schedule",
    (route) => {
      const params = new URL(route.request().url()).searchParams;
      seen.push(params);
      return route.fulfill({
        json: {
          seasonYear: 2026,
          day: 150,
          nextOffset: null,
          games: [game, { ...game, id: 100, homeTeam: "MIN", awayTeam: "PHI" }],
        },
      });
    },
  );
  const standings = regular.standings;
  await page.route(
    (url) => url.pathname === "/api/standings",
    (route) => {
      const season = new URL(route.request().url()).searchParams.get("season");
      return route.fulfill({
        json: { ...standings, seasonYear: season ? Number(season) : 2027 },
      });
    },
  );
  await record(page, "/teams", regular.teams);
  await page.goto(`/schedule?team=${game.homeTeam}&stage=PLAYOFFS&season=2026`);
  await expect(page.getByRole("spinbutton", { name: "Day" })).toHaveValue(
    "150",
  );
  const tile = page.getByRole("link", {
    name: new RegExp(
      `^${game.awayTeam} ${String(game.awayScore)}, ${game.homeTeam} ${String(game.homeScore)}\\. Final`,
    ),
  });
  await expect(tile).toBeVisible();
  await expect(tile.getByText(/^[0-9]+–[0-9]+$/)).toHaveCount(2);
  await expect(page.getByText(/2026–27 · Matchups/)).toBeVisible();
  await expect(page.locator(".score-tile")).toHaveCount(1);
  expect(seen.map((params) => Object.fromEntries(params))).toEqual([
    { season: "2026", stage: "PLAYOFFS" },
  ]);
});

test("keeps a pending day across a poll and steps from the edited day", async ({
  page,
}) => {
  let day = 1;
  await page.clock.install();
  await page.route("**/api/schedule*", (route) =>
    route.fulfill({
      json: {
        seasonYear: 2026,
        day,
        games: [box.game],
        nextOffset: null,
      },
    }),
  );
  await page.goto("/schedule");
  const group = page.getByRole("group", { name: "Day stepper" });
  const field = group.getByRole("spinbutton");
  await expect(field).toHaveValue("1");
  await field.fill("4");
  day = 2;
  const refresh = page.waitForResponse("**/api/schedule");
  await page.clock.fastForward(16_000);
  await refresh;
  await expect(field).toHaveValue("4");
  await group.getByLabel("Next day").click();
  await expect(page).toHaveURL(/day=5$/);
  await field.fill("2");
  await group.getByLabel("Previous day").click();
  await expect(page).toHaveURL(/day=1$/);
  await expect(group.getByLabel("Previous day")).toBeDisabled();
});

test("leaves focus on Search when a slow page arrives and rejects invalid shared searches", async ({
  page,
}) => {
  const requests: URLSearchParams[] = [];
  let release!: () => void;
  const gate = new Promise<void>((resolve) => {
    release = resolve;
  });
  await page.route("**/api/players?*", async (route) => {
    const params = new URL(route.request().url()).searchParams;
    requests.push(params);
    if (params.get("offset") === "24") await gate;
    await route.fulfill({
      json: { players: regular.players.slice(0, 24), nextOffset: 24 },
    });
  });
  await page.goto("/players?pool=bad&position=bad&q=" + "é".repeat(41));
  await expect(page.getByRole("alert")).toHaveText(/80 bytes/);
  await expect(page).toHaveURL(/players\?q=/);
  expect(requests).toHaveLength(0);
  const field = page.getByRole("searchbox", { name: "Search", exact: true });
  await field.clear();
  await page.getByRole("button", { name: "Next", exact: true }).click();
  await expect.poll(() => requests.at(-1)?.get("offset")).toBe("24");
  await field.focus();
  release();
  await expect(page.getByText("25–48")).toBeVisible();
  await expect(field).toBeFocused();
  expect(
    requests.some((params) => params.has("pool") || params.has("position")),
  ).toBe(false);
});

async function checkBracket(page: Page, stroke: number) {
  await expect(page.locator(".series-card")).toHaveCount(15);
  await page.evaluate(() => document.fonts.ready);
  const final = await page.locator(".bracket-final article").boundingBox();
  if (!final) throw new Error("The final has no layout box.");
  for (const side of ["E", "W"]) {
    const slots = page.locator(`[data-side="${side}"] .bracket-slot`);
    const boxes = await slots.evaluateAll((elements) =>
      elements.map((e) => {
        const card = e.querySelector("article");
        if (!card) throw new Error("Expected a series in each bracket slot.");
        const rect = card.getBoundingClientRect();
        const line = getComputedStyle(e, "::after");
        return {
          x: rect.x,
          y: rect.y + rect.height / 2,
          vertical:
            parseFloat(line.borderLeftWidth) +
            parseFloat(line.borderRightWidth),
          horizontal:
            parseFloat(line.borderTopWidth) +
            parseFloat(line.borderBottomWidth),
        };
      }),
    );
    for (const [a, b, next] of [
      [0, 1, 4],
      [2, 3, 5],
      [4, 5, 6],
    ] as const) {
      const earlier = boxes[a];
      const later = boxes[b];
      const winner = boxes[next];
      if (!earlier || !later || !winner)
        throw new Error("The bracket is missing a series.");
      expect(Math.abs(winner.y - (earlier.y + later.y) / 2)).toBeLessThan(1);
      expect((winner.x - earlier.x) * (side === "E" ? 1 : -1)).toBeGreaterThan(
        0,
      );
      for (const box of [earlier, later])
        expect(box).toMatchObject({ vertical: stroke, horizontal: stroke });
    }
    const conferenceFinal = boxes[6];
    if (!conferenceFinal)
      throw new Error("The bracket is missing the conference final.");
    expect(
      Math.abs(conferenceFinal.y - final.y - final.height / 2),
    ).toBeLessThan(1);
    expect(conferenceFinal.horizontal).toBe(stroke);
  }
}

test("aligns the projector bracket with scaled connectors", async ({
  page,
}) => {
  await record(page, "/playoffs", playoffs.playoffs);
  await page.goto("/screen/bracket");
  for (const width of [1920, 1280]) {
    await page.setViewportSize({ width, height: (width * 9) / 16 });
    await checkBracket(page, 2);
  }
});

test.describe("touch layouts", () => {
  test.use({ hasTouch: true });
  test("keeps complete player cards and focused filters visible at narrow widths", async ({
    page,
  }) => {
    await page.goto("/players");
    const cards = page.locator(".player-grid .player-portrait");
    await expect(cards).toHaveCount(24);
    await page.evaluate(() => document.fonts.ready);
    for (const width of [324, 360, 480, 640, 768, 1024]) {
      await page.setViewportSize({ width, height: 800 });
      const search = page.getByRole("searchbox", {
        name: "Search",
        exact: true,
      });
      await search.press("Tab");
      const team = page.getByRole("combobox", { name: "Team", exact: true });
      await expect(team).toBeFocused();
      expect(
        await team.evaluate((e) => {
          const box = e.getBoundingClientRect();
          return (
            document.elementFromPoint(
              box.x + box.width / 2,
              box.y + box.height / 2,
            ) === e
          );
        }),
      ).toBe(true);
      expect(
        await cards.evaluateAll((items) =>
          items.every((card) => {
            const bottom = card.getBoundingClientRect().bottom;
            return [".salary-cost", ".badge"].every((item) => {
              const element = card.querySelector(item);
              return (
                element !== null &&
                element.getBoundingClientRect().bottom <= bottom
              );
            });
          }),
        ),
      ).toBe(true);
    }
    await page.setViewportSize({ width: 320, height: 750 });
    await page.goto("/players/giannis-antetokounmpo");
    await expect(page.locator(".player-portrait dd")).toHaveCount(6);
    await page.evaluate(() => document.fonts.ready);
    const card = await boundsOf(page.locator(".player-portrait"));
    const metric = await boundsOf(page.locator(".player-portrait dd").last());
    expect(metric.y + metric.height).toBeLessThan(card.y + card.height);
    await page.goto("/players/tyrone-jamison-jr");
    await expect(
      page.getByRole("link", { name: "Player history source" }),
    ).toBeVisible();
    expect(
      await page.evaluate(() => document.documentElement.scrollWidth),
    ).toBe(320);
  });

  test("keeps streaks visible and aligns long team names with their scores", async ({
    page,
  }) => {
    await page.setViewportSize({ width: 320, height: 760 });
    await record(page, "/standings", {
      ...regular.standings,
      conferences: regular.standings.conferences.map((group) => ({
        ...group,
        teams: group.teams.map((row) => ({
          ...row,
          wins: 40,
          losses: 21,
          gamesBack: 12.5,
          streak: "W12",
        })),
      })),
    });
    await page.goto("/standings");
    const table = page.getByRole("table");
    const area = await boundsOf(table.locator(".."));
    const streak = await boundsOf(
      table.getByRole("columnheader", { name: "Strk" }),
    );
    expect(streak.x + streak.width).toBeLessThanOrEqual(area.x + area.width);
    await record(page, "/games/49", {
      ...box,
      game: { ...box.game, homeTeam: "MIN", awayTeam: "PHI" },
    });
    await page.goto("/games/49");
    await expect(page.getByText("Minnesota Timberwolves")).toBeVisible();
    await page.evaluate(() => document.fonts.ready);
    const panel = await boundsOf(page.locator(".game-scorebug"));
    for (const selector of [".team-chip", ".game-scorebug-score"]) {
      const items = page.locator(".game-scorebug " + selector);
      const left = await boundsOf(items.first());
      const right = await boundsOf(items.last());
      expect(left.y).toBeCloseTo(right.y, 0);
      expect(left.x).toBeGreaterThan(panel.x);
      expect(right.x + right.width).toBeLessThan(panel.x + panel.width);
    }
  });
});
