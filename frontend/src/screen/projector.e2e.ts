import { expect, test } from "@playwright/test";
import regular from "../api/fixtures/regular.json" with { type: "json" };

test.use({ viewport: { width: 1280, height: 720 } });

test("holds scores until release and keeps a full results board inside the canvas", async ({ page }) => {
  const game = regular.gameDetails["49"].game;
  let revealed = false;
  await page.route((url) => url.pathname === "/api/schedule", (route) => route.fulfill({ json: {
    seasonYear: game.seasonYear, day: 207, nextOffset: null,
    games: Array.from({ length: 16 }, (_, index) => ({
      ...game, id: index + 1, day: 207, homeScore: 109, awayScore: 104, overtimePeriods: 2, revealed,
    })),
  } }));
  await page.goto("/screen/results?rotate=0.01");
  await expect(page.getByText("Day 207", { exact: true })).toBeVisible();
  await expect(page.getByText("Scores appear as the League Office releases the results.")).toBeVisible();
  await expect(page.getByText("109", { exact: true })).toHaveCount(0);

  revealed = true;
  const scores = page.getByRole("article", { name: /Final in 2 overtimes/ });
  await expect(scores).toHaveCount(16);
  await expect(scores.last().getByText("109", { exact: true })).toBeInViewport({ ratio: 1 });
  await expect(scores.first().getByText("Final · 2OT")).toBeVisible();
  await expect(page).toHaveURL(/\/screen\/results\?rotate=0.01$/);
});

test("queues consecutive lottery reveals and preserves the rotation query", async ({ page }) => {
  const draft = regular.draft;
  const slots = [{ pickNumber: 16, team: "BOS" }, { pickNumber: 15, team: "TOR" }, { pickNumber: 14, team: "NYK" }];
  let revealedCount = 1;
  await page.route((url) => url.pathname === "/api/draft", (route) => route.fulfill({ json: {
    ...draft, picks: [], onTheClock: null, lottery: { ...draft.lottery, ran: true, total: 16, revealedCount, slots: slots.slice(0, revealedCount) },
  } }));
  await page.goto("/screen/draft?rotate=12&room=main");
  const clock = page.locator(".screen-clock");
  await expect(clock.getByText("Lottery reveal · No. 16")).toBeVisible();
  await clock.evaluate((element) => {
    const sequence = ["16"];
    const observer = new MutationObserver(() => {
      const number = element.textContent?.match(/Lottery reveal · No\. (\d+)/)?.[1];
      if (number && number !== sequence.at(-1)) {
        sequence.push(number);
        element.dataset.revealSequence = sequence.join(",");
      }
    });
    observer.observe(element, { subtree: true, childList: true, characterData: true });
  });
  revealedCount = 3;
  await expect(clock).toHaveAttribute("data-reveal-sequence", "16,15,14");
  await expect(page).toHaveURL(/\/screen\/results\?rotate=12&room=main$/);
  await expect(page.getByRole("heading", { name: "Final scores" })).toBeVisible();
});
