import { expect } from "@playwright/test";
import { button, confirm, officeResponse, shot, officeToken } from "./office";
import { seedSeason, test, unlock } from "./scenario";
import type { Rotation, RosterPlayer, Write } from "../src/api/types";

test.use({
  seed: {
    apply: (db) => {
      seedSeason(db, "FREE_AGENCY");
      db.exec(
        "UPDATE SimSeason SET maxIndividualSalary=2 WHERE startYear=2027",
      );
    },
  },
});

test("validates the whole rotation and keeps tablet controls legible", async ({
  page,
}) => {
  await unlock(page, "/office/rosters");
  await page.getByRole("combobox", { name: "Team" }).selectOption("BOS");
  const orders = page.getByLabel(/rotation order$/);
  await expect(orders).toHaveCount(15);
  for (const width of [360, 640, 768]) {
    await page.setViewportSize({ width, height: 900 });
    expect(
      await page.evaluate(() => document.documentElement.scrollWidth),
    ).toBeLessThanOrEqual(width);
    expect(
      await orders
        .nth(10)
        .evaluate((input) => input.getBoundingClientRect().width),
    ).toBeGreaterThanOrEqual(80);
    await orders.nth(10).scrollIntoViewIfNeeded();
    await shot(page, "rotation-" + String(width));
  }
  const save = button(page, "Save rotation");
  await orders.first().fill("2");
  await expect(save).toBeDisabled();
  await orders.first().fill("1");
  const sixth = page.getByRole("checkbox", { name: / starter$/ }).nth(5);
  await sixth.check();
  await expect(save).toBeDisabled();
  await sixth.uncheck();
  const minutes = page.getByLabel(/ target minutes$/);
  for (let i = 0; i < 5; i++) await minutes.nth(i).fill("48");
  await minutes.nth(5).fill("1");
  await expect(save).toBeDisabled();
  await minutes.nth(5).fill("0");
  await save.click();
  const write = page.waitForRequest("**/api/admin/teams/BOS/rotation");
  const { data } = await officeResponse<Write<RosterPlayer[]>>(
    page,
    "/teams/BOS/rotation",
    () => confirm(page, "Save rotation"),
    { method: "PUT" },
  );
  expect(data).toHaveLength(15);
  expect(data[5]?.targetMinutes).toBe(0);
  expect(data[6]?.targetMinutes).toBeNull();
  const original = (await write).postDataJSON() as {
    players: Rotation[];
    expected: Pick<
      RosterPlayer,
      "slug" | "rotationOrder" | "isStarter" | "targetMinutes"
    >[];
  };
  expect(original.players).toHaveLength(15);
  const stale = await page.request.put("/api/admin/teams/BOS/rotation", {
    headers: { Authorization: "Bearer " + officeToken() },
    data: original,
  });
  expect(stale.status()).toBe(409);
});

test("reduces a grandfathered salary and separates private notes from public corrections", async ({
  page,
}) => {
  await unlock(page, "/office/rosters");
  await page.getByRole("combobox", { name: "Team" }).selectOption("BOS");
  const player = page.getByRole("combobox", { name: "Player" });
  await player.selectOption("jayson-tatum");
  const salary = page.getByLabel("Salary cost");
  await salary.fill("5");
  expect(
    await salary.evaluate(
      (input: HTMLInputElement) => input.validity.rangeOverflow,
    ),
  ).toBe(true);
  await salary.fill("3");
  await page.getByLabel("Private reason").fill("é".repeat(501));
  await expect(button(page, "Amend contract")).toBeDisabled();
  await page.getByLabel("Private reason").fill("Internal adjustment");
  await button(page, "Amend contract").click();
  await officeResponse(
    page,
    "/players/jayson-tatum/contract",
    () => confirm(page, "Amend contract"),
    { method: "PATCH" },
  );
  await expect(page.getByLabel("Private reason")).toHaveValue("");
  await expect(salary).toHaveValue("3");
  await salary.fill("2");
  await page.getByLabel("Private reason").fill("Settle before movement");
  await button(page, "Amend contract").click();
  await officeResponse(
    page,
    "/players/jayson-tatum/contract",
    () => confirm(page, "Amend contract"),
    { method: "PATCH" },
  );
  await expect(page.getByLabel("Private reason")).toHaveValue("");
  await page.getByLabel("Private reason").fill("Internal adjustment");
  await page
    .getByRole("combobox", { name: "Correct assignment to" })
    .selectOption("SEA");
  await expect(button(page, "Correct assignment")).toBeDisabled();
  await page.getByLabel("Public correction reason").fill("Approved move");
  await button(page, "Correct assignment").click();
  await expect(page.getByRole("dialog")).not.toContainText(
    "Internal adjustment",
  );
  await expect(page.getByRole("dialog")).toContainText("Approved move");
  await officeResponse(
    page,
    "/teams/SEA/roster",
    () => confirm(page, "Correct assignment"),
    { method: "PATCH" },
  );
  await expect(player.locator('option[value="jayson-tatum"]')).toHaveCount(0);
  const headers = { Authorization: "Bearer " + officeToken() };
  const data = { fromTeam: "BOS", reason: "Stale request" };
  expect(
    (
      await page.request.post("/api/admin/players/jayson-tatum/release", {
        headers,
        data,
      })
    ).status(),
  ).toBe(409);
  expect(
    (
      await page.request.patch("/api/admin/players/jayson-tatum/contract", {
        headers,
        data: { ...data, salaryCost: 2 },
      })
    ).status(),
  ).toBe(409);
  await player.selectOption("sam-hauser");
  await page.getByLabel("Private reason").fill("Waiver");
  await button(page, "Release player").click();
  await officeResponse(page, "/players/sam-hauser/release", () =>
    confirm(page, "Release player"),
  );
  await expect(player.locator('option[value="sam-hauser"]')).toHaveCount(0);
});

test("saves tactics and identifies each public staff assignment", async ({
  page,
}) => {
  await unlock(page, "/office/tactics");
  await page.getByRole("combobox", { name: "Team" }).selectOption("BOS");
  await page.getByLabel("Tactics notes").fill("Use the bench.");
  await button(page, "Save tactics").click();
  await officeResponse(
    page,
    "/teams/BOS/tactics",
    () => confirm(page, "Apply tactics"),
    { method: "PUT" },
  );
  await page
    .getByRole("group", { name: "BOS · Nutrition" })
    .getByLabel("Plan")
    .fill("Hydration");
  await button(page, "Save staff · BOS Nutrition").click();
  await expect(page.getByRole("dialog")).toContainText("BOS · Nutrition");
  await shot(page, "staff");
  await officeResponse(
    page,
    "/teams/BOS/staff/NUTRITION",
    () => confirm(page, "Apply staff"),
    { method: "PUT" },
  );
  await page.reload();
  await page.getByRole("combobox", { name: "Team" }).selectOption("BOS");
  await expect(page.getByLabel("Tactics notes")).toHaveValue("Use the bench.");
});
