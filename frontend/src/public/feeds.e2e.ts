import assert from "node:assert/strict";
import { expect } from "@playwright/test";
import type { Draft, Write } from "../api/types";
import { seedSeason, test, unlock } from "../../e2e/scenario";
import {
  button,
  confirm,
  exact,
  officeResponse,
  officeToken,
} from "../../e2e/office";
import regular from "../api/fixtures/regular.json" with { type: "json" };

test("renders a staff reason as text on all surfaces", async ({ page }) => {
  const reason = '<b id="staff-message">Ticket sales</b>';
  await unlock(page, "/office/popularity");
  await page.getByLabel("New reading").fill("67");
  const input = page.getByRole("textbox", { name: "Reason", ...exact });
  await input.fill(reason);
  await input.press("/");
  await expect(input).toBeFocused();
  await input.fill(reason);
  await button(page, "Publish reading").click();
  await officeResponse(page, "/popularity", () =>
    confirm(page, "Publish reading"),
  );
  for (const path of ["/office/audit", "/popularity", "/screen/popularity"]) {
    await page.goto(path);
    await expect(page.getByText(reason).first()).toBeVisible();
    await expect(page.locator("#staff-message")).toHaveCount(0);
    if (path !== "/office/audit")
      await expect(page.locator(".popularity-chart")).toHaveAccessibleName(
        "Popularity moved from 50 to 67 across 1 update.",
      );
  }
});

test("opens the home feeds and preserves transaction filters across pages", async ({
  page,
}) => {
  await page.route("**/api/status", (route) =>
    route.fulfill({ json: { ...regular.status, seasonYear: 2027 } }),
  );
  await page.route("**/api/standings", (route) =>
    route.fulfill({ json: regular.standings }),
  );
  await page.route("**/api/schedule*", (route) =>
    route.fulfill({ json: regular.schedule["7"] }),
  );
  await page.route("**/api/leaders?*", (route) => {
    const params = new URL(route.request().url()).searchParams;
    const data =
      regular.leaders[params.get("stat") as keyof typeof regular.leaders];
    return route.fulfill({
      json: {
        ...data,
        leaders: data.leaders.slice(0, Number(params.get("limit"))),
      },
    });
  });
  const seen: URLSearchParams[] = [];
  await page.route("**/api/transactions?*", (route) => {
    const params = new URL(route.request().url()).searchParams;
    seen.push(params);
    const empty = params.get("kind") === "TRADE_APPROVED";
    return route.fulfill({
      json: {
        seasonYear: Number(params.get("season") ?? 2027),
        transactions: empty
          ? []
          : regular.transactions.slice(0, Number(params.get("limit"))),
        nextOffset: empty || params.get("offset") === "24" ? null : 24,
      },
    });
  });
  await page.goto("/");
  await expect(page.locator(".leader-list li")).toHaveCount(15);
  await expect(page.locator(".transaction-row")).toHaveCount(10);
  await expect(page.locator(".score-tile")).toHaveCount(6);
  await page.getByRole("link", { name: "All leaders" }).click();
  await expect(page.locator(".leader-list li")).toHaveCount(20);
  await page.getByRole("button", { name: "Field goal %" }).click();
  await expect(page).toHaveURL(/stat=FG_PCT$/);
  const [leader] = regular.leaders.FG_PCT.leaders;
  if (!leader)
    throw new Error("Expected a field-goal leader in the recording.");
  await expect(page.locator(".leader-value strong").first()).toHaveText(
    leader.value.toFixed(3).replace(/^0/, ""),
  );
  await page.goto("/leaders?stat=BAD");
  await expect(
    page.getByRole("button", { name: "Points per game" }),
  ).toHaveAttribute("aria-pressed", "true");
  await page.goto("/");
  await page.getByRole("link", { name: "All transactions" }).click();
  await page
    .getByRole("combobox", { name: "Season", ...exact })
    .selectOption("2026");
  await page
    .getByRole("combobox", { name: "Team", ...exact })
    .selectOption("BOS");
  await button(page, "Next").click();
  await expect(page.getByText("25–48")).toBeVisible();
  await expect(
    page.getByRole("heading", { name: "League activity" }),
  ).toBeFocused();
  expect(Object.fromEntries(seen.at(-1) ?? [])).toMatchObject({
    team: "BOS",
    season: "2026",
    offset: "24",
  });
  await button(page, "Previous").click();
  await expect(page.getByText("1–24")).toBeVisible();
  await button(page, "Next").click();
  await page
    .getByRole("combobox", { name: "Transaction type" })
    .selectOption("TRADE_APPROVED");
  await expect(
    page.getByText("No transactions match these filters."),
  ).toBeVisible();
  expect(Object.fromEntries(seen.at(-1) ?? [])).toMatchObject({
    team: "BOS",
    season: "2026",
    offset: "0",
    kind: "TRADE_APPROVED",
  });
  await button(page, "Clear filters").click();
  await expect(page).toHaveURL(/transactions\?season=2026$/);
});

test("shares the latest reading, charts chronological changes and focuses paged history", async ({
  page,
}) => {
  const requests: URLSearchParams[] = [];
  const rise = regular.popularity.history[0];
  const fall = {
    ...rise,
    id: 2,
    previousValue: 56,
    newValue: 41,
    reason: "Second change",
  };
  await page.route("**/api/popularity*", (route) => {
    const params = new URL(route.request().url()).searchParams;
    requests.push(params);
    return route.fulfill({
      json: params.has("offset")
        ? { value: 41, history: [], nextOffset: null }
        : { value: 41, history: [rise, fall], nextOffset: 50 },
    });
  });
  await page.goto("/popularity");
  await expect(page.getByRole("meter")).toHaveAttribute(
    "aria-valuetext",
    "41 out of 100, previous 56",
  );
  await expect(page.locator(".popularity-meter .badge")).toHaveText("-15");
  await expect(page.locator(".popularity-meter p")).toHaveText("Second change");
  expect(
    await page
      .locator(".popularity-track i")
      .evaluate((e) => (e as HTMLElement).style.left),
  ).toBe("56%");
  await expect(page.locator(".popularity-chart")).toHaveAccessibleName(
    "Popularity moved from 50 to 41 across 2 updates.",
  );
  await expect(page.locator(".popularity-chart polyline")).toHaveAttribute(
    "points",
    "0,100 300,88 600,118",
  );
  expect(requests).toHaveLength(1);
  await button(page, "Older changes").click();
  await expect(page.getByText("This page has no changes.")).toBeVisible();
  await expect(
    page.getByRole("heading", { name: /Popularity history/ }),
  ).toBeFocused();
  await expect(page.locator(".popularity-chart")).toHaveCount(0);
  await button(page, "Newer changes").click();
  await expect(page.locator(".popularity-chart")).toBeVisible();
  await expect(page).toHaveURL(/\/popularity$/);
});

test.describe("drafted player details", () => {
  test.use({
    seed: {
      apply: (db) => {
        seedSeason(db, "DRAFT");
      },
    },
  });

  test("keeps rookie status and pick number in sync with selection and undo", async ({
    page,
  }) => {
    const headers = { Authorization: "Bearer " + officeToken() };
    const order = await page.request.put("/api/admin/draft/order", {
      headers,
      data: {
        expansionPicks: [
          { team: "SEA", round: 1, pickNumber: 16 },
          { team: "LVJ", round: 1, pickNumber: 24 },
          { team: "SEA", round: 2, pickNumber: 48 },
          { team: "LVJ", round: 2, pickNumber: 56 },
        ],
      },
    });
    expect(order.ok()).toBe(true);
    const { data } = (await order.json()) as Write<Draft>;
    const prospect = data.prospects.find(
      ({ scoutingRank }) => scoutingRank === 1,
    );
    const onClock = data.picks.find(({ id }) => id === data.onTheClock);
    assert(
      prospect && onClock?.ownerTeam && onClock.pickNumber != null,
      "Expected a numbered pick and the first prospect.",
    );
    const pick = await page.request.post(
      "/api/admin/draft/picks/" + String(onClock.id) + "/select",
      {
        headers,
        data: {
          prospectId: prospect.id,
          moraleBoost: false,
          expectedOwnerTeam: onClock.ownerTeam,
          expectedPickNumber: onClock.pickNumber,
        },
      },
    );
    expect(pick.ok()).toBe(true);
    const { auditId } = (await pick.json()) as Write<unknown>;
    await page.goto("/players?q=" + prospect.player.slug);
    const link = page.getByRole("link", { name: prospect.player.name });
    await expect(link.getByText("Rookie")).toBeVisible();
    await link.click();
    await expect(page.getByText("2026 · #1", exact)).toBeVisible();
    const undo = await page.request.post("/api/admin/draft/picks/undo", {
      headers,
      data: { expectedSeasonYear: data.year, expectedAuditId: auditId },
    });
    expect(undo.ok()).toBe(true);
    await page.reload();
    await expect(page.getByText("Draft class", exact)).toBeVisible();
    await expect(page.getByText("2026", exact)).toBeVisible();
    await expect(page.getByText("2026 · #1", exact)).toHaveCount(0);
    await expect(page.getByText("Prospect", exact)).toBeVisible();
  });
});
