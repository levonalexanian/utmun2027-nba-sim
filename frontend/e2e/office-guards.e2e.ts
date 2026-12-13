import assert from "node:assert/strict";
import { expect } from "@playwright/test";
import type {
  ApiProblem,
  OfficeDraft,
  SnapshotPreview,
  Status,
  Write,
} from "../src/api/types";
import { officeToken } from "./office";
import { seedSeason, test } from "./scenario";

test.use({
  seed: {
    apply: (db) => {
      seedSeason(db, "DRAFT");
    },
  },
});

test("rejects a write between the last impact read and the rollback", async ({
  request,
}) => {
  const headers = { Authorization: "Bearer " + officeToken() };
  const saved = await request.post("/api/admin/snapshots", {
    headers,
    data: { reason: "Before vote", actorNote: "Private note" },
  });
  expect(saved.status()).toBe(201);
  const { auditId } = (await saved.json()) as Write<unknown>;
  const route = "/api/admin/snapshots/" + String(auditId);
  const preview = (await (
    await request.get(route, { headers })
  ).json()) as SnapshotPreview;
  expect(preview.snapshot.actorNote).toBe("Private note");
  expect(preview.revision).toBe(auditId);
  const write = await request.post("/api/admin/popularity", {
    headers,
    data: { value: 66, reason: "Public vote" },
  });
  expect(write.status()).toBe(200);
  const rollback = await request.post(route + "/rollback", {
    headers,
    data: {
      revision: preview.revision,
      confirmation: "ROLLBACK",
      reason: "Outdated restore",
    },
  });
  expect(rollback.status()).toBe(409);
  expect(((await rollback.json()) as { error: ApiProblem }).error.code).toBe(
    "ROLLBACK_IMPACT_CHANGED",
  );
  expect(
    ((await (await request.get("/api/status")).json()) as Status).popularity,
  ).toBe(66);
});

test("checks season, limits, pick ownership and draft history when writing", async ({
  request,
}) => {
  const headers = { Authorization: "Bearer " + officeToken() };
  const post = (path: string, data: object) =>
    request.post("/api/admin" + path, { headers, data });
  const settings = (data: object) =>
    request.patch("/api/admin/settings", {
      headers,
      data: { rosterMax: 25, reason: "Vote", ...data },
    });
  expect((await settings({ expectedSeasonYear: 2027 })).status()).toBe(409);
  expect(
    (
      await settings({
        expectedSeasonYear: 2026,
        expectedSettings: { rosterMax: 15 },
      })
    ).status(),
  ).toBe(409);
  const stalePhase = await post("/phase/advance", {
    expectedSeasonYear: 2027,
    expectedPhase: "DRAFT",
    confirmation: "ADVANCE",
  });
  expect(((await stalePhase.json()) as { error: ApiProblem }).error.code).toBe(
    "INVALID_PHASE",
  );
  const order = await request.put("/api/admin/draft/order", {
    headers,
    data: {
      expansionPicks: [16, 24, 48, 56].map((pickNumber, i) => ({
        pickNumber,
        round: i < 2 ? 1 : 2,
        team: i % 2 ? "LVJ" : "SEA",
      })),
    },
  });
  expect(order.status()).toBe(200);
  const board = async () =>
    (await (
      await request.get("/api/admin/draft", { headers })
    ).json()) as OfficeDraft;
  const draft = await board();
  const pick = draft.picks.find((item) => item.id === draft.onTheClock);
  assert(pick, "Expected a pick on the clock");
  const path = "/draft/picks/" + String(pick.id);
  if (pick.status === "UNRESOLVED") {
    const ruling = await request.patch("/api/admin" + path, {
      headers,
      data: {
        expectedStatus: pick.status,
        status: "AVAILABLE",
        ownerTeam: pick.originalTeam,
        reason: "Committee ruling",
      },
    });
    expect(ruling.status()).toBe(200);
  }
  const owner = (await board()).picks.find(
    (item) => item.id === pick.id,
  )?.ownerTeam;
  const [prospect] = draft.prospects;
  assert(owner && prospect, "Expected an owner and a prospect for the pick");
  const selection = {
    prospectId: prospect.id,
    expectedOwnerTeam: owner,
    expectedPickNumber: 1,
  };
  expect(
    (
      await post(path + "/select", {
        ...selection,
        expectedOwnerTeam: owner === "BOS" ? "LAL" : "BOS",
      })
    ).status(),
  ).toBe(409);
  expect(
    (
      await post(path + "/select", { ...selection, expectedPickNumber: 2 })
    ).status(),
  ).toBe(409);
  const selected = await post(path + "/select", selection);
  expect(selected.status()).toBe(200);
  const { auditId } = (await selected.json()) as Write<unknown>;
  expect(
    (
      await post("/draft/picks/undo", {
        expectedSeasonYear: 2026,
        expectedAuditId: auditId - 1,
      })
    ).status(),
  ).toBe(409);
  expect(
    (
      await post("/draft/reset", {
        expectedSeasonYear: 2026,
        expectedAuditIds: [],
        confirmation: "RESET",
      })
    ).status(),
  ).toBe(409);
  expect((await board()).actions[0]).toMatchObject({
    auditId,
    id: pick.id,
    kind: "DRAFT_SELECTION",
  });
});
