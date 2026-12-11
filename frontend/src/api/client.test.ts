import { describe, expect, it, vi } from "vitest";
import { createClient } from "./client";
import { ApiError, httpTransport } from "./transport";

describe("league HTTP client", () => {
  it("revalidates public reads by ETag and returns the previous body on 304", async () => {
    const payload = { seasonYear: 2026, day: 41, games: [], nextOffset: null };
    const fetcher = vi.fn<typeof fetch>()
      .mockResolvedValueOnce(Response.json(payload, { headers: { ETag: '"41"' } }))
      .mockResolvedValueOnce(new Response(null, { status: 304 }));
    const api = createClient(httpTransport(fetcher));
    const query = { day: 41, team: "LAL", stage: "" };
    await expect(api.schedule(query)).resolves.toEqual(payload);
    await expect(api.schedule(query)).resolves.toEqual(payload);
    expect(fetcher.mock.calls[1]?.[0]).toBe("/api/schedule?day=41&team=LAL");
    const headers = new Headers(fetcher.mock.calls[1]?.[1]?.headers);
    expect(headers.get("If-None-Match")).toBe('"41"');
    expect(headers.has("Authorization")).toBe(false);
  });

  it("authenticates private requests, keeps them uncached and sends typed confirmations", async () => {
    const fetcher = vi.fn<typeof fetch>().mockImplementation(async () => Response.json({ data: {}, auditId: 4, undoable: true }));
    const office = createClient(httpTransport(fetcher)).office("office-test");
    await office.rollback(3, "ROLLBACK", "Incorrect draft configuration");
    await office.job(8);
    expect(fetcher.mock.calls[0]?.[0]).toBe("/api/admin/snapshots/3/rollback");
    const write = fetcher.mock.calls[0]?.[1];
    expect(new Headers(write?.headers).get("Authorization")).toBe("Bearer office-test");
    expect(new Headers(write?.headers).get("Content-Type")).toBe("application/json");
    expect(JSON.parse(String(write?.body))).toEqual({ confirmation: "ROLLBACK", reason: "Incorrect draft configuration" });
    expect(fetcher.mock.calls[1]?.[1]?.cache).toBe("no-store");
  });

  it("preserves the server's reason and retry delay when a write fails", async () => {
    const fetcher = vi.fn<typeof fetch>().mockResolvedValue(Response.json({
      error: { code: "RATE_LIMITED", message: "Wait before trying again.", details: { route: "trades" } },
    }, { status: 429, headers: { "Retry-After": "4" } }));
    const office = createClient(httpTransport(fetcher)).office("office-test");
    const response = office.proposeTrade({ participants: [], assets: [], notes: "Keep this text" });
    await expect(response).rejects.toBeInstanceOf(ApiError);
    await expect(response).rejects.toMatchObject({
      message: "Wait before trying again.", status: 429, code: "RATE_LIMITED",
      retryAfter: 4000, details: { route: "trades" },
    });
  });
});
