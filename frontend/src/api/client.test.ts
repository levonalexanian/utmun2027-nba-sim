import { describe, expect, expectTypeOf, it, vi } from "vitest";
import { createClient } from "./create-client";
import {
  type RequestOptions,
  type Transport,
  httpTransport,
} from "./transport";
import type { SimulationJob, Status } from "./types";

const status: Status = {
  seasonYear: 2026,
  phase: "REGULAR_SEASON",
  simDay: 26,
  popularity: 60,
  tradeDeadlinePassed: false,
};
const job: SimulationJob = {
  id: 8,
  mode: "DAY",
  status: "RUNNING",
  fromDay: 27,
  toDay: 27,
  gameCount: 9,
  upperBound: false,
  completedGames: 0,
  completedBatches: 0,
  gameIds: [],
  auditId: null,
  stage: null,
  injuries: null,
  completion: null,
  error: null,
};

function jsonRequestBody(options?: RequestInit) {
  const body = options?.body;
  if (typeof body !== "string")
    throw new Error("Expected a serialized JSON request body.");
  const payload: unknown = JSON.parse(body);
  return payload;
}

describe("league HTTP client", () => {
  it("uses browser revalidation and decodes changed responses independently for each URL", async () => {
    const first = { seasonYear: 2026, day: 41, games: [], nextOffset: null };
    const second = { ...first, nextOffset: 50 };
    const otherDay = { ...first, day: 42 };
    const fetcher = vi
      .fn<typeof fetch>()
      .mockResolvedValueOnce(Response.json(first, { headers: { ETag: '"a"' } }))
      .mockResolvedValueOnce(
        Response.json(otherDay, { headers: { ETag: '"b"' } }),
      )
      .mockResolvedValueOnce(
        Response.json(second, { headers: { ETag: '"c"' } }),
      );
    const api = createClient(httpTransport(fetcher));
    await expect(api.schedule({ day: 41, team: "LAL" })).resolves.toEqual(
      first,
    );
    await expect(api.schedule({ day: 42 })).resolves.toEqual(otherDay);
    await expect(api.schedule({ day: 41, team: "LAL" })).resolves.toEqual(
      second,
    );
    expect(fetcher.mock.calls.map(([url]) => url)).toEqual([
      "/api/schedule?day=41&team=LAL",
      "/api/schedule?day=42",
      "/api/schedule?day=41&team=LAL",
    ]);
    for (const [, options] of fetcher.mock.calls) {
      expect(options).toMatchObject({ method: "GET", cache: "no-cache" });
      const headers = new Headers(options?.headers);
      expect(headers.has("If-None-Match")).toBe(false);
      expect(headers.has("Authorization")).toBe(false);
    }
  });

  it("authenticates private requests, keeps them uncached and sends typed confirmations", async () => {
    const rollback = { data: status, auditId: 31, undoable: true };
    const fetcher = vi
      .fn<typeof fetch>()
      .mockResolvedValueOnce(Response.json(rollback))
      .mockResolvedValueOnce(Response.json(job));
    const office = createClient(httpTransport(fetcher)).office("office-test");
    await expect(
      office.rollback(3, "ROLLBACK", "Incorrect draft configuration", 30),
    ).resolves.toEqual(rollback);
    await expect(office.job(8)).resolves.toEqual(job);
    const [write, read] = fetcher.mock.calls;
    expect(write?.[0]).toBe("/api/admin/snapshots/3/rollback");
    expect(write?.[1]).toMatchObject({ method: "POST", cache: "no-store" });
    expect(new Headers(write?.[1]?.headers).get("Authorization")).toBe(
      "Bearer office-test",
    );
    expect(new Headers(write?.[1]?.headers).get("Content-Type")).toBe(
      "application/json",
    );
    expect(jsonRequestBody(write?.[1])).toEqual({
      confirmation: "ROLLBACK",
      reason: "Incorrect draft configuration",
      revision: 30,
    });
    expect(read?.[0]).toBe("/api/admin/simulate/8");
    expect(read?.[1]).toMatchObject({ method: "GET", cache: "no-store" });
    expect(read?.[1]?.body).toBeUndefined();
    expect(new Headers(read?.[1]?.headers).get("Authorization")).toBe(
      "Bearer office-test",
    );
    expect(new Headers(read?.[1]?.headers).get("Content-Type")).toBeNull();
  });

  it("uses the same simulation selection for preview and launch and rejects a series on another mode", async () => {
    const span = {
      mode: "FINISH_SERIES",
      fromDay: 190,
      toDay: 199,
      gameCount: 7,
      upperBound: true,
    };
    const preview = { ...span, planVersion: "c1".repeat(32) };
    const fetcher = vi
      .fn<typeof fetch>()
      .mockResolvedValueOnce(Response.json(preview))
      .mockResolvedValueOnce(
        Response.json({ ...job, ...span }, { status: 202 }),
      )
      .mockResolvedValueOnce(Response.json(preview));
    const office = createClient(httpTransport(fetcher)).office("office-test");
    const selection = { mode: "FINISH_SERIES", seriesId: 12 } as const;
    const controller = new AbortController();
    await expect(
      office.simulatePreview(
        selection.mode,
        controller.signal,
        selection.seriesId,
      ),
    ).resolves.toEqual(preview);
    await expect(
      office.simulate({
        ...selection,
        planVersion: preview.planVersion,
        confirmed: true,
      }),
    ).resolves.toMatchObject({ mode: "FINISH_SERIES" });
    await expect(
      office.simulatePreview(selection, controller.signal),
    ).resolves.toEqual(preview);
    controller.abort();
    expect(fetcher.mock.calls[0]?.[1]?.signal?.aborted).toBe(true);
    const [previewBody, launchBody, alternatePreviewBody] =
      fetcher.mock.calls.map(([, options]) => options?.body);
    if (
      typeof previewBody !== "string" ||
      typeof launchBody !== "string" ||
      typeof alternatePreviewBody !== "string"
    )
      throw new Error("Expected JSON simulation requests.");
    expect(JSON.parse(previewBody)).toEqual(selection);
    expect(JSON.parse(launchBody)).toEqual({
      ...selection,
      planVersion: preview.planVersion,
      confirmed: true,
    });
    await expect(
      office.simulatePreview("DAY", undefined, 12),
    ).rejects.toMatchObject({ code: "INVALID_REQUEST" });
    await expect(
      office.simulate({ mode: "WEEK", planVersion: "week", seriesId: 12 }),
    ).rejects.toMatchObject({ code: "INVALID_REQUEST" });
    expect(JSON.parse(alternatePreviewBody)).toEqual(selection);
    expect(fetcher).toHaveBeenCalledTimes(3);
  });

  it("sends ownerless forfeitures and requires a reason and appropriate confirmation for limits", async () => {
    const request = vi.fn<(path: string, options?: RequestOptions) => void>();
    const transport: Transport = <T>(
      path: string,
      options?: RequestOptions,
    ) => {
      request(path, options);
      return Promise.resolve({ data: {}, auditId: 1, undoable: false } as T);
    };
    const office = createClient(transport).office("office-test");
    const pass = {
      expectedPickNumber: 9,
      expectedOwnerTeam: null,
      expectedStatus: "UNRESOLVED",
      status: "FORFEITED",
      reason: "Pass this pick",
    } as const;
    const owner = {
      expectedPickNumber: 10,
      expectedOwnerTeam: null,
      expectedStatus: "UNRESOLVED",
      status: "AVAILABLE",
      reason: "Conveyed",
      ownerTeam: "WAS",
    } as const;
    await office.resolvePick(1, pass);
    await office.resolvePick(2, owner);
    expect(request.mock.calls.map(([, options]) => options?.body)).toEqual([
      pass,
      owner,
    ]);
    expectTypeOf<{
      rosterMax: number;
      expectedSeasonYear: number;
    }>().not.toExtend<Parameters<typeof office.patchSettings>[0]>();
    expectTypeOf<typeof pass & { ownerTeam: string }>().not.toExtend<
      Parameters<typeof office.resolvePick>[1]
    >();
    await expect(
      office.patchSettings({
        expectedSeasonYear: 2026,
        expectedSettings: { rosterMin: 12, salaryCap: 45 },
        reason: "No limit",
      }),
    ).rejects.toMatchObject({ status: 400 });
    await expect(
      office.patchSettings({
        expectedSeasonYear: 2026,
        expectedSettings: { rosterMin: 12, salaryCap: 45 },
        salaryCap: 50,
        reason: "Vote",
      }),
    ).rejects.toMatchObject({ status: 400 });
    await office.patchSettings({
      expectedSeasonYear: 2026,
      expectedSettings: { rosterMin: 12, salaryCap: 45 },
      salaryCap: 50,
      reason: "Vote",
      confirmation: "CAPS",
    });
    await office.patchSettings({
      expectedSeasonYear: 2026,
      expectedSettings: { rosterMin: 12, salaryCap: 45 },
      rosterMin: 10,
      reason: "Vote",
    });
    expect(request).toHaveBeenCalledTimes(4);
  });

  it.each(["4", "Fri, 11 Dec 2026 15:00:04 GMT"])(
    "preserves the error envelope and Retry-After %s",
    async (retryAfter) => {
      vi.useFakeTimers();
      vi.setSystemTime(new Date("2026-12-11T15:00:00Z"));
      try {
        const fetcher = vi.fn<typeof fetch>().mockResolvedValue(
          Response.json(
            {
              error: {
                code: "RATE_LIMITED",
                message: "Wait before trying again.",
                details: { route: "trades" },
              },
            },
            { status: 429, headers: { "Retry-After": retryAfter } },
          ),
        );
        const office = createClient(httpTransport(fetcher)).office(
          "office-test",
        );
        await expect(
          office.proposeTrade({
            participants: [],
            assets: [],
            notes: "Keep this text",
          }),
        ).rejects.toMatchObject({
          message: "Wait before trying again.",
          status: 429,
          code: "RATE_LIMITED",
          retryAfter: 4000,
          details: { route: "trades" },
        });
      } finally {
        vi.useRealTimers();
      }
    },
  );

  it("rejects malformed JSON, nonobjects, and invalid success envelopes", async () => {
    const fetcher = vi
      .fn<typeof fetch>()
      .mockResolvedValueOnce(new Response("<html>"))
      .mockResolvedValueOnce(Response.json("league status"))
      .mockResolvedValueOnce(Response.json({ ...status, phase: "UNKNOWN" }))
      .mockResolvedValueOnce(
        Response.json({
          seasonYear: 2026,
          day: 1,
          games: [{ homeTeam: "LAL" }],
          nextOffset: null,
        }),
      )
      .mockResolvedValueOnce(
        Response.json({
          error: { code: "INVALID_REQUEST", message: "Wrong", details: null },
        }),
      );
    const api = createClient(httpTransport(fetcher));
    for (let i = 0; i < 3; i++)
      await expect(api.status()).rejects.toMatchObject({
        code: "INVALID_RESPONSE",
      });
    await expect(api.schedule()).rejects.toMatchObject({
      code: "INVALID_RESPONSE",
    });
    await expect(
      api.office("office-test").lockExpansion(),
    ).rejects.toMatchObject({ code: "INVALID_RESPONSE" });
  });

  it("uses the HTTP status for non-JSON and malformed error envelopes and locks only on 401", async () => {
    const fetcher = vi
      .fn<typeof fetch>()
      .mockResolvedValueOnce(new Response("<html>", { status: 502 }))
      .mockResolvedValueOnce(
        Response.json(
          { error: { message: 3, code: "INVALID" } },
          { status: 403 },
        ),
      )
      .mockResolvedValueOnce(new Response("Unauthorized", { status: 401 }));
    const unauthorized = vi.fn();
    const api = createClient(httpTransport(fetcher));
    await expect(api.status()).rejects.toMatchObject({
      status: 502,
      code: "HTTP_ERROR",
      message: /HTTP 502/,
    });
    const office = api.office("office-test", unauthorized);
    await expect(office.job(8)).rejects.toMatchObject({
      status: 403,
      code: "HTTP_ERROR",
      message: /HTTP 403/,
    });
    expect(unauthorized).not.toHaveBeenCalled();
    await expect(office.job(8)).rejects.toMatchObject({
      status: 401,
      code: "HTTP_ERROR",
    });
    expect(unauthorized).toHaveBeenCalledTimes(1);
  });

  it.each([true, false])(
    "preserves a body-read abort, including on 401 (body read rejects=%s)",
    async (reject) => {
      const controller = new AbortController();
      const reason = new DOMException("Cancelled league read", "AbortError");
      let start!: () => void;
      const reading = new Promise<void>((resolve) => {
        start = resolve;
      });
      const response = new Response(null, { status: 401 });
      vi.spyOn(response, "json").mockImplementation(
        () =>
          new Promise((resolve, fail) => {
            controller.signal.addEventListener(
              "abort",
              () => {
                if (reject) fail(reason);
                else
                  resolve({
                    error: {
                      code: "UNAUTHORIZED",
                      message: "Invalid token.",
                      details: null,
                    },
                  });
              },
              { once: true },
            );
            start();
          }),
      );
      const unauthorized = vi.fn();
      const request = createClient(
        httpTransport(vi.fn().mockResolvedValue(response)),
      ).office("office-test", unauthorized);
      const pending = request.job(8, controller.signal);
      await reading;
      controller.abort(reason);
      await expect(pending).rejects.toBe(reason);
      expect(unauthorized).not.toHaveBeenCalled();
    },
  );
});

describe("rollback impact", () => {
  const entry = {
    id: 3,
    seasonYear: 2026,
    simDay: 0,
    kind: "SNAPSHOT_CREATED",
    summary: "Opening checkpoint",
    teams: [],
    playerSlug: null,
    actorNote: null,
    before: null,
    after: null,
    hasSnapshot: true,
    revertsId: null,
    rolledBackById: null,
    createdAt: "2026-12-11T15:00:00Z",
  };
  const affected = Array.from({ length: 100 }, (_, index) => ({
    ...entry,
    id: 104 - index,
  }));
  const first = {
    revision: 104,
    snapshot: { ...entry, recoverable: true },
    affectedEntries: affected,
    reactivatedEntries: [],
    nextOffset: 100,
  };
  const last = {
    ...first,
    affectedEntries: [],
    reactivatedEntries: [{ ...entry, id: 2 }],
    nextOffset: null,
  };

  function setup(...responses: unknown[]) {
    const fetcher = vi.fn<typeof fetch>();
    for (const response of responses)
      fetcher.mockResolvedValueOnce(Response.json(response));
    return {
      fetcher,
      office: createClient(httpTransport(fetcher)).office("office-test"),
    };
  }

  it("reads one full page without another inspection and checks revisions across larger previews", async () => {
    const { office, fetcher } = setup(last, last, first, last);
    await expect(
      office.snapshot(3, undefined, { limit: 1, offset: 100 }),
    ).resolves.toEqual(last);
    await expect(office.snapshot(3)).resolves.toEqual(last);
    await expect(office.snapshot(3)).resolves.toEqual({
      ...last,
      affectedEntries: affected,
    });
    expect(fetcher.mock.calls.map(([url]) => url)).toEqual([
      "/api/admin/snapshots/3?limit=1&offset=100",
      "/api/admin/snapshots/3?limit=100",
      "/api/admin/snapshots/3?limit=100",
      "/api/admin/snapshots/3?limit=100&offset=100",
    ]);
  });

  it("rejects a change during pagination, a repeated offset, and missing or unreadable audit entries", async () => {
    await expect(
      setup(first, { ...last, revision: 105 }).office.snapshot(3),
    ).rejects.toMatchObject({ status: 409, code: "ROLLBACK_IMPACT_CHANGED" });
    for (const pages of [
      [first, first],
      [first, { ...last, revision: undefined }],
      [{ ...first, affectedEntries: affected.slice(1) }],
      [first, { ...last, revision: "bad" }],
      [{ ...last, affectedEntries: [{}] }],
      [{ ...last, reactivatedEntries: [{ ...entry, summary: "" }] }],
    ])
      await expect(setup(...pages).office.snapshot(3)).rejects.toMatchObject({
        code: "INVALID_RESPONSE",
      });
  });
});

describe("response validation and request lifetime", () => {
  it("checks the nested payload before trusting a successful HTTP response", async () => {
    const fetcher = vi.fn<typeof fetch>();
    const api = createClient(httpTransport(fetcher));
    const office = api.office("staff");
    const invalid = async (
      call: () => Promise<unknown>,
      data: unknown,
      status = 200,
    ) => {
      fetcher.mockResolvedValueOnce(Response.json(data, { status }));
      await expect(call()).rejects.toMatchObject({
        code: "INVALID_RESPONSE",
        status,
      });
    };
    await invalid(api.standings, {
      conferences: [null],
      divisions: [],
      seasonYear: 2026,
    });
    await invalid(() => api.teams(), { teams: [null] });
    await invalid(office.overview, {});
    await invalid(office.overview, {
      status,
      pendingTrades: 0,
      pendingBids: 0,
      lastSimulation: null,
      audit: [{}],
    });
    await invalid(() => office.job(8), { ...job, status: "DONE" });
    await invalid(() => office.cancelJob(8), {});
    await invalid(() => office.simulatePreview("DAY"), job);
    await invalid(
      () => office.simulate({ mode: "DAY", planVersion: "a" }),
      {},
      202,
    );
    await invalid(
      () => office.simulate({ mode: "DAY", planVersion: "a" }),
      null,
      202,
    );
    await invalid(
      () =>
        office.phase({
          expectedPhase: "DRAFT",
          expectedSeasonYear: 2026,
          confirmation: "ADVANCE",
        }),
      { data: [], auditId: 1, undoable: true },
    );
    await invalid(
      () => office.saveSnapshot("Checkpoint"),
      { data: {}, auditId: 1, undoable: false },
      201,
    );
    await invalid(() => office.rotation("SEA", [], []), {
      data: [null],
      auditId: 1,
      undoable: false,
    });
  });

  it("reuses decoded public data only for the matching URL and validator", async () => {
    const response = () =>
      Response.json(status, { headers: { ETag: '"unchanged"' } });
    const repeat = response();
    const parse = vi.spyOn(repeat, "json");
    const api = createClient(
      httpTransport(
        vi.fn().mockResolvedValueOnce(response()).mockResolvedValueOnce(repeat),
      ),
    );
    expect(await api.status()).toBe(await api.status());
    expect(parse).not.toHaveBeenCalled();
  });

  it("honors the shared administrative cooldown across keys without replaying writes", async () => {
    vi.useFakeTimers();
    try {
      const fetcher = vi
        .fn<typeof fetch>()
        .mockResolvedValueOnce(
          new Response(null, { status: 429, headers: { "Retry-After": "5" } }),
        )
        .mockResolvedValueOnce(
          Response.json({
            valid: true,
            canSubmit: true,
            validationVersion: "a".repeat(64),
            issues: [],
            teams: [],
          }),
        );
      const office = createClient(httpTransport(fetcher)).office("staff");
      const request = { participants: [], assets: [], notes: null };
      await expect(office.validateTrade(request)).rejects.toMatchObject({
        status: 429,
      });
      const controller = new AbortController();
      const cancelled = office.validateTrade(request, controller.signal);
      controller.abort();
      await expect(cancelled).rejects.toMatchObject({ name: "AbortError" });
      const next = office.validateTrade({ ...request, notes: "Updated" });
      await vi.advanceTimersByTimeAsync(4000);
      await expect(office.lockExpansion()).rejects.toMatchObject({
        retryAfter: 1000,
      });
      expect(fetcher).toHaveBeenCalledTimes(1);
      await vi.advanceTimersByTimeAsync(1000);
      await expect(next).resolves.toMatchObject({ valid: true });
      expect(fetcher).toHaveBeenCalledTimes(2);
    } finally {
      vi.useRealTimers();
    }
  });

  it("bounds both login and write body reads and warns about an unknown outcome", async () => {
    vi.useFakeTimers();
    try {
      const fetcher = vi.fn<typeof fetch>((_, options) => {
        const response = new Response();
        vi.spyOn(response, "json").mockImplementation(
          () =>
            new Promise((_, reject) => {
              const signal = options?.signal;
              if (!signal) {
                reject(new Error("Expected a request cancellation signal."));
                return;
              }
              signal.addEventListener("abort", () => {
                const cause: unknown = signal.reason;
                reject(
                  cause instanceof Error
                    ? cause
                    : new Error("Request cancelled."),
                );
              });
            }),
        );
        return Promise.resolve(response);
      });
      const office = createClient(httpTransport(fetcher)).office("staff");
      const read = expect(office.overview()).rejects.toMatchObject({
        code: "REQUEST_TIMEOUT",
      });
      const write = expect(office.lockExpansion()).rejects.toMatchObject({
        code: "WRITE_TIMEOUT",
        message: /unknown/,
      });
      await vi.advanceTimersByTimeAsync(15_000);
      await Promise.all([read, write]);
      expect(fetcher).toHaveBeenCalledTimes(2);
    } finally {
      vi.useRealTimers();
    }
  });
});
