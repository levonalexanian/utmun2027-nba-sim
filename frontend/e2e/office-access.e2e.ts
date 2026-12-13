import { expect } from "@playwright/test";
import { button, confirm, exact, shot } from "./office";
import { test, unlock } from "./scenario";

test("restores tool focus, respects shortcut exclusions and remembers the opt-out", async ({
  page,
}) => {
  let overviews = 0;
  page.on("request", (request) => {
    if (request.url().endsWith("/admin/overview")) overviews++;
  });
  await unlock(page);
  await expect(button(page, "Advance phase")).toBeVisible();
  await page.getByRole("link", { name: "Expansion Draft" }).click();
  const main = page.locator("#office-main");
  await expect(main).toBeFocused();
  await expect(page.getByLabel("Search available players")).toBeVisible();
  await page.keyboard.press("/");
  await expect(page.getByLabel("Search available players")).toBeFocused();
  await page.keyboard.type("ga");
  await expect(page.getByLabel("Search available players")).toHaveValue("ga");
  await main.focus();
  await page.keyboard.press("g");
  await page.waitForTimeout(1250);
  await page.keyboard.press("a");
  await expect(page).toHaveURL(/office\/expansion$/);
  await page.keyboard.type("ga");
  await expect(page).toHaveURL(/office\/audit$/);
  await page.keyboard.press("/");
  await expect(
    page.getByRole("searchbox", { name: "Find office tools" }),
  ).toBeFocused();
  await page.keyboard.type("dash");
  await page.keyboard.press("Enter");
  await expect(page).toHaveURL(/\/office$/);
  await expect(main).toBeFocused();
  await button(page, "Advance phase").click();
  await page.keyboard.type("gt");
  await expect(page.getByRole("dialog")).toBeVisible();
  await page.keyboard.press("Escape");
  expect(overviews).toBe(1);
  await page.getByLabel("Keyboard shortcuts").uncheck();
  await page.reload();
  await expect(page.getByLabel("Keyboard shortcuts")).not.toBeChecked();
  await expect(main).toBeFocused();
  await page.keyboard.type("gt/");
  await expect(main).toBeFocused();
  await button(page, "Lock and open public site").click();
  await expect(page).toHaveURL(/\/$/);
  await page.goto("/office");
  await expect(page.getByLabel("Access token")).toBeFocused();
});

test("Lock cancels an outstanding settings check and prevents the subsequent patch", async ({
  page,
}) => {
  await unlock(page, "/office/settings");
  await page.getByLabel("Minimum roster size").fill("10");
  await page.getByLabel("Reason", exact).fill("Rotation correction");
  let writes = 0;
  let release!: () => void;
  const held = new Promise<void>((resolve) => {
    release = resolve;
  });
  await page.route("**/admin/settings", async (route) => {
    if (route.request().method() === "PATCH") writes++;
    else await held;
    await route.continue();
  });
  await button(page, "Save league limits").click();
  const read = page.waitForRequest("**/admin/settings");
  await confirm(page, "Save limits");
  const request = await read;
  await button(page, "Lock").click();
  release();
  expect(await request.response()).toBeNull();
  await expect(page).toHaveTitle("Staff access · The League");
  await expect(page.getByLabel("Access token")).toBeFocused();
  await shot(page, "locked");
  expect(writes).toBe(0);
});

test("reports failed credential erasure and clears saved access after a failed restore", async ({
  page,
}) => {
  await unlock(page);
  await page.evaluate(() => {
    Storage.prototype.removeItem = () => {
      throw new DOMException("Blocked", "SecurityError");
    };
  });
  await button(page, "Lock").click();
  await expect(page.getByRole("alert")).toContainText("Close this tab");
  await page.route(
    "**/admin/overview",
    (route) => route.fulfill({ status: 503, json: {} }),
    { times: 1 },
  );
  await page.reload();
  await expect(page.getByRole("alert")).toContainText("503");
  await page.reload();
  await expect(page.getByLabel("Access token")).toBeFocused();
});

test("explains a delayed team selector", async ({ page }) => {
  let resume!: () => void;
  const held = new Promise<void>((resolve) => {
    resume = resolve;
  });
  await page.route("**/api/teams", async (route) => {
    await held;
    await route.continue();
  });
  await unlock(page, "/office/rosters");
  await expect(page.getByText("Loading teams…")).toBeVisible();
  resume();
  await expect(page.getByRole("combobox", { name: "Team" })).toBeVisible();
});
