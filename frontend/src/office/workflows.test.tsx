import { cleanup, render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { MemoryRouter } from "react-router";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import App from "../App";
import { ApiError, type RequestOptions, type Transport } from "../api/transport";
import type { Audit, Draft, Pick, SimulationJob, Status, TeamDetail, Trade, TradeRequest, TradeValidation } from "../api/types";

const { admin, publicRead } = vi.hoisted(() => ({
  admin: vi.fn<(path: string, options?: RequestOptions) => unknown>(),
  publicRead: vi.fn<(path: string, options?: RequestOptions) => unknown>(),
}));

vi.mock("../api/client", async (importOriginal) => {
  const actual = await importOriginal<typeof import("../api/client")>();
  const transport: Transport = async <T,>(path: string, options?: RequestOptions) =>
    (path.startsWith("/admin/") ? admin(path, options) : publicRead(path, options)) as T;
  return { ...actual, fixtureMode: false, api: actual.createClient(transport) };
});

import recording from "../api/fixtures/regular.json";

const status: Status = { seasonYear: 2026, phase: "REGULAR_SEASON", simDay: 7, popularity: 50, tradeDeadlinePassed: false };
const overview = { status, pendingTrades: 0, pendingBids: 0, lastSimulation: null, audit: [] };
const settings = { seasonYear: 2026, salaryCap: 45, maxIndividualSalary: 3, rosterMin: 12, rosterMax: 15 };
const rejected = () => new ApiError("A valid League Office token is required.", 401, "UNAUTHORIZED");
const missing = () => new ApiError("No matching record.", 404, "NOT_FOUND");

function open(path: string) {
  render(<MemoryRouter initialEntries={[path]}><App /></MemoryRouter>);
  return userEvent.setup();
}

const dialog = (name: string) => screen.findByRole("dialog", { name });
const disabled = (button: HTMLElement) => (button as HTMLButtonElement).disabled;
const panel = (name: string) => within(screen.getByRole("heading", { name }).closest("section")!);
const get = (name: string | RegExp) => screen.getByRole("button", { name });

function calls(path: string, method: NonNullable<RequestOptions["method"]> = "GET") {
  return admin.mock.calls.filter(([route, options]) => route === path && (options?.method ?? "GET") === method).map(([, options]) => options);
}

async function confirm(user: ReturnType<typeof userEvent.setup>, title: string, label: string) {
  const modal = await dialog(title);
  await user.click(within(modal).getByRole("button", { name: label }));
}

function unexpected(path: string, options?: RequestOptions): never {
  throw new Error(`Unexpected ${options?.method ?? "GET"} request to ${path}`);
}

beforeEach(() => {
  sessionStorage.setItem("league-office-access", "rehearsal");
  admin.mockImplementation((path, options) => path === "/admin/overview" ? overview : unexpected(path, options));
  publicRead.mockImplementation((path, options) => {
    if (path === "/status") return status;
    const value = (recording as Record<string, unknown>)[path];
    return path === "/teams" && Array.isArray(value) ? { teams: value } : value ?? unexpected(path, options);
  });
});

afterEach(() => {
  cleanup();
  sessionStorage.clear();
  admin.mockReset();
  publicRead.mockReset();
});

const assets = [
  { fromTeam: "BOS", toTeam: "LAL", playerSlug: "jayson-tatum", playerName: "Jayson Tatum" },
  { fromTeam: "LAL", toTeam: "BOS", playerSlug: "luka-doncic", playerName: "Luka Dončić" },
];
const signed = [{ team: "BOS", signed: true }, { team: "LAL", signed: true }];

function setupTrade({ override = false, pending = false } = {}) {
  const base: Trade = {
    assets, participants: signed.map(({ team }) => ({ team, signed: false })), notes: null,
    id: 42, status: "PENDING", seasonYear: 2026, createdAt: "2026-12-11T00:00:00Z", decidedAt: null, revertedAt: null, decisionNotes: null,
  };
  let saved = pending ? base : undefined;
  const result: TradeValidation = override ? {
    valid: false, issues: [{ code: "ROSTER_LIMIT", message: "LAL would have 16 players, outside the 12–15 range.", team: "LAL", overridable: true }], teams: [],
  } : { valid: true, issues: [], teams: [] };
  admin.mockImplementation((path, options) => {
    switch (`${options?.method ?? "GET"} ${path}`) {
      case "GET /admin/overview": return overview;
      case "GET /admin/trades": return { trades: saved ? [saved] : [], nextOffset: null };
      case "GET /admin/trades/42":
        if (!saved) throw missing();
        return saved;
      case "POST /admin/trades/validate": {
        const body = options?.body as TradeRequest;
        return body.participants.every(({ signed }) => signed) ? result : {
          ...result, valid: false, issues: [{ code: "MISSING_SIGNATURE", team: null, message: "The JPD is missing signatures.", overridable: false }, ...result.issues],
        };
      }
      case "POST /admin/trades/approve": {
        const body = options?.body as TradeRequest;
        saved = { ...base, ...body, assets, status: "APPROVED", decidedAt: "2026-12-11T01:00:00Z" };
        return { data: { ...saved, checklist: assets }, auditId: 11, undoable: true };
      }
      case "POST /admin/trades/42/approve":
        saved = { ...base, participants: signed, status: "APPROVED", decidedAt: "2026-12-11T01:00:00Z" };
        return { data: { ...saved, checklist: assets }, auditId: 11, undoable: true };
      case "POST /admin/audit/11/undo":
        saved = pending ? base : undefined;
        return { data: status, auditId: 12, undoable: false };
      default: return unexpected(path, options);
    }
  });
}

async function signTrade(user: ReturnType<typeof userEvent.setup>) {
  for (const { team } of signed) await user.click(screen.getByRole("checkbox", { name: `JPD signature recorded for ${team}` }));
}

async function enterTrade(user: ReturnType<typeof userEvent.setup>) {
  const team1 = await screen.findByRole("combobox", { name: "Team 1" });
  await user.selectOptions(team1, "BOS");
  await user.selectOptions(screen.getByRole("combobox", { name: "Team 2" }), "LAL");
  await user.click(await screen.findByRole("checkbox", { name: "Jayson Tatum 4 cost" }));
  await user.click(await screen.findByRole("checkbox", { name: /Luka Dončić/ }));
  await signTrade(user);
}

describe("Trade recovery", () => {
  it("limits the builder to three teams, approves the signed assets, then removes the undone trade and its editor", async () => {
    setupTrade();
    const user = open("/office/trades");
    await user.click(await screen.findByRole("button", { name: "Add third team" }));
    expect(await screen.findByRole("combobox", { name: "Team 3" })).toBeTruthy();
    expect(screen.queryByRole("button", { name: "Add third team" })).toBeNull();
    await user.click(get("Remove team"));
    await enterTrade(user);
    await screen.findByText("✓ League checks passed");
    await user.click(get("Approve trade"));
    const confirm = await dialog("Approve this trade?");
    expect(document.activeElement).toBe(within(confirm).getByRole("button", { name: "Cancel" }));
    expect(confirm.getAttribute("aria-describedby")).toBe("confirm-detail");
    await user.click(within(confirm).getByRole("button", { name: "Approve trade" }));
    await screen.findByRole("heading", { name: "Cards to swap" });
    expect(panel("Cards to swap").getAllByRole("listitem").map((item) => item.textContent)).toEqual([
      "Jayson Tatum · BOS → LAL", "Luka Dončić · LAL → BOS",
    ]);
    expect(calls("/admin/trades", "POST")).toHaveLength(0);
    expect(calls("/admin/trades/approve", "POST").map((call) => JSON.parse(JSON.stringify(call?.body)))).toEqual([{
      participants: signed,
      assets: assets.map(({ fromTeam, toTeam, playerSlug }) => ({ fromTeam, toTeam, playerSlug })),
    }]);
    await user.click(await screen.findByRole("button", { name: /#42 .*Approved/ }));
    const outgoing = screen.getByRole("list", { name: "LAL outgoing assets" });
    expect(within(outgoing).getByText("Luka Dončić")).toBeTruthy();
    expect(within(outgoing).getByText("BOS")).toBeTruthy();
    await user.click(get("Undo"));
    await screen.findByText("Change undone.");
    await screen.findByRole("heading", { name: "Trade builder" });
    expect(screen.queryByRole("button", { name: /#42/ })).toBeNull();
    expect(screen.queryByRole("button", { name: "Revert trade" })).toBeNull();
  });

  it("requires an explanation when staff override a roster limit", async () => {
    setupTrade({ override: true });
    const user = open("/office/trades");
    await enterTrade(user);
    await waitFor(() => expect(disabled(get("Override with reason"))).toBe(false));
    await user.click(get("Override with reason"));
    const confirm = await dialog("Approve with an override?");
    const apply = within(confirm).getByRole("button", { name: "Approve with override" });
    expect(disabled(apply)).toBe(true);
    await user.type(within(confirm).getByRole("textbox", { name: "Override reason" }), "Temporary roster exception.");
    await user.click(apply);
    await screen.findByText("Trade approved.");
    expect(calls("/admin/trades/approve", "POST")[0]?.body).toEqual(expect.objectContaining({ overrideReason: "Temporary roster exception." }));
  });

  it("restores the authoritative pending trade and signatures after Undo", async () => {
    setupTrade({ pending: true });
    const user = open("/office/trades");
    await user.click(await screen.findByRole("button", { name: /#42 .*Pending/ }));
    await screen.findByRole("heading", { name: /Trade #42 · Pending/ });
    await signTrade(user);
    await screen.findByText("✓ League checks passed");
    await user.click(get("Approve trade"));
    await confirm(user, "Approve this trade?", "Approve trade");
    await screen.findByRole("heading", { name: "Cards to swap" });
    expect(calls("/admin/trades/42/approve", "POST")[0]?.body).toEqual({ signatures: ["BOS", "LAL"], overrideReason: undefined });
    await user.click(get("Undo"));
    await screen.findByRole("heading", { name: /Trade #42 · Pending/ });
    expect(screen.queryByRole("heading", { name: "Cards to swap" })).toBeNull();
    expect(screen.getAllByRole("checkbox", { name: /JPD signature recorded/ }).map((node) => (node as HTMLInputElement).checked)).toEqual([false, false]);
    expect(disabled(get("Approve trade"))).toBe(true);
  });
});

const running = {
  mode: "TO_END_OF_SEASON", fromDay: 8, toDay: 89, gameCount: 1312, upperBound: false,
  id: 4, status: "RUNNING", completedGames: 0, completedBatches: 0,
  gameIds: [], auditId: null, error: null, stage: null, injuries: null, completion: null,
} satisfies SimulationJob & { upperBound: boolean; stage: null; injuries: null; completion: null };

describe("Simulation recovery", () => {
  it("requires the finish phrase, shows live batches, and reports the actual committed games on cancel", async () => {
    let cancelled = false;
    admin.mockImplementation((path, options) => {
      switch (`${options?.method ?? "GET"} ${path}`) {
        case "GET /admin/overview": return overview;
        case "POST /admin/simulate/preview":
          return (options?.body as { mode: string }).mode === "DAY" ?
            { mode: "DAY", fromDay: 8, toDay: 8, gameCount: 0, upperBound: false } :
            { mode: "TO_END_OF_SEASON", fromDay: 8, toDay: 89, gameCount: 1312, upperBound: false };
        case "POST /admin/simulate": return running;
        case "POST /admin/simulate/4/cancel":
          cancelled = true;
          return running;
        case "GET /admin/simulate/4": return cancelled ?
          { ...running, status: "CANCELLED", completedGames: 2, completedBatches: 1, toDay: 8, gameIds: [2629, 2630], auditId: 50 } :
          { ...running, completedBatches: 1 };
        default: return unexpected(path, options);
      }
    });
    const user = open("/office/simulate");
    await screen.findByText("Advances the calendar through day 8. No games are scheduled in this span.");
    expect(disabled(get("Start simulation"))).toBe(false);
    await user.click(get("To end of season"));
    await screen.findByText("Simulates 1312 games, days 8–89.");
    await user.click(get("Start simulation"));
    let confirm = await dialog("Start simulation?");
    expect(document.activeElement).toBe(within(confirm).getByRole("button", { name: "Cancel" }));
    await user.click(within(confirm).getByRole("button", { name: "Cancel" }));
    expect(calls("/admin/simulate", "POST")).toHaveLength(0);
    await user.click(get("Start simulation"));
    confirm = await dialog("Start simulation?");
    const submit = within(confirm).getByRole("button", { name: "Simulate" });
    expect(disabled(submit)).toBe(true);
    await user.type(within(confirm).getByRole("textbox", { name: /Type FINISH/ }), "FINISH");
    await user.click(submit);
    await screen.findByText("Running · 1 batch processed");
    expect(screen.getByRole("progressbar").hasAttribute("value")).toBe(false);
    await user.click(get("Cancel after this batch"));
    await screen.findByText("Cancelled · 2 games committed");
    expect(screen.queryByRole("progressbar")).toBeNull();
    expect(screen.getByText("Game #2629").getAttribute("href")).toBe("/games/2629");
    expect(screen.getByText("Game #2630").getAttribute("href")).toBe("/games/2630");
    expect(calls("/admin/simulate/4/cancel", "POST")).toHaveLength(1);
    expect(calls("/admin/simulate", "POST")[0]?.body).toEqual(expect.objectContaining({ mode: "TO_END_OF_SEASON", confirmation: "FINISH" }));
  });

  it("clears a missing job receipt, links to the audit log, and allows another run", async () => {
    sessionStorage.setItem("league-office-simulation-job", "77");
    let reject: (error: Error) => void = () => {};
    const response = new Promise((_resolve, fail) => { reject = fail; });
    admin.mockImplementation((path, options) => {
      if (path === "/admin/overview") return overview;
      if (path === "/admin/simulate/preview") return { mode: "DAY", fromDay: 8, toDay: 8, gameCount: 12, upperBound: false };
      if (path === "/admin/simulate/77") return response;
      return unexpected(path, options);
    });
    open("/office/simulate");
    await screen.findByRole("heading", { name: "Resuming simulation" });
    expect(screen.queryByRole("button", { name: "Dismiss run" })).toBeNull();
    await screen.findByText("Simulates 12 games, days 8–8.");
    expect(disabled(get("Start simulation"))).toBe(true);
    await waitFor(() => expect(calls("/admin/simulate/77")).toHaveLength(1));
    reject(missing());
    expect((await screen.findByRole("link", { name: "View audit log" })).getAttribute("href")).toBe("/office/audit");
    expect(sessionStorage.getItem("league-office-simulation-job")).toBeNull();
    await waitFor(() => expect(disabled(get("Start simulation"))).toBe(false));
  });
});

describe("Office sessions", () => {
  it("checks a restored token, unlocks with a valid token, relocks, and removes private data after a 401", async () => {
    sessionStorage.setItem("league-office-access", "expired");
    let authorized = true;
    admin.mockImplementation((path, options) => {
      if (options?.token !== "rehearsal" || !authorized) throw rejected();
      if (path === "/admin/overview") return overview;
      if (path === "/admin/settings") return settings;
      return unexpected(path, options);
    });
    const user = open("/office/settings");
    await screen.findByRole("alert");
    expect(screen.queryByRole("heading", { name: "League settings" })).toBeNull();
    expect(sessionStorage.getItem("league-office-access")).toBeNull();
    const unlock = async () => {
      await user.type(screen.getByLabelText("Access token"), "rehearsal");
      await user.click(get("Unlock League Office"));
      await screen.findByRole("heading", { name: "2026–27 season limits" });
    };
    await unlock();
    await user.click(get("Lock"));
    expect(screen.queryByRole("heading", { name: "League settings" })).toBeNull();
    await unlock();
    authorized = false;
    await user.click(screen.getByRole("link", { name: "Audit Log" }));
    await screen.findByRole("heading", { name: "Staff access" });
    expect(screen.queryByRole("heading", { name: "Audit log" })).toBeNull();
    expect(screen.queryByRole("button", { name: "Lock" })).toBeNull();
  });

  it("keeps a sign-in usable when the browser blocks session storage", async () => {
    const fail = () => { throw new DOMException("Storage disabled", "SecurityError"); };
    vi.spyOn(window, "sessionStorage", "get").mockImplementation(fail);
    const user = open("/office");
    await user.type(await screen.findByLabelText("Access token"), "rehearsal");
    await user.click(get("Unlock League Office"));
    await screen.findByRole("heading", { name: "Dashboard" });
    await user.click(get("Lock"));
    await screen.findByRole("heading", { name: "Staff access" });
    vi.restoreAllMocks();
  });
});

function pick(status: Pick["status"]): Pick {
  return {
    id: 88, year: 2026, round: 1, originalTeam: "BOS", ownerTeam: status === "UNRESOLVED" ? null : "BOS",
    originalPickNumber: 1, pickNumber: 1, status, protectionNotes: null, resolutionNotes: null, moraleBoost: false, playerSlug: null,
  };
}

describe("Draft rulings", () => {
  it.each(["AVAILABLE", "UNRESOLVED"] as const)("sends a forfeit without an owner for a %s pick", async (initial) => {
    let board: Draft = {
      year: 2026, lottery: { ran: false, revealedCount: 0, total: 0, teams: [], slots: [] },
      picks: [pick(initial)], onTheClock: 88, prospects: [],
    };
    admin.mockImplementation((path, options) => {
      if (path === "/admin/overview") return { ...overview, status: { ...status, phase: "DRAFT" } };
      if (path === "/admin/draft") return board;
      if (path === "/admin/draft/picks/88" && options?.method === "PATCH") {
        const result = { ...pick("FORFEITED"), resolutionNotes: "No valid selection." };
        board = { ...board, onTheClock: null, picks: [result] };
        return { data: result, auditId: 22, undoable: true };
      }
      return unexpected(path, options);
    });
    const user = open("/office/draft");
    if (initial === "UNRESOLVED") {
      await screen.findByText("Resolve the on-the-clock pick to continue the draft.");
      expect(screen.queryByRole("button", { name: "Select prospect" })).toBeNull();
      await user.click(get(/Edit pick 1,/));
      await user.selectOptions(screen.getByRole("combobox", { name: "Status" }), "FORFEITED");
    } else await user.click(await screen.findByRole("button", { name: "Pass pick" }));
    const label = initial === "AVAILABLE" ? "Pass pick" : "Resolve pick";
    await user.type(panel(`${label} 1`).getByRole("textbox", { name: "Reason" }), "No valid selection.");
    await user.click(panel(`${label} 1`).getByRole("button", { name: label }));
    await confirm(user, initial === "AVAILABLE" ? "Pass the on-the-clock pick?" : "Apply this pick ruling?", label);
    await screen.findByText(initial === "AVAILABLE" ? "Draft pick passed." : "Draft pick resolved.");
    expect(calls("/admin/draft/picks/88", "PATCH")[0]?.body).toEqual({ status: "FORFEITED", reason: "No valid selection." });
    await waitFor(() => expect(disabled(get("Undo last pick"))).toBe(false));
    expect(document.activeElement).toBe(screen.getByRole("heading", { name: "Draft board" }));
    expect(screen.queryByRole("heading", { name: "Draft lottery" })).toBeNull();
  });
});

function auditEntry(): Audit {
  return {
    id: 52, kind: "SNAPSHOT_CREATED", seasonYear: 2026, simDay: 7, summary: "Pre-game checkpoint",
    teams: [], playerSlug: null, createdAt: "2026-12-11T00:00:00Z", actorNote: null,
    before: null, after: null, hasSnapshot: true, revertsId: null, rolledBackById: null,
  };
}

describe("Rollback previews", () => {
  it.each([
    { recoverable: false, nextOffset: null, message: "This checkpoint is unavailable." },
    { recoverable: true, nextOffset: 50, message: "The complete rollback impact is unavailable." },
  ])("refuses an unsafe rollback preview ($message)", async ({ recoverable, nextOffset, message }) => {
    const entry = auditEntry();
    admin.mockImplementation((path, options) => {
      if (path === "/admin/overview") return overview;
      if (path === "/admin/audit") return { entries: [entry], nextOffset: null };
      if (path === "/admin/snapshots/52") return { snapshot: { ...entry, recoverable }, affectedEntries: [], reactivatedEntries: [], nextOffset };
      return unexpected(path, options);
    });
    const user = open("/office/audit?offset=3.5&kind=legacy");
    await user.click(await screen.findByRole("button", { name: "Roll back to here" }));
    expect((await screen.findByRole("alert")).textContent).toContain(message);
    expect(screen.queryByRole("dialog")).toBeNull();
    expect(calls("/admin/snapshots/52/rollback", "POST")).toHaveLength(0);
    expect(calls("/admin/audit").find((call) => call?.query?.limit === 30)?.query).toEqual({ team: "", kind: "", offset: 0, limit: 30 });
  });
});

describe("Roster corrections", () => {
  it("sends only the changed contract term and keeps the form on rejection", async () => {
    const team = recording["/teams/BOS"] as TeamDetail;
    const tatum = recording["/players/jayson-tatum"];
    let contract = { status: "ACTIVE", salaryCost: 4, startSeasonYear: 2026, endSeasonYear: 2028 };
    let accepted = false;
    admin.mockImplementation((path, options) => {
      if (path === "/admin/overview") return overview;
      if (path === "/admin/settings") return settings;
      if (path === "/admin/players/jayson-tatum/contract" && options?.method === "PATCH") {
        if (!accepted) throw new ApiError("The active roster changed.", 409, "CONFLICT");
        contract = { ...contract, endSeasonYear: 2027 };
        return { data: contract, auditId: 13, undoable: true };
      }
      return unexpected(path, options);
    });
    const fallback = publicRead.getMockImplementation()!;
    publicRead.mockImplementation((path, options) => {
      if (path === "/players/jayson-tatum") return { ...tatum, player: { ...tatum.player, team: "BOS" }, contract };
      if (path === "/teams/BOS") return team;
      return fallback(path, options);
    });
    const user = open("/office/rosters");
    await user.selectOptions(await screen.findByRole("combobox", { name: "Team" }), "BOS");
    await user.selectOptions(await screen.findByRole("combobox", { name: "Player" }), "jayson-tatum");
    const edit = await screen.findByRole("spinbutton", { name: "Final season" }) as HTMLInputElement;
    await user.clear(edit);
    await user.type(edit, "2027");
    await user.type(screen.getByLabelText("Reason"), "Correct the paper contract.");
    await user.click(get("Amend contract"));
    await confirm(user, "Amend Jayson Tatum’s contract?", "Amend contract");
    expect((await screen.findByRole("alert")).textContent).toContain("The active roster changed.");
    expect(edit.value).toBe("2027");
    expect((screen.getByLabelText("Reason") as HTMLInputElement).value).toBe("Correct the paper contract.");
    accepted = true;
    await user.click(get("Amend contract"));
    await confirm(user, "Amend Jayson Tatum’s contract?", "Amend contract");
    await screen.findByText("Contract amended.");
    expect(calls("/admin/players/jayson-tatum/contract", "PATCH").map((call) => call?.body)).toEqual([
      { endSeasonYear: 2027, reason: "Correct the paper contract." },
      { endSeasonYear: 2027, reason: "Correct the paper contract." },
    ]);
  });
});

describe("Office write coordination", () => {
  it("waits for a write before offering Undo and drops an action that the server marks stale", async () => {
    const entry = auditEntry();
    let complete: (value: unknown) => void = () => {};
    const pending = new Promise((resolve) => { complete = resolve; });
    admin.mockImplementation((path, options) => {
      if (path === "/admin/overview") return overview;
      if (path === "/admin/settings" && options?.method === "PATCH") return pending;
      if (path === "/admin/settings") return settings;
      if (path === "/admin/audit") return { entries: [entry], nextOffset: null };
      if (path === "/admin/snapshots" && options?.method === "POST") return { data: entry, auditId: 52, undoable: false };
      if (path === "/admin/audit/11/undo" && options?.method === "POST") throw new ApiError("Only the latest change can be undone.", 409, "CONFLICT");
      return unexpected(path, options);
    });
    const user = open("/office/settings");
    const maximum = await screen.findByLabelText("Maximum roster size") as HTMLInputElement;
    await user.clear(maximum);
    await user.type(maximum, "16");
    await user.type(screen.getByLabelText("Reason"), "Committee vote.");
    await user.click(get("Save league limits"));
    await confirm(user, "Change league limits?", "Save limits");
    await waitFor(() => expect(disabled(maximum)).toBe(true));
    await user.click(screen.getByRole("link", { name: "Audit Log" }));
    const reason = await screen.findByRole("textbox", { name: "Reason" });
    expect((reason as HTMLInputElement).disabled).toBe(true);
    expect(disabled(get("Save snapshot"))).toBe(true);
    expect(screen.queryByRole("button", { name: "Undo" })).toBeNull();
    complete({ data: { ...settings, rosterMax: 16 }, auditId: 11, undoable: true });
    await user.click(await screen.findByRole("button", { name: "Undo" }));
    await screen.findByText("Only the latest change can be undone.");
    expect(screen.queryByRole("button", { name: "Undo" })).toBeNull();
    expect(calls("/admin/audit/11/undo", "POST")).toHaveLength(1);
    await user.click(get("Dismiss"));
    expect(screen.queryByText("Only the latest change can be undone.")).toBeNull();
  });

  it("excludes an unchanged cap and checks relationships before opening the limits dialog", async () => {
    admin.mockImplementation((path, options) => {
      if (path === "/admin/overview") return overview;
      if (path === "/admin/settings" && options?.method === "PATCH") {
        return { data: { ...settings, rosterMin: 10 }, auditId: 14, undoable: true };
      }
      if (path === "/admin/settings") return settings;
      return unexpected(path, options);
    });
    const user = open("/office/settings");
    const cap = await screen.findByLabelText("Team salary cap");
    const minimum = screen.getByLabelText("Minimum roster size");
    await user.type(screen.getByLabelText("Reason"), "Committee vote.");
    await user.clear(cap);
    await user.type(cap, "46");
    await user.clear(cap);
    await user.type(cap, "45");
    expect(disabled(get("Save league limits"))).toBe(true);
    await user.clear(minimum);
    await user.type(minimum, "20");
    await screen.findByText("The minimum roster size must be at most the maximum roster size.");
    expect(disabled(get("Save league limits"))).toBe(true);
    expect(screen.queryByRole("dialog")).toBeNull();
    await user.clear(minimum);
    await user.type(minimum, "10");
    await user.click(get("Save league limits"));
    expect(within(await dialog("Change league limits?")).queryByText(/Type CAPS/)).toBeNull();
    await confirm(user, "Change league limits?", "Save limits");
    await screen.findByText("League settings updated.");
    expect(calls("/admin/settings", "PATCH")[0]?.body).toEqual({ rosterMin: 10, reason: "Committee vote.", confirmation: undefined });
  });
});

describe("Office refreshes", () => {
  it("keeps a sibling tactics draft when saving a staff assignment refreshes the team", async () => {
    const baseline = recording["/teams/BOS"] as TeamDetail;
    const coach = { role: "HEAD_COACH", name: "Rehearsal coach", quality: 5, plan: null };
    let team = { ...baseline, tactics: null, staff: [] } as TeamDetail;
    const fallback = publicRead.getMockImplementation()!;
    publicRead.mockImplementation((path, options) => path === "/teams/BOS" ? team : fallback(path, options));
    admin.mockImplementation((path, options) => {
      if (path === "/admin/overview") return overview;
      if (path === "/admin/teams/BOS/staff/HEAD_COACH" && options?.method === "PUT") {
        team = { ...team, staff: [coach] };
        return { data: coach, auditId: 15, undoable: true };
      }
      return unexpected(path, options);
    });
    const user = open("/office/tactics");
    await user.selectOptions(await screen.findByRole("combobox", { name: "Team" }), "BOS");
    await user.type(await screen.findByLabelText("Tactics notes"), "Try a bigger lineup.");
    const coachName = panel("Head coach").getByLabelText("Staff name") as HTMLInputElement;
    await user.type(coachName, coach.name);
    await user.click(panel("Head coach").getByRole("button", { name: "Save staff" }));
    await confirm(user, "Apply staff assignment?", "Apply staff");
    await screen.findByText("Staff assignment saved.");
    await waitFor(() => expect(panel("Head coach").getByLabelText("Staff name")).toHaveProperty("value", coach.name));
    expect((screen.getByLabelText("Tactics notes") as HTMLTextAreaElement).value).toBe("Try a bigger lineup.");
  });

  it("reconciles a simulation while staff are on a different Office page", async () => {
    let complete: (result: unknown) => void = () => {};
    const progress = new Promise((resolve) => { complete = resolve; });
    sessionStorage.setItem("league-office-simulation-job", "4");
    admin.mockImplementation((path, options) => {
      if (path === "/admin/overview") return overview;
      if (path === "/admin/settings") return settings;
      if (path === "/admin/simulate/4") return progress;
      if (path === "/admin/audit/50/undo" && options?.method === "POST") return { data: status, auditId: 51, undoable: false };
      return unexpected(path, options);
    });
    const user = open("/office/settings");
    await screen.findByRole("heading", { name: "2026–27 season limits" });
    await waitFor(() => expect(calls("/admin/simulate/4")).toHaveLength(1));
    complete({ ...running, status: "COMPLETED", auditId: 50, completedGames: 1, completedBatches: 1, gameIds: [88] });
    await screen.findByText("Simulation completed.");
    expect(sessionStorage.getItem("league-office-simulation-job")).toBeNull();
    await user.click(get("Undo"));
    await screen.findByText("Change undone.");
    expect(calls("/admin/audit/50/undo", "POST")).toHaveLength(1);
  });
});
