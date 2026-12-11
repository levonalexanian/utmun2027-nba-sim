import { cleanup, render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { MemoryRouter } from "react-router";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import App from "../App";
import type { RequestOptions, Transport } from "../api/transport";
import type { SimulationJob, Status, Trade, TradeRequest, TradeValidation } from "../api/types";

const { officeRequest } = vi.hoisted(() => ({ officeRequest: vi.fn<(path: string, options?: RequestOptions) => unknown>() }));

vi.mock("../api/client", async (importOriginal) => {
  const actual = await importOriginal<typeof import("../api/client")>();
  const { mockTransport } = await import("../api/mock");
  const transport: Transport = async <T,>(path: string, options?: RequestOptions) =>
    path.startsWith("/admin/") ? officeRequest(path, options) as T : mockTransport<T>(path, options);
  return { ...actual, fixtureMode: false, api: actual.createClient(transport) };
});

const status: Status = { seasonYear: 2026, phase: "REGULAR_SEASON", simDay: 7, popularity: 50, tradeDeadlinePassed: false };
const overview = { status, pendingTrades: 0, pendingBids: 0, lastSimulation: null, audit: [] };

function open(path: string) {
  render(<MemoryRouter initialEntries={[path]}><App /></MemoryRouter>);
  return userEvent.setup();
}

async function dialog(name: string) {
  return screen.findByRole("dialog", { name });
}

beforeEach(() => {
  sessionStorage.setItem("league-office-access", "rehearsal");
  officeRequest.mockReset();
});

afterEach(() => {
  cleanup();
  sessionStorage.clear();
});

function setupTrade(override = false) {
  let saved: Trade | undefined;
  const result: TradeValidation = override ? {
    valid: false, issues: [{ code: "ROSTER_LIMIT", message: "LAL would have 16 players, outside the 12–15 range.", team: "LAL", overridable: true }], teams: [],
  } : { valid: true, issues: [], teams: [] };
  officeRequest.mockImplementation((path, options) => {
    switch (path) {
      case "/admin/trades": return { trades: saved ? [saved] : [], nextOffset: null };
      case "/admin/trades/validate": return result;
      case "/admin/trades/approve": {
        const body = options?.body as TradeRequest;
        const names: Record<string, string> = { "jayson-tatum": "Jayson Tatum", "luka-doncic": "Luka Dončić" };
        const assets = body.assets.map((asset) => {
          if (!asset.playerSlug) return asset;
          return { ...asset, playerName: names[asset.playerSlug] };
        });
        saved = { ...body, assets, id: 42, status: "APPROVED", seasonYear: 2026, createdAt: "", decidedAt: "", revertedAt: null, decisionNotes: null };
        return { data: { ...saved, checklist: body.assets }, auditId: 11, undoable: true };
      }
      case "/admin/trades/42": return saved;
      case "/admin/audit/11/undo":
        saved = undefined;
        return { data: status, auditId: 12, undoable: false };
      default: throw new Error(`Unexpected request to ${path}`);
    }
  });
}

async function enterTrade(user: ReturnType<typeof userEvent.setup>) {
  const team1 = await screen.findByRole("combobox", { name: "Team 1" });
  await waitFor(() => expect(within(team1).getByRole("option", { name: /Boston Celtics/ })).toBeTruthy());
  await user.selectOptions(team1, "BOS");
  await user.selectOptions(screen.getByRole("combobox", { name: "Team 2" }), "LAL");
  await user.click(await screen.findByRole("checkbox", { name: "Jayson Tatum 4 cost" }));
  await user.click(await screen.findByRole("checkbox", { name: /Luka Dončić/ }));
  for (const signature of screen.getAllByRole("checkbox", { name: "JPD signature recorded" })) await user.click(signature);
}

describe("League Office workflows", () => {
  it("limits the builder to three teams and approves a new signed trade in one request", async () => {
    setupTrade();
    const user = open("/office/trades");
    await user.click(await screen.findByRole("button", { name: "Add third team" }));
    expect(screen.getByRole("combobox", { name: "Team 3" })).toBeTruthy();
    expect(screen.queryByRole("button", { name: "Add third team" })).toBeNull();
    await user.click(screen.getByRole("button", { name: "Remove team" }));
    await enterTrade(user);
    await screen.findByText("✓ League checks passed");
    await user.click(screen.getByRole("button", { name: "Approve trade" }));
    const confirm = await dialog("Approve this trade?");
    expect(document.activeElement).toBe(within(confirm).getByRole("button", { name: "Cancel" }));
    await user.click(within(confirm).getByRole("button", { name: "Approve trade" }));
    expect(await screen.findByRole("heading", { name: "Cards to swap" })).toBeTruthy();
    expect(within(screen.getByRole("heading", { name: "Cards to swap" }).closest("section")!).getByText(/Luka Dončić/)).toBeTruthy();
    const writes = officeRequest.mock.calls.filter(([, options]) => options?.method === "POST").map(([path]) => path);
    expect(writes).not.toContain("/admin/trades");
    expect(writes.filter((path) => path === "/admin/trades/approve")).toHaveLength(1);
    await user.click(await screen.findByRole("button", { name: /#42 .*Approved/ }));
    const incoming = screen.getByRole("list", { name: "LAL outgoing assets" });
    expect(within(incoming).getByText("Luka Dončić")).toBeTruthy();
    expect(within(incoming).getByText("BOS")).toBeTruthy();
    await user.click(screen.getByRole("button", { name: "Undo" }));
    await screen.findByText("Change undone.");
    await waitFor(() => expect(screen.queryByRole("button", { name: /#42/ })).toBeNull());
  });

  it("requires an explanation when staff override a roster limit", async () => {
    setupTrade(true);
    const user = open("/office/trades");
    await enterTrade(user);
    await user.click(await screen.findByRole("button", { name: "Override with reason" }));
    const confirm = await dialog("Approve with an override?");
    const apply = within(confirm).getByRole("button", { name: "Approve with override" }) as HTMLButtonElement;
    expect(apply.disabled).toBe(true);
    await user.type(within(confirm).getByRole("textbox", { name: "Override reason" }), "The league approved a temporary roster exception.");
    expect(apply.disabled).toBe(false);
    await user.click(apply);
    await screen.findByText("Trade approved.");
    expect(officeRequest).toHaveBeenCalledWith("/admin/trades/approve", expect.objectContaining({
      body: expect.objectContaining({ overrideReason: "The league approved a temporary roster exception." }),
    }));
  });

  it("requires the typed finish phrase and links all committed games by day range", async () => {
    const preview = { mode: "TO_END_OF_SEASON", fromDay: 8, toDay: 89, gameCount: 1312 };
    const running: SimulationJob = {
      ...preview, mode: "TO_END_OF_SEASON", id: 4, status: "RUNNING", completedGames: 0, completedBatches: 0,
      gameIds: [], auditId: null, error: null,
    };
    officeRequest.mockImplementation((path) => {
      switch (path) {
        case "/admin/overview": return overview;
        case "/admin/simulate/preview": return preview;
        case "/admin/simulate": return running;
        case "/admin/simulate/4": return { ...running, status: "COMPLETED", completedGames: 1312, completedBatches: 82, auditId: 50 };
        default: throw new Error(`Unexpected request to ${path}`);
      }
    });
    const user = open("/office/simulate");
    await user.click(await screen.findByRole("button", { name: "To end of season" }));
    await screen.findByText("Simulates 1312 games, days 8–89.");
    const start = screen.getByRole("button", { name: "Start simulation" });
    await user.click(start);
    let confirm = await dialog("Start simulation?");
    expect(document.activeElement).toBe(within(confirm).getByRole("button", { name: "Cancel" }));
    await user.click(within(confirm).getByRole("button", { name: "Cancel" }));
    expect(officeRequest.mock.calls.some(([path]) => path === "/admin/simulate")).toBe(false);
    await user.click(start);
    confirm = await dialog("Start simulation?");
    const submit = within(confirm).getByRole("button", { name: "Simulate" }) as HTMLButtonElement;
    expect(submit.disabled).toBe(true);
    await user.type(within(confirm).getByRole("textbox", { name: /Type FINISH/ }), "FINISH");
    await user.click(submit);
    expect(await screen.findByRole("progressbar")).toBeTruthy();
    const results = await screen.findByRole("link", { name: "View days 8–89" });
    expect(results.getAttribute("href")).toBe("/schedule?fromDay=8&toDay=89");
    expect(officeRequest).toHaveBeenCalledWith("/admin/simulate", expect.objectContaining({
      body: expect.objectContaining({ mode: "TO_END_OF_SEASON", confirmation: "FINISH" }),
    }));
  });
});
