import { setTimeout as delay } from "node:timers/promises";
import { expect, type APIRequestContext } from "@playwright/test";
import type {
  Draft,
  Expansion,
  Phase,
  SimulationJob,
  SimulationMode,
  SimulationPreview,
  Status,
  Write,
} from "../src/api/types";
import { officeToken } from "./office";
import { openingRosters } from "./offseason";

export async function finishPriorSeasons(
  request: APIRequestContext,
  beforeYear: number,
) {
  async function admin<T>(
    path: string,
    data?: object,
    method = data ? "POST" : "GET",
  ) {
    const options = {
      method,
      data,
      headers: { Authorization: "Bearer " + officeToken() },
    };
    let response = await request.fetch("/api/admin" + path, options);
    if (response.status() === 429) {
      const seconds = Number(response.headers()["retry-after"]);
      if (seconds > 0 && seconds <= 10) {
        await delay(seconds * 1000);
        response = await request.fetch("/api/admin" + path, options);
      }
    }
    expect(
      response.ok(),
      `${method} ${path}: ${String(response.status())} ${(await response.text()).slice(0, 500)}`,
    ).toBe(true);
    return (await response.json()) as T;
  }

  async function advance(year: number, from: Phase) {
    return admin<Write<Status>>("/phase/advance", {
      expectedSeasonYear: year,
      expectedPhase: from,
      confirmation: "ADVANCE",
    });
  }

  async function fillDraft(board: Draft) {
    while (board.onTheClock !== null) {
      const pick = board.picks.find(({ id }) => id === board.onTheClock);
      const prospect = board.prospects[0];
      if (!pick || !prospect)
        throw new Error(
          `Incomplete ${String(board.year)} draft board at pick ${String(board.onTheClock)}`,
        );
      const owner = pick.ownerTeam ?? pick.originalTeam;
      const path = "/draft/picks/" + String(pick.id);
      if (pick.status === "UNRESOLVED") {
        await admin(
          path,
          {
            status: "AVAILABLE",
            expectedStatus: pick.status,
            expectedOwnerTeam: pick.ownerTeam,
            ownerTeam: owner,
            reason: "Resolve prior-season picks for the conference rehearsal",
          },
          "PATCH",
        );
      }
      board = (
        await admin<Write<Draft>>(path + "/select", {
          prospectId: prospect.id,
          expectedOwnerTeam: owner,
          moraleBoost: pick.pickNumber === 1,
        })
      ).data;
    }
  }

  async function simulate(mode: SimulationMode) {
    const { planVersion } = await admin<SimulationPreview>(
      "/simulate/preview",
      { mode },
    );
    let job = await admin<SimulationJob>("/simulate", {
      mode,
      planVersion,
      confirmed: true,
      confirmation: "FINISH",
    });
    await expect
      .poll(
        async () => {
          job = await admin<SimulationJob>(`/simulate/${String(job.id)}`);
          return job.status;
        },
        { timeout: 100_000, message: `Finish prior-season simulation ${mode}` },
      )
      .not.toBe("RUNNING");
    expect(job.status, job.error?.message).toBe("COMPLETED");
    return job.gameIds;
  }

  const teams = [...openingRosters.keys()].sort();
  for (const team of teams) {
    await admin(
      `/expansion/protections/${team}`,
      { playerSlugs: openingRosters.get(team)?.slice(0, 8) },
      "PUT",
    );
  }
  await admin("/expansion/lock", {});
  let expansion = (await admin<Write<Expansion>>("/expansion/coin-toss", {}))
    .data;
  for (const team of teams.slice(0, 24)) {
    const playerSlug = openingRosters.get(team)?.[8];
    expansion = (
      await admin<Write<Expansion>>("/expansion/picks", {
        team: expansion.onTheClock,
        playerSlug,
      })
    ).data;
  }
  await advance(2026, "EXPANSION_DRAFT");
  await admin(
    "/settings",
    {
      rosterMax: 28,
      expectedSeasonYear: 2026,
      reason: "Prepare prior-season rosters",
    },
    "PATCH",
  );
  const openingDraft = await admin<Write<Draft>>(
    "/draft/order",
    {
      expansionPicks: [
        { team: "SEA", round: 1, pickNumber: 16 },
        { team: "LVJ", round: 1, pickNumber: 24 },
        { team: "SEA", round: 2, pickNumber: 48 },
        { team: "LVJ", round: 2, pickNumber: 56 },
      ],
    },
    "PUT",
  );
  await fillDraft(openingDraft.data);

  for (let year = 2026; year < beforeYear; year++) {
    if (year > 2026) {
      await advance(year - 1, "COMPLETE");
      await advance(year, "OFFSEASON");
      const { data: lottery } = await admin<Write<Draft>>("/lottery/run", {});
      await admin("/lottery/reveal", {
        count: lottery.lottery.total,
        expectedSeasonYear: year,
        expectedRevealedCount: 0,
      });
      await advance(year, "DRAFT_LOTTERY");
      await fillDraft(await admin<Draft>("/draft"));
      await advance(year, "DRAFT");
    }
    await advance(year, year === 2026 ? "DRAFT" : "FREE_AGENCY");
    await simulate("TO_END_OF_SEASON");
    await advance(year, "REGULAR_SEASON");
    await admin("/playoffs/reveal", {
      gameIds: await simulate("FINISH_ROUND"),
    });
    await advance(year, "PLAY_IN");
    await admin("/playoffs/reveal", {
      gameIds: await simulate("FINISH_PLAYOFFS"),
    });
    await advance(year, "PLAYOFFS");
  }
}
