import { expect, type Page } from "@playwright/test";
import type { Trade, Write } from "../src/api/types";
import {
  button,
  confirm,
  officeResponse,
  panel,
  shot,
  officeToken,
} from "./office";
import { seedSeason, test, unlock } from "./scenario";

async function teams(page: Page) {
  await unlock(page, "/office/trades");
  await page.getByRole("combobox", { name: "Team 1" }).selectOption("BOS");
  await page.getByRole("combobox", { name: "Team 2" }).selectOption("PHI");
}

async function pick(page: Page) {
  const boston = panel(page, "BOS");
  await boston.getByText(/^Draft picks ·/).click();
  await boston
    .getByRole("checkbox", { name: /2027 · Round 1 via BOS/ })
    .check();
}

async function sign(page: Page) {
  for (const team of ["BOS", "PHI"])
    await page.getByLabel("JPD signature recorded for " + team).check();
}

test("blocks pending submissions during expansion", async ({ page }) => {
  await teams(page);
  await pick(page);
  await expect(
    page.getByText("Assets cannot be moved by trade in this phase.", {
      exact: true,
    }),
  ).toBeVisible();
  await expect(button(page, "Save as pending")).toBeDisabled();
});

test.describe("signed agreements", () => {
  test.use({
    seed: {
      apply: (db) => {
        seedSeason(db, "FREE_AGENCY");
        db.exec("UPDATE LeagueSettings SET rosterMax=15");
      },
    },
  });

  test("rechecks signatures, debounces the agreement and retains focus during polling", async ({
    page,
  }) => {
    await teams(page);
    await pick(page);
    await sign(page);
    const approve = button(page, "Approve trade");
    await expect(approve).toBeEnabled();
    const player = panel(page, "BOS").getByRole("checkbox", {
      name: /Sam Hauser/,
    });
    await player.check();
    await expect(
      page.getByLabel("JPD signature recorded for BOS"),
    ).not.toBeChecked();
    await player.uncheck();
    await sign(page);
    await expect(approve).toBeEnabled();
    let checks = 0;
    page.on("request", (request) => {
      if (request.url().endsWith("/trades/validate")) checks++;
    });
    const notes = page.getByLabel("Pick protections and JPD notes");
    await notes.pressSequentially("Protect this pick");
    await expect(
      page.getByLabel("JPD signature recorded for PHI"),
    ).not.toBeChecked();
    await expect(button(page, "Save as pending")).toBeEnabled();
    expect(checks).toBe(1);
    await notes.fill("é".repeat(501));
    await expect(button(page, "Save as pending")).toBeDisabled();
    await notes.fill("Protect this pick");
    await sign(page);
    await expect(approve).toBeEnabled();
    await approve.focus();
    const poll = page.waitForResponse("**/trades/validate");
    await page.evaluate(() =>
      document.dispatchEvent(new Event("visibilitychange")),
    );
    await poll;
    await expect(approve).toBeEnabled();
    await expect(approve).toBeFocused();
    await shot(page, "trade-focus");
  });

  for (const decision of ["reject", "approve"]) {
    test("reopens an unsigned pick trade to " + decision, async ({ page }) => {
      await teams(page);
      await pick(page);
      const notes = "First line\nhttps://example.org/" + "x".repeat(300);
      await page.getByLabel("Pick protections and JPD notes").fill(notes);
      const { data } = await officeResponse<Write<Trade>>(
        page,
        "/trades",
        () => button(page, "Save as pending").click(),
        { status: 201 },
      );
      const route = "/trades/" + String(data.id);
      expect(data.status).toBe("PENDING");
      await page.reload();
      await button(page, /#.*Pending/).click();
      await expect(panel(page, "BOS")).toContainText("2027 · Round 1 via BOS");
      await page.setViewportSize({ width: 768, height: 900 });
      await expect(panel(page, "Paper agreement").locator("p")).toHaveCSS(
        "white-space",
        "pre-wrap",
      );
      expect(
        await page.evaluate(() => document.documentElement.scrollWidth),
      ).toBeLessThanOrEqual(768);
      await shot(page, "pending");
      if (decision === "reject") {
        await page.getByLabel("Private rejection reason").fill("Unsigned");
        await button(page, "Reject trade").click();
        const rejected = await officeResponse<Write<Trade>>(
          page,
          route + "/reject",
          () => confirm(page, "Reject"),
        );
        expect(rejected.data.decisionNotes).toBe("Unsigned");
        await expect(button(page, /#.*Rejected/)).toBeVisible();
      } else {
        await sign(page);
        await button(page, "Approve trade").click();
        const dialog = page.getByRole("dialog");
        await expect(dialog).toContainText("2027 · Round 1 via BOS");
        await expect(dialog).toContainText("BOS → PHI");
        await expect(dialog).toContainText("First line");
        await shot(page, "approve");
        await officeResponse(page, route + "/approve", () =>
          confirm(page, "Approve trade"),
        );
        await expect(button(page, "Print checklist")).toBeVisible();
        await page.reload();
        await button(page, /#.*Approved/).click();
        await expect(button(page, "Print checklist")).toBeVisible();
        await expect(panel(page, "Cards to swap")).toContainText(
          "2027 · Round 1 via BOS",
        );
        await page.emulateMedia({ media: "print" });
        await expect(page.locator(".trade-print")).toContainText(
          "2027 · Round 1 via BOS",
        );
        await shot(page, "print");
        await page.emulateMedia({ media: "screen" });
        await expect(button(page, "Revert trade")).toBeDisabled();
        await page
          .getByLabel("Public reversal reason")
          .fill("Correct the pick");
        await button(page, "Revert trade").click();
        await expect(dialog).toContainText("Correct the pick");
        await officeResponse(page, route + "/revert", () =>
          confirm(page, "Revert trade"),
        );
        await expect(button(page, /#.*Reverted/)).toBeVisible();
      }
      await expect(page.locator(".trade-verdict")).toHaveCount(0);
      await shot(page, decision + "-settled");
    });
  }

  test("refuses a changed override and preserves the public reason for review", async ({
    page,
  }) => {
    await teams(page);
    await panel(page, "BOS")
      .getByRole("checkbox", { name: /Sam Hauser/ })
      .check();
    await sign(page);
    await button(page, "Override with reason").click();
    await page.getByLabel("Public override reason").fill("Temporary exception");
    await shot(page, "override");
    const response = await page.request.patch("/api/admin/settings", {
      headers: { Authorization: "Bearer " + officeToken() },
      data: {
        expectedSeasonYear: 2027,
        rosterMin: 11,
        reason: "Change for review",
      },
    });
    expect(response.status()).toBe(200);
    await officeResponse(
      page,
      "/trades/approve",
      () => confirm(page, "Approve with override"),
      { status: 409 },
    );
    await expect(page.getByRole("alert")).toContainText("trade checks changed");
    await button(page, "Override with reason").click();
    await expect(page.getByLabel("Public override reason")).toHaveValue(
      "Temporary exception",
    );
  });
});
