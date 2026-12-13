import { expect } from "@playwright/test";
import { button, panel, publicRead, shot, officeToken } from "./office";
import { test, unlock } from "./scenario";
import type { TeamDetail } from "../src/api/types";

test.use({
  seed: {
    apply: (db) => {
      db.exec(`INSERT INTO ExpansionProtection(seasonId,teamId,playerId,slot)
    SELECT seasonId,teamId,playerId,rotationOrder FROM OpeningRosterSpot CROSS JOIN ExpansionDraft WHERE rotationOrder<=8;
    UPDATE ExpansionDraft SET firstTeamId=(SELECT id FROM Team WHERE abbreviation='SEA')`);
    },
  },
});

test("keeps unsaved protections across teams and catches concurrent edits", async ({
  page,
}) => {
  await unlock(page, "/office/expansion");
  await expect(page.getByText("Recording protections")).toBeVisible();
  await expect(
    panel(page, "Available pool").getByRole("button").first(),
  ).toBeDisabled();
  const team = page.getByLabel("Existing team");
  await team.selectOption("ATL");
  const rows = panel(page, "Protections").getByRole("checkbox");
  await rows.first().uncheck();
  await rows.nth(8).check();
  await team.selectOption("BOS");
  await expect(button(page, "Lock protections")).toBeDisabled();
  await team.selectOption("ATL");
  await expect(rows.nth(8)).toBeChecked();
  await shot(page, "unsaved-protections");
  const headers = { Authorization: "Bearer " + officeToken() };
  const teamData = await publicRead<TeamDetail>(
    page,
    page.url(),
    "/api/teams/ATL",
  );
  const playerSlugs = teamData.roster.slice(2, 10).map(({ slug }) => slug);
  const update = (expectedPlayerSlugs?: string[]) =>
    page.request.put("/api/admin/expansion/protections/ATL", {
      headers,
      data: { playerSlugs, expectedPlayerSlugs },
    });
  expect((await update()).status()).toBe(200);
  expect((await update([])).status()).toBe(409);
  await expect(page.getByRole("alert")).toContainText("Another operator");
  await expect(button(page, "Save protected eight")).toBeDisabled();
  await button(page, "Discard edits").click();
  await expect(rows.nth(9)).toBeChecked();
  await expect(button(page, "Lock protections")).toBeEnabled();
});
