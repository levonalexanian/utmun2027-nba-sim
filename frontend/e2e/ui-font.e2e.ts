import { expect } from "@playwright/test";
import { test } from "./scenario";

test.use({
  viewport: { width: 1100, height: 900 },
  launchOptions: { firefoxUserPrefs: { "font.size.variable.x-western": 20 } },
});

test("shows both conferences at the desktop navigation breakpoint", async ({
  page,
  browserName,
}) => {
  await page.goto("/standings");
  if (browserName === "firefox")
    await expect(page.locator("html")).toHaveCSS("font-size", "20px");
  await expect(page.locator(".desktop-nav")).toBeVisible();
  await expect(page.locator(".standings-table-shell:visible")).toHaveCount(2);
});
