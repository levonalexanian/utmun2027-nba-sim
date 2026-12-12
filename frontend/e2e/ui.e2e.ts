import { expect, type Page } from "@playwright/test";
import { readdirSync } from "node:fs";
import { join } from "node:path";
import playoffs from "../src/api/fixtures/playoffs.json" with { type: "json" };
import regular from "../src/api/fixtures/regular.json" with { type: "json" };
import { teams } from "../src/teams";
import { test } from "./scenario";

async function ready(page: Page, path: string, selector: string) {
  await page.goto(path);
  await page.locator(selector).first().waitFor();
  await page.evaluate(() => document.fonts.ready);
}

async function visibleFocus(page: Page) {
  await expect
    .poll(() =>
      page.evaluate(() => {
        const el = document.activeElement;
        if (!el) return false;
        const rect = el.getBoundingClientRect();
        return [rect.left + 3, rect.right - 3].every((x) =>
          [rect.top + 3, rect.bottom - 3].every((y) =>
            el.contains(document.elementFromPoint(x, y)),
          ),
        );
      }),
    )
    .toBe(true);
}

test("ships cacheable fonts and a reload link without the replay bundle", async ({
  page,
}) => {
  const assets = readdirSync(join(import.meta.dirname, "../dist/assets"));
  expect(assets.filter((file) => file.endsWith(".woff2"))).toHaveLength(6);
  expect(assets.filter((file) => file.startsWith("mock-"))).toEqual([]);
  const request = page.waitForResponse((response) =>
    response.url().endsWith(".woff2"),
  );
  await ready(page, "/", "h1");
  expect((await request).headers()["cache-control"]).toContain("immutable");
  await page.reload();
  await page.locator("h1").waitFor();
  await page.evaluate(() => document.fonts.ready);
  const fonts = await page.evaluate(() =>
    (performance.getEntriesByType("resource") as PerformanceResourceTiming[])
      .filter(({ name }) => name.endsWith(".woff2"))
      .map(({ name, transferSize }) => ({ name, transferSize })),
  );
  expect(await page.evaluate(() => document.fonts.check("15px Inter"))).toBe(
    true,
  );
  for (const font of fonts) {
    expect(font.name).toContain("/assets/");
    expect(font.transferSize).toBe(0);
  }
  await page.route("**/assets/index-*.js", (route) => route.abort());
  await page.goto("/teams");
  await expect(page.getByRole("link", { name: "Reload page" })).toBeVisible();
});

test("syncs theme changes and resets search errors and values on navigation", async ({
  page,
  context,
}) => {
  const other = await context.newPage();
  await Promise.all([page.goto("/players?q=Jayson"), other.goto("/teams")]);
  await page.getByRole("button", { name: "Light mode" }).click();
  await expect(other.locator("html")).toHaveAttribute("data-theme", "light");
  await page.evaluate(() => {
    localStorage.clear();
  });
  await expect(other.locator("html")).toHaveAttribute("data-theme", "dark");
  await other.close();
  const search = page.locator(".nav-search input");
  await page.getByPlaceholder("Player name").fill("Baker");
  await expect(search).toHaveValue("Baker");
  await search.fill("x".repeat(81));
  await search.press("Enter");
  await expect(page.getByRole("alert")).toContainText("80 bytes");
  await page.getByRole("link", { name: "Schedule", exact: true }).click();
  await expect(search).toHaveValue("");
  await expect(page.getByRole("alert")).toHaveCount(0);
  await page.goBack();
  await page.setViewportSize({ width: 390, height: 700 });
  const more = page.getByRole("button", { name: "More", exact: true });
  const sheet = page.getByRole("dialog");
  await more.click();
  await expect(sheet.getByRole("searchbox")).toHaveValue("Baker");
  await sheet.getByRole("searchbox").fill("Tatum");
  await sheet.getByRole("searchbox").press("Enter");
  await expect(sheet).toBeHidden();
  await more.click();
  await page.goBack();
  await expect(sheet).toBeHidden();
  await expect(page).toHaveURL(/q=Baker/);
});

test("locks the page behind More and ignores modified navigation", async ({
  page,
}) => {
  await page.setViewportSize({ width: 390, height: 700 });
  await ready(page, "/teams", ".team-directory-row");
  const more = page.getByRole("button", { name: "More", exact: true });
  await page.evaluate(() => {
    scrollTo(0, 250);
  });
  await more.click();
  await page.mouse.move(160, 330);
  await page.mouse.wheel(0, 600);
  await expect(page.locator("html")).toHaveCSS("overflow", "hidden");
  await page.keyboard.press("Escape");
  expect(await page.evaluate(() => scrollY)).toBe(250);
  await expect(page.locator("html")).not.toHaveCSS("overflow", "hidden");
  await page.goto("/schedule?day=1");
  await more.click();
  const sheet = page.getByRole("dialog");
  const popup = page.context().waitForEvent("page");
  await sheet
    .getByRole("link", { name: "Players" })
    .click({ modifiers: ["ControlOrMeta"] });
  await (await popup).close();
  await sheet.getByRole("button", { name: "Close" }).click();
  const day = page.getByRole("spinbutton", { name: "Day" });
  await day.fill("3");
  await day.press("Enter");
  await expect(page).toHaveURL(/day=3/);
  await expect(day).toBeFocused();
  await more.click();
  await page.setViewportSize({ width: 1280, height: 720 });
  await expect(page.locator("dialog.more-sheet")).not.toHaveAttribute(
    "open",
    "",
  );
  await expect(page.locator("html")).not.toHaveCSS("overflow", "hidden");
});

test("keeps the full player card and popularity plot inside their panels", async ({
  page,
}) => {
  await page.route("**/api/popularity*", (route) =>
    route.fulfill({ json: regular.popularity }),
  );
  await ready(page, "/players?q=Williams", ".player-name");
  for (const width of [326, 480, 639, 1024, 1440]) {
    await page.setViewportSize({ width, height: 900 });
    if (width === 1440)
      await ready(
        page,
        "/players/nickeil-alexander-walker",
        ".player-portrait dl",
      );
    const clipped = await page
      .locator(".player-portrait")
      .evaluateAll((cards) =>
        cards
          .filter(
            (card) =>
              card.scrollHeight > card.clientHeight ||
              card.scrollWidth > card.clientWidth,
          )
          .map((card) => card.textContent),
      );
    expect(clipped, String(width)).toEqual([]);
  }
  await ready(page, "/popularity", ".popularity-chart svg");
  for (const width of [390, 1280, 1920]) {
    await page.setViewportSize({ width, height: 900 });
    expect(
      await page.locator(".popularity-chart").evaluate((chart) => {
        const svg = chart.querySelector("svg")?.getBoundingClientRect();
        if (!svg) return false;
        const bounds = chart.getBoundingClientRect();
        return svg.top >= bounds.top && svg.bottom <= bounds.bottom;
      }),
    ).toBe(true);
  }
});

test("keeps final records readable and moves the selection underline in forced colors", async ({
  page,
}) => {
  await page.route("**/api/standings", (route) =>
    route.fulfill({ json: playoffs.standings }),
  );
  await page.setViewportSize({ width: 1280, height: 720 });
  await ready(page, "/standings", ".stats-table a");
  const tables = page.locator(".table-scroll:visible");
  await expect(tables).toHaveCount(2);
  expect(
    await tables.evaluateAll((rows) =>
      rows.map((el) => el.scrollWidth - el.clientWidth),
    ),
  ).toEqual([0, 0]);
  await page.setViewportSize({ width: 320, height: 700 });
  await expect(tables).toHaveCount(1);
  const table = tables.first();
  expect(
    await table.evaluate((el) => {
      const header = el.querySelector("thead th:nth-child(7)");
      return (
        header !== null &&
        header.getBoundingClientRect().right <= el.getBoundingClientRect().right
      );
    }),
  ).toBe(true);
  await table.evaluate((el) => {
    el.scrollLeft = el.scrollWidth;
    const row = el.querySelector("tbody tr:last-child");
    if (!row) throw new Error("Expected a final standings row.");
    row.scrollIntoView({ block: "end" });
  });
  await expect
    .poll(() =>
      table.evaluate((el) => {
        const header = el.querySelector("thead th");
        const strip = document.querySelector(".status-strip");
        return (
          header !== null &&
          strip !== null &&
          el.scrollLeft > 0 &&
          el.scrollHeight === el.clientHeight &&
          Math.abs(
            header.getBoundingClientRect().top -
              strip.getBoundingClientRect().bottom,
          ) < 1
        );
      }),
    )
    .toBe(true);
  await page.emulateMedia({ forcedColors: "active" });
  const east = page.getByRole("tab", { name: "Eastern" });
  const west = page.getByRole("tab", { name: "Western" });
  await expect(east).toHaveCSS("text-decoration-line", "underline");
  await east.press("ArrowRight");
  await expect(east).toHaveCSS("text-decoration-line", "none");
  await expect(west).toHaveCSS("text-decoration-line", "underline");
});

test("keeps keyboard focus visible around pinned columns, sticky headings and navigation", async ({
  page,
}) => {
  await page.setViewportSize({ width: 320, height: 700 });
  await ready(page, "/teams/BOS", ".team-roster button");
  const buttons = page.locator(".team-roster thead button");
  await page.locator(".team-roster .table-scroll").evaluate((el) => {
    el.scrollLeft = el.scrollWidth;
  });
  await buttons.first().focus();
  for (const key of ["Tab", "Tab", "Tab", "Shift+Tab", "Shift+Tab"]) {
    await page.keyboard.press(key);
    await visibleFocus(page);
  }
  await page.route("**/api/games/49", (route) =>
    route.fulfill({ json: regular.gameDetails["49"] }),
  );
  await ready(page, "/games/49", ".table-scroll a");
  await page.locator(".table-scroll").first().locator("a").last().focus();
  for (let i = 0; i < 10; i++) {
    await page.keyboard.press("Shift+Tab");
    await visibleFocus(page);
  }
  await ready(page, "/teams", ".team-directory-row");
  await page.locator(".team-directory-row").first().focus();
  for (let i = 0; i < 15; i++) {
    await page.keyboard.press("Tab");
    await visibleFocus(page);
  }
  await expect(page.locator(".status-strip")).toBeInViewport({ ratio: 1 });
});

test.describe("touch controls", () => {
  test.use({ hasTouch: true });
  test("gives schedule arrows, player links and sort buttons 44px in both axes", async ({
    page,
  }) => {
    for (const width of [360, 768]) {
      await page.setViewportSize({ width, height: 900 });
      for (const [url, selector] of [
        ["/schedule", '[aria-label="Day stepper"] button'],
        ["/teams/BOS", ".team-roster :is(button,a)"],
      ] as const) {
        await ready(page, url, selector);
        expect(
          await page
            .locator(selector)
            .evaluateAll((els) =>
              els
                .filter(
                  (el) =>
                    el.getBoundingClientRect().width < 44 ||
                    el.getBoundingClientRect().height < 44,
                )
                .map((el) => el.textContent),
            ),
        ).toEqual([]);
      }
    }
  });
});

test("maintains meter and placeholder contrast in both themes", async ({
  page,
}) => {
  await ready(page, "/teams/WAS", ".cap-bar");
  for (const theme of ["dark", "light"]) {
    await expect(page.locator("html")).toHaveAttribute("data-theme", theme);
    const ratios = await page.locator(".cap-bar").evaluate((bar, palette) => {
      const canvas = document.createElement("canvas").getContext("2d");
      if (!canvas)
        throw new Error("Expected a 2D canvas for CSS color measurements.");
      const luminance = (color: string) => {
        canvas.fillStyle = color;
        canvas.fillRect(0, 0, 1, 1);
        const [r, g, b] = canvas.getImageData(0, 0, 1, 1).data;
        if (r === undefined || g === undefined || b === undefined)
          throw new Error("Canvas pixel has no RGB channels.");
        function linearize(channel: number) {
          const c = channel / 255;
          return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
        }
        return (
          0.2126 * linearize(r) + 0.7152 * linearize(g) + 0.0722 * linearize(b)
        );
      };
      function contrast(a: string, b: string) {
        const left = luminance(a);
        const right = luminance(b);
        return (Math.max(left, right) + 0.05) / (Math.min(left, right) + 0.05);
      }
      const input = document.querySelector(".nav-search input");
      if (!input) throw new Error("Expected the desktop search input.");
      const placeholder = getComputedStyle(input, "::placeholder");
      const field = contrast(
        getComputedStyle(input).backgroundColor,
        placeholder.color,
      );
      const fills = Object.entries(palette).map(([key, team]) => {
        (bar as HTMLElement).style.setProperty("--team-primary", team.primary);
        const style = getComputedStyle(bar);
        const fill = /color\(srgb [^)]+\)|rgb\([^)]+\)/.exec(
          style.backgroundImage,
        )?.[0];
        if (!fill) throw new Error("Expected a cap fill color for " + key);
        return {
          key,
          ratio: contrast(fill, style.getPropertyValue("--color-raised")),
        };
      });
      return { field, opacity: placeholder.opacity, fills };
    }, teams);
    expect(ratios.opacity).toBe("1");
    expect(ratios.field).toBeGreaterThanOrEqual(4.5);
    for (const { key, ratio } of ratios.fills)
      expect(ratio, key).toBeGreaterThanOrEqual(3);
    if (theme === "dark")
      await page.getByRole("button", { name: "Light mode" }).click();
  }
});

test("aligns all playoff connectors with the Finals at 720p", async ({
  page,
}, info) => {
  await page.setViewportSize({ width: 1280, height: 720 });
  await page.route("**/api/playoffs", (route) =>
    route.fulfill({ json: playoffs.playoffs }),
  );
  await ready(page, "/screen/bracket", ".bracket-projection");
  const bracket = page.locator(".bracket-projection");
  await expect(bracket.locator(".series-card")).toHaveCount(15);
  await info.attach("projector bracket", {
    body: await page.screenshot(),
    contentType: "image/png",
  });
  const offsets = await bracket.evaluate((el) => {
    const final = el
      .querySelector(".bracket-final-slot")
      ?.getBoundingClientRect();
    if (!final) throw new Error("Expected the Finals slot.");
    return [...el.querySelectorAll(".bracket-slots")].map((round) =>
      Math.abs(round.getBoundingClientRect().top - final.top),
    );
  });
  expect(offsets).toHaveLength(6);
  expect(Math.max(...offsets)).toBeLessThan(1);
});
