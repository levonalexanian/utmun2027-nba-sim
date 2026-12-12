import { expect, test, type Page } from "@playwright/test";
import regular from "../api/fixtures/regular.json" with { type: "json" };
import playoffs from "../api/fixtures/playoffs.json" with { type: "json" };

const box = regular.gameDetails["49"];

async function record(page: Page, path: string, json: unknown) {
  await page.route((url) => url.pathname === `/api${path}`, (route) => route.fulfill({ json }));
}

test("gives the More sheet native focus, searches at tablet width, and switches standings semantics", async ({ page }) => {
  await page.setViewportSize({ width: 768, height: 900 });
  await record(page, "/standings", regular.standings);
  await record(page, "/teams", regular.teams);
  await record(page, "/players", { players: [regular.playerProfiles["jayson-tatum"].player], nextOffset: null });
  await page.goto("/standings");

  const panel = page.getByRole("tabpanel");
  await expect(panel).toHaveCount(1);
  await expect(panel).toHaveAccessibleName("Eastern");
  await page.getByRole("tab", { name: "Eastern" }).press("ArrowLeft");
  await expect(page.getByRole("tab", { name: "Western" })).toBeFocused();
  await expect(panel).toHaveAccessibleName("Western");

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
  await expect(page.getByRole("heading", { name: "Eastern Conference" })).toBeVisible();
  await expect(page.getByRole("heading", { name: "Western Conference" })).toBeVisible();
  await expect(page.getByRole("tabpanel")).toHaveCount(0);
  await expect(page.getByRole("tablist")).toHaveCount(0);
});

test("renders one connected bracket on desktop and round tabs on a phone", async ({ page }) => {
  const fixture = playoffs.playoffs;
  const first = fixture.series[0];
  const semifinal = {
    ...first, id: 900, slot: "E-SF2", round: "CONFERENCE_SEMIFINALS", higherSeedTeam: "TOR", lowerSeedTeam: "NYK",
    higherSeedWins: 1, lowerSeedWins: 0, winnerTeam: null, revealed: false,
  };
  await record(page, "/playoffs", { ...fixture, series: [{ ...first, higherSeedWins: 4, lowerSeedWins: 2, winnerTeam: first.higherSeedTeam, revealed: true }, semifinal] });
  await page.goto("/playoffs");
  const opener = page.getByRole("article", { name: `${first.higherSeedTeam} versus ${first.lowerSeedTeam}` });
  await expect(opener).toHaveCount(1);
  await expect(opener.getByText("4", { exact: true })).toBeVisible();
  await expect(opener.getByRole("img", { name: "Series winner" })).toBeAttached();
  const semi = page.getByRole("article", { name: "TOR versus NYK" });
  await expect(semi).toBeVisible();
  const [firstBounds, semiBounds] = await Promise.all([opener.boundingBox(), semi.boundingBox()]);
  expect(semiBounds!.y).toBeGreaterThan(firstBounds!.y);
  await expect(page.getByRole("tablist")).toHaveCount(0);

  await page.setViewportSize({ width: 390, height: 844 });
  await expect(opener).toHaveCount(1);
  await expect(semi).toBeHidden();
  await page.getByRole("tab", { name: "Semifinals", exact: true }).click();
  await expect(semi).toBeVisible();
  await expect(semi.getByRole("img", { name: "Series winner" })).toHaveCount(0);
});

test("guards theme storage and loads exact routes with recoverable chunk failures", async ({ page }) => {
  await page.emulateMedia({ colorScheme: "light" });
  await page.addInitScript(() => {
    Object.defineProperty(window, "localStorage", { get: () => { throw new DOMException("Storage is blocked", "SecurityError"); } });
  });
  await page.goto("/schedule?day=1");
  await expect(page.getByRole("heading", { name: "Schedule" })).toBeVisible();
  await expect(page.locator("html")).toHaveAttribute("data-theme", "light");
  await page.getByRole("button", { name: "Dark mode" }).click();
  await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");

  await page.goto("/screen");
  await expect(page.getByRole("heading", { name: "League standings" })).toBeVisible();
  await page.evaluate(() => {
    history.pushState(null, "", "/SCREEN/draft/unknown");
    dispatchEvent(new PopStateEvent("popstate"));
  });
  await expect(page.getByRole("heading", { name: "Projector view unavailable" })).toBeVisible();
  await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");

  const chunk = /\/assets\/routes-[^/]+\.js$/;
  const failChunk = async (route: import("@playwright/test").Route) => { await route.abort(); };
  await page.route(chunk, failChunk);
  await page.goto("/screen/standings");
  const reload = page.getByRole("button", { name: "Reload page" });
  await expect(reload).toBeVisible();
  await page.unroute(chunk, failChunk);
  await reload.click();
  await expect(page.getByRole("heading", { name: "League standings" })).toBeVisible();
});

test("keeps box-score headers pinned and popularity notes readable on a narrow screen", async ({ page }) => {
  await record(page, "/games/49", {
    ...box,
    away: { ...box.away, lines: Array.from({ length: 32 }, (_, index) =>
      ({ ...box.away.lines[index % box.away.lines.length], playerSlug: `player-${index}`, isStarter: index < 5 })) },
  });
  await record(page, "/popularity", { value: 53, nextOffset: null, history: [
    { id: 1, previousValue: 50, newValue: 53, createdAt: "2026-12-11T12:00:00Z", reason: "A".repeat(1000) },
  ] });
  await page.setViewportSize({ width: 320, height: 650 });
  await page.goto("/games/49");
  const table = page.getByRole("region", { name: `${box.away.team} box score`, exact: true });
  await expect(table).toBeVisible();
  const position = await table.evaluate((element) => {
    const heading = element.querySelector("thead th")!;
    (element as HTMLElement).focus();
    const before = heading.getBoundingClientRect();
    element.scrollTo(160, 160);
    const after = heading.getBoundingClientRect();
    return { deltaX: after.x - before.x, deltaY: after.y - before.y, top: element.scrollTop, left: element.scrollLeft,
      outline: getComputedStyle(element).outlineWidth };
  });
  expect(position).toMatchObject({ deltaX: 0, deltaY: 0, top: 160, outline: "2px" });
  expect(position.left).toBeGreaterThan(0);
  await expect(page.locator("tfoot tr td:last-child")).toHaveText(["+25", "-25"]);
  await table.evaluate((element) => { element.scrollLeft = element.scrollWidth; });
  for (const label of ["Starters", "Bench", /DNP ·/]) {
    const item = table.getByText(label).first();
    const bounds = (await table.boundingBox())!;
    const rect = (await item.boundingBox())!;
    expect(rect.x).toBeGreaterThanOrEqual(bounds.x);
    expect(rect.x + rect.width).toBeLessThanOrEqual(bounds.x + bounds.width);
  }
  await page.goto("/popularity");
  await expect(page.getByText("A".repeat(1000)).first()).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(320);
  await expect(page.locator(".popularity-axis span").first()).toHaveCSS("font-size", "12px");
});

test("uses readable chip colors and visible focus in both themes", async ({ page }) => {
  const fixture = regular.standings;
  const first = fixture.conferences[0].teams[0];
  await record(page, "/standings", { ...fixture, conferences: [
    { ...fixture.conferences[0], teams: [{ ...first, team: "ZZZ", streak: "W1" }, ...fixture.conferences[0].teams.slice(1)] },
    fixture.conferences[1],
  ] });
  await record(page, "/teams", regular.teams);
  await page.goto("/standings");
  const fallback = page.getByText("ZZZ", { exact: true });
  const normal = page.locator(".team-chip").filter({ hasText: /^BOS$/ }).first();
  for (const theme of ["dark", "light"]) {
    await expect(page.locator("html")).toHaveAttribute("data-theme", theme);
    for (const chip of [fallback, normal]) {
      const contrast = await chip.evaluate((element) => {
        const style = getComputedStyle(element);
        function luminance(color: string) {
          return color.match(/\d+/g)!.slice(0, 3).map(Number).map((value) => value / 255)
            .map((value) => value <= .04045 ? value / 12.92 : ((value + .055) / 1.055) ** 2.4)
            .reduce((total, value, index) => total + value * [.2126, .7152, .0722][index], 0);
        }
        const a = luminance(style.color);
        const b = luminance(style.backgroundColor);
        return (Math.max(a, b) + .05) / (Math.min(a, b) + .05);
      });
      expect(contrast).toBeGreaterThanOrEqual(4.5);
    }
    const search = page.getByRole("searchbox", { name: "Search players" });
    await search.press("Tab");
    await page.keyboard.press("Shift+Tab");
    await expect(search).toBeFocused();
    await expect(search).toHaveCSS("outline-width", "2px");
    if (theme === "dark") await page.getByRole("button", { name: "Light mode" }).click();
  }
  const winRow = page.getByRole("row").filter({ has: fallback });
  await winRow.hover();
  await expect(winRow.getByText("W1")).toHaveCSS("color", "rgb(11, 120, 75)");
  await expect(winRow.getByText("W1").locator("..")).toHaveCSS("background-color", "rgb(237, 234, 226)");
});

test("uses the stage default before applying a team and reads historical standings for that season", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  const seen: URLSearchParams[] = [];
  const game = { ...box.game, seasonYear: 2026, day: 150, stage: "PLAYOFFS" };
  await page.route((url) => url.pathname === "/api/schedule", (route) => {
    const params = new URL(route.request().url()).searchParams;
    seen.push(params);
    return route.fulfill({ json: { seasonYear: 2026, day: 150, nextOffset: null, games: [game, { ...game, id: 100, homeTeam: "MIN", awayTeam: "PHI" }] } });
  });
  const standings = regular.standings;
  await page.route((url) => url.pathname === "/api/standings", (route) => {
    const season = new URL(route.request().url()).searchParams.get("season");
    return route.fulfill({ json: { ...standings, seasonYear: season ? Number(season) : 2027 } });
  });
  await record(page, "/teams", regular.teams);
  await page.goto(`/schedule?team=${game.homeTeam}&stage=PLAYOFFS&season=2026`);
  await expect(page.getByRole("spinbutton", { name: "Day" })).toHaveValue("150");
  const tile = page.getByRole("link", { name: new RegExp(`^${game.awayTeam} ${game.awayScore}, ${game.homeTeam} ${game.homeScore}\\. Final`) });
  await expect(tile).toBeVisible();
  await expect(tile.getByText(/^[0-9]+–[0-9]+$/)).toHaveCount(2);
  await expect(page.getByText(/2026–27 · Matchups/)).toBeVisible();
  await expect(page.locator(".score-tile")).toHaveCount(1);
  expect(seen.map((params) => Object.fromEntries(params))).toEqual([
    { season: "2026", stage: "PLAYOFFS" },
  ]);
});

test("keeps a pending day across a poll and steps from the edited day", async ({ page }) => {
  let day = 1;
  await page.clock.install();
  await page.route("**/api/schedule*", (route) => route.fulfill({ json: {
    seasonYear: 2026, day, games: [box.game], nextOffset: null,
  } }));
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

test("leaves focus on Search when a slow page arrives and rejects invalid shared searches", async ({ page }) => {
  const requests: URLSearchParams[] = [];
  let release!: () => void;
  const gate = new Promise<void>((resolve) => { release = resolve; });
  await page.route("**/api/players?*", async (route) => {
    const params = new URL(route.request().url()).searchParams;
    requests.push(params);
    if (params.get("offset") === "24") await gate;
    await route.fulfill({ json: { players: regular.players.slice(0, 24), nextOffset: 24 } });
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
  expect(requests.some((params) => params.has("pool") || params.has("position"))).toBe(false);
});
