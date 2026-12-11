import { expect, test } from "@playwright/test";
import { advance, button, phase, shot } from "./office";
import { draft, expansion, freeAgency, lottery } from "./offseason";
import { postseason, regularSeason, setRosterLimit } from "./season";

test("the League Office runs all three conference days with paced public releases", async ({ page: office, browser, baseURL }) => {
  const audience = await browser.newContext({ baseURL, viewport: { width: 1440, height: 900 }, colorScheme: "dark", reducedMotion: "reduce" });
  const delegate = await audience.newPage();
  const projector = await audience.newPage();
  try {
    await test.step("Unlock the production League Office", async () => {
      await office.goto("/office");
      await expect(office.getByRole("heading", { name: "Staff access" })).toBeVisible();
      await office.getByLabel("Access token").fill(process.env.E2E_ADMIN_TOKEN!);
      await button(office, "Unlock League Office").click();
      await expect(office.getByRole("heading", { name: "Dashboard" })).toBeVisible();
      await phase(office, 2026, "Expansion draft");
      await shot(office, "00-opening-dashboard");
    });

    await test.step("Day one protects 240 players and adds the two expansion teams", () => expansion(office, delegate));
    await test.step("Day one assigns expansion slots and drafts both rounds of the 2026 class", async () => {
      await advance(office, 2026, "Draft");
      await setRosterLimit(office, 28, "League vote to make room for all rookie selections");
      await draft(office, delegate, projector, 2026);
    });
    await test.step("Day one approves a three-team trade and a roster exception and enforces the trade deadline",
      () => regularSeason(office, delegate, projector, 2026));
    await test.step("Day one releases the play-in and playoffs and restores a mid-playoff snapshot",
      () => postseason(office, delegate, projector, 2026));

    for (const year of [2027, 2028]) {
      await test.step(year + " opens a new season and reveals the lottery from 16 down to 1", async () => {
        await advance(office, year, "Offseason");
        await shot(office, year + "-offseason-dashboard");
        await lottery(office, delegate, projector, year);
      });
      await test.step(year + " drafts all 64 prospects and signs a free agent after two private bids", async () => {
        await draft(office, delegate, projector, year);
        await freeAgency(office, delegate, year);
      });
      await test.step(year + " finishes the regular season, play-in, and Finals",
        async () => {
          await regularSeason(office, delegate, projector, year);
          await postseason(office, delegate, projector, year);
        });
    }

    for (const page of [delegate, projector]) {
      await page.reload();
      await phase(page, 2028, "Complete");
    }
    await shot(office, "99-conference-complete");
  } finally {
    await audience.close();
  }
});
