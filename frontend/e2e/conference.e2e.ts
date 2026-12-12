import assert from "node:assert/strict";
import { test } from "./scenario";
import type { ApiProblem } from "../src/api/types";
import { publicPoll, projectorPoll } from "../src/ui/polling";
import { expect } from "@playwright/test";
import { advance, button, officeToken, phase, shot } from "./office";
import { draft, expansion, freeAgency, lottery } from "./offseason";
import { postseason, regularSeason, setRosterLimit } from "./season";

test("the League Office runs all three conference days with paced public releases", async ({
  page: office,
  browser,
  baseURL,
}) => {
  assert(baseURL, "The conference requires a Playwright base URL.");
  const audience = await browser.newContext({ baseURL });
  const delegate = await audience.newPage();
  const projector = await audience.newPage();
  await delegate.clock.install();
  await projector.clock.install();
  try {
    await test.step("Unlock the production League Office", async () => {
      await office.goto("/office");
      await expect(
        office.getByRole("heading", { name: "Staff access" }),
      ).toBeVisible();
      const unlock = async (token: string) => {
        await office.getByLabel("Access token").fill(token);
        await button(office, "Unlock League Office").click();
      };
      await unlock("invalid-rehearsal-token");
      await expect(office.getByRole("alert")).toContainText(
        "A valid League Office token is required.",
      );
      await expect(button(office, "Advance phase")).toHaveCount(0);
      await unlock(officeToken());
      await expect(button(office, "Advance phase")).toBeVisible();
      await button(office, "Lock").click();
      await expect(
        office.getByRole("heading", { name: "Staff access" }),
      ).toBeVisible();
      await office.reload();
      await expect(
        office.getByRole("heading", { name: "Staff access" }),
      ).toBeVisible();
      await expect(button(office, "Advance phase")).toHaveCount(0);
      await unlock(officeToken());
      await expect(button(office, "Advance phase")).toBeVisible();
      const tab = await office.context().newPage();
      await tab.goto("/office");
      await expect(
        tab.getByRole("heading", { name: "Staff access" }),
      ).toBeVisible();
      await tab.close();
      await delegate.goto("/office/trades");
      await expect(
        delegate.getByRole("heading", { name: "Staff access" }),
      ).toBeVisible();
      await expect(
        delegate.getByRole("heading", { name: "Trades" }),
      ).toHaveCount(0);
      await phase(office, 2026, "Expansion draft");
      const advance = button(office, "Advance phase");
      await advance.click();
      const dialog = office.getByRole("dialog");
      await expect(dialog).toBeVisible();
      await expect(button(dialog, "Cancel")).toBeFocused();
      await office.keyboard.press("Escape");
      await expect(dialog).toBeHidden();
      await expect(advance).toBeFocused();
      await shot(office, "00-opening-dashboard");
    });

    await test.step("Day one protects 240 players and adds the two expansion teams", () =>
      expansion(office, delegate));
    await test.step("Day one assigns expansion slots and drafts both rounds of the 2026 class", async () => {
      await advance(office, 2026, "Draft");
      await setRosterLimit(
        office,
        28,
        "League vote to make room for all rookie selections",
      );
      await draft(office, delegate, projector, 2026);
    });
    await test.step("Day one approves a three-team trade and a roster exception and enforces the trade deadline", () =>
      regularSeason(office, delegate, projector, 2026));
    await test.step("Day one releases the play-in and playoffs and restores a mid-playoff snapshot", () =>
      postseason(office, delegate, projector, 2026));

    for (const year of [2027, 2028]) {
      await test.step(
        String(year) +
          " opens a new season and reveals the lottery from 16 down to 1",
        async () => {
          await advance(office, year, "Offseason");
          await shot(office, String(year) + "-offseason-dashboard");
          await lottery(office, delegate, projector, year);
        },
      );
      await test.step(
        String(year) +
          " drafts all 64 prospects and signs a free agent after two private bids",
        async () => {
          await draft(office, delegate, projector, year);
          await freeAgency(office, delegate, year);
        },
      );
      await test.step(
        String(year) + " finishes the regular season, play-in, and Finals",
        async () => {
          await regularSeason(office, delegate, projector, year);
          await postseason(office, delegate, projector, year);
        },
      );
    }

    await expect(
      office.getByText("The conference seasons are complete."),
    ).toBeVisible();
    await expect(button(office, "Advance phase")).toHaveCount(0);
    const extra = await office.request.post("/api/admin/phase/advance", {
      headers: { Authorization: "Bearer " + officeToken() },
      data: {
        confirmation: "ADVANCE",
        expectedPhase: "COMPLETE",
        expectedSeasonYear: 2028,
      },
    });
    expect(extra.status()).toBe(409);
    const { error } = (await extra.json()) as { error: ApiProblem };
    expect(error).toMatchObject({
      code: "CONFLICT",
      message: "The committee has completed its final season.",
    });
    expect(
      await (await office.request.get("/api/status")).json(),
    ).toMatchObject({ seasonYear: 2028, phase: "COMPLETE" });
    await Promise.all([
      phase(delegate, 2028, "Complete", publicPoll + 5000),
      phase(projector, 2028, "Complete", projectorPoll + 5000),
    ]);
    for (const page of [delegate, projector]) {
      await page.reload();
      await phase(page, 2028, "Complete");
    }
    await shot(office, "99-conference-complete");
  } finally {
    await audience.close();
  }
});
