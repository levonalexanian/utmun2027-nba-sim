import assert from "node:assert/strict";
import {
  fireEvent,
  render,
  screen,
  waitFor,
  within,
} from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { MemoryRouter } from "react-router";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import App from "../App";
import {
  ApiError,
  isRecord,
  type RequestOptions,
  type Transport,
} from "../api/transport";
import type {
  Audit,
  OfficeDraft,
  Pick,
  SimulationJob,
  Status,
  TeamDetail,
  Trade,
  TradeRequest,
  TradeValidation,
} from "../api/types";
import recording from "../api/fixtures/regular.json";
import { createFixtureTransport } from "../api/mock";

const { admin, publicRead } = vi.hoisted(() => ({
  admin: vi.fn<(path: string, options?: RequestOptions) => unknown>(),
  publicRead: vi.fn<(path: string, options?: RequestOptions) => unknown>(),
}));

vi.mock("../api/client", async () => {
  const { createClient } = await import("../api/create-client");
  const transport: Transport = async <T,>(
    path: string,
    options?: RequestOptions,
  ) =>
    Promise.resolve(
      (path.startsWith("/admin/")
        ? admin(path, options)
        : publicRead(path, options)) as T,
    );
  return { fixtureMode: false, api: createClient(transport) };
});

const readRegular = createFixtureTransport("regular");
const status: Status = {
  seasonYear: 2026,
  phase: "REGULAR_SEASON",
  simDay: 7,
  popularity: 50,
  tradeDeadlinePassed: false,
};
const overview = {
  status,
  pendingTrades: 0,
  pendingBids: 0,
  lastSimulation: null,
  audit: [],
};
const settings = {
  seasonYear: 2026,
  salaryCap: 45,
  maxIndividualSalary: 3,
  rosterMin: 12,
  rosterMax: 15,
};
const rejected = () =>
  new ApiError("A valid League Office token is required.", 401, "UNAUTHORIZED");
const missing = () => new ApiError("No matching record.", 404, "NOT_FOUND");

function open(path: string) {
  const { unmount } = render(
    <MemoryRouter initialEntries={[path]}>
      <App />
    </MemoryRouter>,
  );
  return Object.assign(userEvent.setup(), { unmount });
}

const dialog = (name: string) => screen.findByRole("dialog", { name });
const disabled = (button: HTMLElement) =>
  (button as HTMLButtonElement).disabled;
function panel(name: string) {
  const section = screen.getByRole("heading", { name }).closest("section");
  assert(section, "Expected a section for " + name);
  return within(section);
}
const get = (name: string | RegExp) => screen.getByRole("button", { name });

function calls(
  path: string,
  method: NonNullable<RequestOptions["method"]> = "GET",
) {
  return admin.mock.calls
    .filter(
      ([route, options]) =>
        route === path && (options?.method ?? "GET") === method,
    )
    .map(([, options]) => options);
}

async function confirm(
  user: ReturnType<typeof userEvent.setup>,
  title: string,
  label: string,
) {
  const modal = await dialog(title);
  await user.click(within(modal).getByRole("button", { name: label }));
}

const unexpectedRequests: string[] = [];

function unexpected(path: string, options?: RequestOptions): never {
  unexpectedRequests.push(`${options?.method ?? "GET"} ${path}`);
  throw new Error(`Unexpected ${options?.method ?? "GET"} request to ${path}`);
}

beforeEach(() => {
  sessionStorage.setItem("league-office-access", "rehearsal");
  admin.mockImplementation((path, options) =>
    !options?.method && path === "/admin/overview"
      ? overview
      : unexpected(path, options),
  );
  publicRead.mockImplementation((path, options) =>
    path === "/status" ? status : readRegular(path, options),
  );
});

afterEach(() => {
  vi.restoreAllMocks();
  sessionStorage.clear();
  admin.mockReset();
  publicRead.mockReset();
  expect(unexpectedRequests.splice(0)).toEqual([]);
});

const assets = [
  {
    fromTeam: "BOS",
    toTeam: "LAL",
    playerSlug: "jayson-tatum",
    playerName: "Jayson Tatum",
  },
  {
    fromTeam: "LAL",
    toTeam: "BOS",
    playerSlug: "luka-doncic",
    playerName: "Luka Dončić",
  },
];
const signed = [
  { team: "BOS", signed: true },
  { team: "LAL", signed: true },
];

function setupTrade({
  override = false,
  pending = false,
  rejectApproval = false,
} = {}) {
  const base: Trade = {
    assets,
    participants: signed.map(({ team }) => ({
      team,
      signed: pending && team === "BOS",
    })),
    notes: null,
    id: 42,
    status: "PENDING",
    seasonYear: 2026,
    createdAt: "2026-12-11T00:00:00Z",
    decidedAt: null,
    revertedAt: null,
    decisionNotes: null,
  };
  let saved = pending ? base : undefined;
  if (override) {
    const fallback = publicRead.getMockImplementation();
    assert(fallback, "Expected the regular season fixture");
    publicRead.mockImplementation((path, options) => {
      if (path !== "/teams/LAL" && path !== "/teams/BOS")
        return fallback(path, options);
      const profile = path.endsWith("LAL")
        ? recording.teamProfiles.LAL
        : recording.teamProfiles.BOS;
      return { ...profile, cap: { ...profile.cap, rosterMax: 15 } };
    });
  }
  const verdict: TradeValidation = override
    ? {
        canSubmit: true,
        validationVersion: "limit",
        valid: false,
        issues: [
          {
            code: "ROSTER_LIMIT",
            message: "LAL would have 16 players, outside the 12–15 range.",
            team: "LAL",
            overridable: true,
          },
        ],
        teams: [],
      }
    : {
        canSubmit: true,
        validationVersion: "valid",
        valid: true,
        issues: [],
        teams: [],
      };
  admin.mockImplementation((path, options) => {
    switch (`${options?.method ?? "GET"} ${path}`) {
      case "GET /admin/overview":
        return overview;
      case "GET /admin/trades":
        return { trades: saved ? [saved] : [], nextOffset: null };
      case "GET /admin/trades/42":
        if (!saved) throw missing();
        return saved;
      case "POST /admin/trades/validate": {
        const body = options?.body as TradeRequest;
        if (!body.assets.length) return unexpected(path, options);
        const teams = body.participants.map(({ team }) => {
          const { cap } =
            recording.teamProfiles[team as keyof typeof recording.teamProfiles];
          let count = cap.rosterCount;
          let cost = cap.used;
          for (const asset of body.assets) {
            const delta =
              Number(asset.toTeam === team) - Number(asset.fromTeam === team);
            if (asset.playerSlug) {
              count += delta;
              cost += delta * 4;
            }
          }
          return {
            team,
            capBefore: cap.used,
            capAfter: cost,
            salaryCap: cap.limit,
            rosterBefore: cap.rosterCount,
            rosterAfter: count,
            rosterMin: cap.rosterMin,
            rosterMax: override ? 15 : cap.rosterMax,
          };
        });
        const result = { ...verdict, teams };
        return body.participants.every(({ signed }) => signed)
          ? result
          : {
              ...result,
              valid: false,
              issues: [
                {
                  code: "MISSING_SIGNATURE",
                  team: null,
                  message: "The JPD is missing signatures.",
                  overridable: false,
                },
                ...result.issues,
              ],
            };
      }
      case "POST /admin/trades/approve": {
        if (rejectApproval)
          throw new ApiError(
            "The trade exceeded the available salary cap.",
            409,
            "TRADE_INVALID",
          );
        const body = options?.body as TradeRequest;
        const moved = body.assets.map((asset) => {
          const playerName = assets.find(
            ({ playerSlug }) => playerSlug === asset.playerSlug,
          )?.playerName;
          return asset.playerSlug && playerName !== undefined
            ? { ...asset, playerName }
            : asset;
        });
        saved = {
          ...base,
          ...body,
          assets: moved,
          status: "APPROVED",
          decidedAt: "2026-12-11T01:00:00Z",
        };
        return {
          data: { ...saved, checklist: moved },
          auditId: 11,
          undoable: true,
        };
      }
      case "POST /admin/trades/42/approve":
        saved = {
          ...base,
          participants: signed,
          status: "APPROVED",
          decidedAt: "2026-12-11T01:00:00Z",
        };
        return {
          data: { ...saved, checklist: assets },
          auditId: 11,
          undoable: true,
        };
      case "POST /admin/audit/11/undo":
        saved = pending ? base : undefined;
        return { data: status, auditId: 12, undoable: true };
      default:
        return unexpected(path, options);
    }
  });
}

async function signTrade(
  user: ReturnType<typeof userEvent.setup>,
  teams = ["BOS", "LAL"],
) {
  for (const team of teams)
    await user.click(
      screen.getByRole("checkbox", {
        name: `JPD signature recorded for ${team}`,
      }),
    );
}

async function enterTrade(
  user: ReturnType<typeof userEvent.setup>,
  third = false,
  oneWay = false,
) {
  const team1 = await screen.findByRole("combobox", { name: "Team 1" });
  await within(team1).findByRole("option", { name: /Boston Celtics/ });
  await user.selectOptions(team1, "BOS");
  await user.selectOptions(
    screen.getByRole("combobox", { name: "Team 2" }),
    "LAL",
  );
  if (third)
    await user.selectOptions(
      screen.getByRole("combobox", { name: "Team 3" }),
      "TOR",
    );
  await user.click(
    await screen.findByRole("checkbox", { name: "Jayson Tatum 4 cost" }),
  );
  if (!oneWay)
    await user.click(
      await screen.findByRole("checkbox", { name: /Luka Dončić/ }),
    );
  if (third) {
    await user.selectOptions(
      screen.getByRole("combobox", { name: "Send Jayson Tatum to" }),
      "TOR",
    );
    const boston = panel("BOS");
    await user.click(boston.getByText(/^Draft picks ·/));
    await user.click(
      boston.getByRole("checkbox", { name: /2027 · Round 1 via BOS/ }),
    );
    await user.selectOptions(
      boston.getByRole("combobox", { name: /Send 2027 · Round 1 via BOS to/ }),
      "LAL",
    );
  }
  await signTrade(user, third ? ["BOS", "LAL", "TOR"] : undefined);
}

describe("Trade recovery", () => {
  it("limits the builder to three teams, approves the signed assets, then removes the undone trade and its editor", async () => {
    setupTrade();
    const user = open("/office/trades");
    await user.click(
      await screen.findByRole("button", { name: "Add third team" }),
    );
    expect(
      await screen.findByRole("combobox", { name: "Team 3" }),
    ).toBeTruthy();
    expect(screen.queryByRole("button", { name: "Add third team" })).toBeNull();
    await user.click(get("Remove Team 3 and its transfers"));
    await user.click(get("Add third team"));
    await enterTrade(user, true);
    await screen.findByText("✓ League checks passed");
    const expected = [
      { fromTeam: "LAL", toTeam: "BOS", playerSlug: "luka-doncic" },
      { fromTeam: "BOS", toTeam: "TOR", playerSlug: "jayson-tatum" },
      { fromTeam: "BOS", toTeam: "LAL", pickId: 27 },
    ];
    function checkTrade(body: unknown) {
      const request: unknown = JSON.parse(JSON.stringify(body));
      assert(
        isRecord(request) && Array.isArray(request.assets),
        "Expected a trade request with assets",
      );
      const expectedAssets: unknown = expect.arrayContaining(expected);
      expect(request).toEqual({
        participants: [...signed, { team: "TOR", signed: true }],
        assets: expectedAssets,
      });
      expect(request.assets).toHaveLength(expected.length);
    }
    checkTrade(calls("/admin/trades/validate", "POST").at(-1)?.body);
    await user.click(get("Approve trade"));
    const confirm = await dialog("Approve this trade?");
    expect(document.activeElement).toBe(
      within(confirm).getByRole("button", { name: "Cancel" }),
    );
    expect(confirm.getAttribute("aria-describedby")).toBe("confirm-detail");
    await user.click(
      within(confirm).getByRole("button", { name: "Approve trade" }),
    );
    await screen.findByRole("heading", { name: "Cards to swap" });
    expect(
      panel("Cards to swap")
        .getAllByRole("listitem")
        .map((item) => item.textContent)
        .sort(),
    ).toEqual([
      "2027 · Round 1 via BOS · BOS → LAL",
      "Jayson Tatum · BOS → TOR",
      "Luka Dončić · LAL → BOS",
    ]);
    expect(calls("/admin/trades", "POST")).toHaveLength(0);
    expect(calls("/admin/trades/approve", "POST")).toHaveLength(1);
    checkTrade(calls("/admin/trades/approve", "POST")[0]?.body);
    await user.click(
      await screen.findByRole("button", { name: /#42 .*Approved/ }),
    );
    const outgoing = screen.getByRole("list", { name: "LAL outgoing assets" });
    expect(within(outgoing).getByText("Luka Dončić")).toBeTruthy();
    expect(within(outgoing).getByText("BOS")).toBeTruthy();
    await user.click(get("Undo"));
    await screen.findByText("Change undone.");
    expect(screen.queryByRole("button", { name: "Undo" })).toBeNull();
    await screen.findByRole("heading", { name: "Trade builder" });
    expect(screen.queryByRole("button", { name: /#42/ })).toBeNull();
    expect(screen.queryByRole("button", { name: "Revert trade" })).toBeNull();
    expect(screen.queryByRole("heading", { name: "Cards to swap" })).toBeNull();
  });

  it("shows the rejected write reason and preserves the selected assets and signatures", async () => {
    setupTrade({ rejectApproval: true });
    const user = open("/office/trades");
    await enterTrade(user);
    await screen.findByText("✓ League checks passed");
    await user.click(get("Approve trade"));
    await confirm(user, "Approve this trade?", "Approve trade");
    await screen.findByText("The trade exceeded the available salary cap.");
    expect(
      screen.getByRole("checkbox", { name: /Jayson Tatum/, checked: true }),
    ).toBeTruthy();
    expect(
      screen.getByRole("checkbox", { name: /Luka Dončić/, checked: true }),
    ).toBeTruthy();
    expect(
      screen.getAllByRole("checkbox", {
        name: /JPD signature recorded/,
        checked: true,
      }),
    ).toHaveLength(2);
  });

  it("requires an explanation when staff override a roster limit", async () => {
    setupTrade({ override: true });
    const user = open("/office/trades");
    await enterTrade(user, false, true);
    await screen.findByText("Roster 15 → 16 · Outside limits");
    const issue = "LAL would have 16 players, outside the 12–15 range.";
    expect(screen.getByText(issue)).toBeTruthy();
    expect(
      screen.getByText(`Trade issues · LAL · ${issue}`).getAttribute("role"),
    ).toBe("status");
    await waitFor(() => {
      expect(disabled(get("Override with reason"))).toBe(false);
    });
    await user.click(get("Override with reason"));
    const confirm = await dialog("Approve with an override?");
    const apply = within(confirm).getByRole("button", {
      name: "Approve with override",
    });
    expect(disabled(apply)).toBe(true);
    await user.type(
      within(confirm).getByRole("textbox", { name: "Public override reason" }),
      "Temporary roster exception.",
    );
    await user.click(apply);
    await screen.findByText("Trade approved.");
    expect(calls("/admin/trades/approve", "POST")[0]?.body).toEqual(
      expect.objectContaining({
        overrideReason: "Temporary roster exception.",
      }),
    );
  });

  it("restores the authoritative pending trade and signatures after Undo", async () => {
    setupTrade({ pending: true });
    const user = open("/office/trades");
    await user.click(
      await screen.findByRole("button", { name: /#42 .*Pending/ }),
    );
    await screen.findByRole("heading", { name: /Trade #42 · Pending/ });
    await signTrade(user, ["LAL"]);
    await screen.findByText("✓ League checks passed");
    await user.click(get("Approve trade"));
    await confirm(user, "Approve this trade?", "Approve trade");
    await screen.findByRole("heading", { name: "Cards to swap" });
    expect(calls("/admin/trades/42/approve", "POST")[0]?.body).toEqual({
      signatures: ["BOS", "LAL"],
      overrideReason: undefined,
    });
    await user.click(get("Undo"));
    await screen.findByRole("heading", { name: /Trade #42 · Pending/ });
    expect(screen.queryByRole("heading", { name: "Cards to swap" })).toBeNull();
    await screen.findByText("The JPD is missing signatures.");
    expect(
      screen
        .getAllByRole("checkbox", { name: /JPD signature recorded/ })
        .map((node) => (node as HTMLInputElement).checked),
    ).toEqual([true, false]);
    expect(disabled(get("Approve trade"))).toBe(true);
  });
});

const running = {
  mode: "TO_END_OF_SEASON",
  fromDay: 8,
  toDay: 10,
  gameCount: 3,
  upperBound: false,
  id: 4,
  status: "RUNNING",
  completedGames: 0,
  completedBatches: 0,
  gameIds: [],
  auditId: null,
  error: null,
  stage: null,
  injuries: null,
  completion: null,
} satisfies SimulationJob;

describe("Simulation recovery", () => {
  it.each(["COMPLETED", "CANCELLED"] as const)(
    "requires the finish phrase and links the %s run's committed games",
    async (terminal) => {
      const cancelled = terminal === "CANCELLED";
      let finish!: (job: SimulationJob) => void;
      const completion = new Promise<SimulationJob>((resolve) => {
        finish = resolve;
      });
      const committed: SimulationJob = {
        ...running,
        status: terminal,
        completedGames: cancelled ? 2 : 3,
        completedBatches: cancelled ? 2 : 3,
        stage: "REGULAR_SEASON",
        injuries: 0,
        toDay: cancelled ? 9 : 10,
        gameIds: cancelled ? [2629, 2630] : [2629, 2630, 2631],
        auditId: 50,
      };
      let polls = 0;
      admin.mockImplementation((path, options) => {
        switch (`${options?.method ?? "GET"} ${path}`) {
          case "GET /admin/overview":
            return overview;
          case "POST /admin/simulate/preview":
            return (options?.body as { mode: string }).mode === "DAY"
              ? {
                  mode: "DAY",
                  planVersion: "day",
                  fromDay: 8,
                  toDay: 8,
                  gameCount: 0,
                  upperBound: false,
                }
              : {
                  mode: "TO_END_OF_SEASON",
                  planVersion: "a".repeat(64),
                  fromDay: 8,
                  toDay: 10,
                  gameCount: 3,
                  upperBound: false,
                };
          case "POST /admin/simulate":
            return running;
          case "POST /admin/simulate/4/cancel":
            finish(committed);
            return running;
          case "GET /admin/simulate/4":
            return polls++ ? completion : { ...running, completedBatches: 1 };
          default:
            return unexpected(path, options);
        }
      });
      const user = open("/office/simulate");
      await screen.findByText(
        "Advances the calendar through day 8. No games are scheduled in this span.",
      );
      expect(disabled(get("Start simulation"))).toBe(false);
      await user.click(get("To end of season"));
      await screen.findByText("Simulates 3 games, days 8–10.");
      await user.click(get("Start simulation"));
      let confirm = await dialog("Start simulation?");
      expect(document.activeElement).toBe(
        within(confirm).getByRole("button", { name: "Cancel" }),
      );
      await user.click(within(confirm).getByRole("button", { name: "Cancel" }));
      expect(calls("/admin/simulate", "POST")).toHaveLength(0);
      await user.click(get("Start simulation"));
      confirm = await dialog("Start simulation?");
      const submit = within(confirm).getByRole("button", { name: "Simulate" });
      expect(disabled(submit)).toBe(true);
      const phrase = within(confirm).getByRole("textbox", {
        name: /Type FINISH/,
      });
      await user.type(phrase, "finish{Enter}");
      expect(disabled(submit)).toBe(true);
      expect(calls("/admin/simulate", "POST")).toHaveLength(0);
      await user.clear(phrase);
      await user.type(phrase, "FINISH");
      await user.click(submit);
      await screen.findByText("Running · 1 batch processed");
      expect(screen.getByRole("progressbar").getAttribute("value")).toBe("1");
      expect(sessionStorage.getItem("league-office-simulation-job")).toBe("4");
      if (cancelled) await user.click(get("Cancel after this batch"));
      else {
        user.unmount();
        open("/office/simulate");
        await screen.findByRole("heading", { name: "Resuming simulation" });
        finish(committed);
      }
      await screen.findByText(
        cancelled
          ? "Cancelled · 2 games committed"
          : "Completed · 3 games committed",
        {},
        { timeout: 4000 },
      );
      expect(polls).toBeGreaterThanOrEqual(2);
      expect(calls("/admin/simulate", "POST")).toHaveLength(1);
      expect(sessionStorage.getItem("league-office-simulation-job")).toBeNull();
      expect(screen.queryByRole("progressbar")).toBeNull();
      await user.click(
        screen.getByText(
          `Committed box scores · ${String(committed.gameIds.length)}`,
        ),
      );
      const links = panel("Simulation result").getAllByRole("link");
      expect(links.map((link) => link.getAttribute("href"))).toEqual(
        committed.gameIds.map((id) => `/games/${String(id)}`),
      );
      expect(calls("/admin/simulate/4/cancel", "POST")).toHaveLength(
        cancelled ? 1 : 0,
      );
      expect(calls("/admin/simulate", "POST")[0]?.body).toEqual(
        expect.objectContaining({
          mode: "TO_END_OF_SEASON",
          confirmation: "FINISH",
          planVersion: "a".repeat(64),
        }),
      );
    },
  );

  it("retains the receipt on transient failure and clears it for a rolled-back run", async () => {
    sessionStorage.setItem("league-office-simulation-job", "4");
    let polls = 0;
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (path === "/admin/simulate/preview" && options?.method === "POST")
        return { ...running, planVersion: "day" };
      if (!options?.method && path === "/admin/simulate/4") {
        if (!polls++) throw new Error("Connection lost.");
        return {
          ...running,
          status: "FAILED",
          error: {
            code: "SIMULATION_ROLLED_BACK",
            message: "Run rolled back.",
            details: null,
          },
        };
      }
      return unexpected(path, options);
    });
    const user = open("/office/simulate");
    await screen.findByText("Connection lost.");
    expect(sessionStorage.getItem("league-office-simulation-job")).toBe("4");
    expect(disabled(get("Start simulation"))).toBe(true);
    await user.click(get("Retry"));
    await screen.findByText("Run rolled back.");
    expect(sessionStorage.getItem("league-office-simulation-job")).toBeNull();
    expect(screen.queryByRole("button", { name: "Undo" })).toBeNull();
    expect(panel("Simulation result").queryByRole("link")).toBeNull();
    await waitFor(() => {
      expect(disabled(get("Start simulation"))).toBe(false);
    });
  });

  it("requires a new preview and confirmation after the selected week changes", async () => {
    let stale = false;
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (path === "/admin/simulate/preview" && options?.method === "POST") {
        return {
          ...running,
          mode: (options.body as { mode: string }).mode,
          planVersion: stale ? "new" : "old",
          gameCount: stale ? 5 : 3,
        };
      }
      if (path === "/admin/simulate" && options?.method === "POST") {
        stale = true;
        throw new ApiError("Recheck the plan.", 409, "SIMULATION_PLAN_STALE");
      }
      return unexpected(path, options);
    });
    const user = open("/office/simulate");
    await user.click(await screen.findByRole("button", { name: "Week" }));
    await waitFor(() => {
      expect(disabled(get("Start simulation"))).toBe(false);
    });
    await user.click(get("Start simulation"));
    await confirm(user, "Start simulation?", "Simulate");
    await screen.findByText("Simulates 5 games, days 8–10.");
    expect(calls("/admin/simulate", "POST").map((call) => call?.body)).toEqual([
      { mode: "WEEK", confirmed: true, planVersion: "old" },
    ]);
    await user.click(get("Start simulation"));
    expect((await dialog("Start simulation?")).textContent).toContain(
      "5 games",
    );
    expect(calls("/admin/simulate", "POST")).toHaveLength(1);
  });

  it("clears a missing job receipt, links to the audit log, and allows another run", async () => {
    sessionStorage.setItem("league-office-simulation-job", "77");
    let reject: (error: Error) => void = () => {
      throw new Error("The test promise is not initialized.");
    };
    const response = new Promise((_resolve, fail) => {
      reject = fail;
    });
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (path === "/admin/simulate/preview" && options?.method === "POST")
        return {
          mode: "DAY",
          planVersion: "day",
          fromDay: 8,
          toDay: 8,
          gameCount: 12,
          upperBound: false,
        };
      if (!options?.method && path === "/admin/simulate/77") return response;
      return unexpected(path, options);
    });
    open("/office/simulate");
    await screen.findByRole("heading", { name: "Resuming simulation" });
    expect(screen.queryByRole("button", { name: "Dismiss run" })).toBeNull();
    await screen.findByText("Simulates 12 games, days 8–8.");
    expect(disabled(get("Start simulation"))).toBe(true);
    await waitFor(() => {
      expect(calls("/admin/simulate/77")).toHaveLength(1);
    });
    reject(missing());
    expect(
      (
        await screen.findByRole("link", { name: "View audit log" })
      ).getAttribute("href"),
    ).toBe("/office/audit");
    expect(sessionStorage.getItem("league-office-simulation-job")).toBeNull();
    await waitFor(() => {
      expect(disabled(get("Start simulation"))).toBe(false);
    });
  });
});

describe("Office sessions", () => {
  it("keeps the Office locked after a bad token and unlocks with a valid token", async () => {
    sessionStorage.removeItem("league-office-access");
    admin.mockImplementation((path, options) => {
      if (options?.method || path !== "/admin/overview")
        return unexpected(path, options);
      if (options?.token !== "rehearsal") throw rejected();
      return overview;
    });
    const user = open("/office");
    const login = await screen.findByLabelText("Access token");
    await user.type(login, "incorrect");
    await user.click(get("Unlock League Office"));
    await screen.findByText("A valid League Office token is required.");
    expect(sessionStorage.getItem("league-office-access")).toBeNull();
    expect(screen.queryByRole("button", { name: "Advance phase" })).toBeNull();
    await user.clear(login);
    await user.type(login, "rehearsal");
    await user.click(get("Unlock League Office"));
    await screen.findByRole("button", { name: "Advance phase" });
    expect(sessionStorage.getItem("league-office-access")).toBe("rehearsal");
  });

  it("checks a restored token, unlocks with a valid token, relocks, and removes private data after a 401", async () => {
    sessionStorage.setItem("league-office-access", "expired");
    let authorized = true;
    let privateCap = 731;
    admin.mockImplementation((path, options) => {
      if (options?.token !== "rehearsal" || !authorized) throw rejected();
      if (!options.method && path === "/admin/overview") return overview;
      if (!options.method && path === "/admin/settings")
        return { ...settings, salaryCap: privateCap };
      return unexpected(path, options);
    });
    const user = open("/office/settings");
    await screen.findByRole("alert");
    expect(
      screen.queryByRole("heading", { name: "League settings" }),
    ).toBeNull();
    expect(sessionStorage.getItem("league-office-access")).toBeNull();
    const unlock = async () => {
      await user.type(screen.getByLabelText("Access token"), "rehearsal");
      await user.click(get("Unlock League Office"));
      await screen.findByRole("heading", { name: "2026–27 season limits" });
    };
    await unlock();
    await user.click(get("Lock"));
    expect(
      screen.queryByRole("heading", { name: "League settings" }),
    ).toBeNull();
    expect(sessionStorage.getItem("league-office-access")).toBeNull();
    user.unmount();
    const count = calls("/admin/overview").length;
    open("/office/settings");
    await screen.findByRole("heading", { name: "Staff access" });
    expect(calls("/admin/overview")).toHaveLength(count);
    await unlock();
    expect(screen.getByDisplayValue("731")).toBeTruthy();
    authorized = false;
    fireEvent(document, new Event("visibilitychange"));
    await screen.findByRole("heading", { name: "Staff access" });
    expect(screen.queryByRole("heading", { name: "Audit log" })).toBeNull();
    expect(screen.queryByRole("button", { name: "Lock" })).toBeNull();
    expect(sessionStorage.getItem("league-office-access")).toBeNull();
    expect(screen.queryByDisplayValue("731")).toBeNull();
    authorized = true;
    privateCap = 746;
    await unlock();
    expect(screen.getByDisplayValue("746")).toBeTruthy();
    expect(screen.queryByDisplayValue("731")).toBeNull();
  });

  it("keeps a sign-in usable when the browser blocks session storage", async () => {
    const fail = () => {
      throw new DOMException("Storage disabled", "SecurityError");
    };
    vi.spyOn(window, "sessionStorage", "get").mockImplementation(fail);
    const user = open("/office");
    await user.type(await screen.findByLabelText("Access token"), "rehearsal");
    await user.click(get("Unlock League Office"));
    await screen.findByRole("heading", { name: "Dashboard" });
    await user.click(get("Lock"));
    await screen.findByRole("heading", { name: "Staff access" });
  });
});

function pick(status: Pick["status"]): Pick {
  return {
    id: 88,
    year: 2026,
    round: 1,
    originalTeam: "BOS",
    ownerTeam: status === "UNRESOLVED" ? null : "BOS",
    originalPickNumber: 1,
    pickNumber: 1,
    status,
    protectionNotes: null,
    resolutionNotes: null,
    moraleBoost: false,
    playerSlug: null,
    playerName: null,
  };
}

describe("Draft rulings", () => {
  it.each(["AVAILABLE", "UNRESOLVED"] as const)(
    "sends a forfeit without an owner for a %s pick",
    async (initial) => {
      let board: OfficeDraft = {
        actions: [],
        caps: { BOS: recording.teamProfiles.BOS.cap },
        year: 2026,
        lottery: {
          ran: false,
          revealedCount: 0,
          total: 0,
          teams: [],
          slots: [],
        },
        picks: [pick(initial)],
        onTheClock: 88,
        prospects: [],
      };
      admin.mockImplementation((path, options) => {
        if (!options?.method && path === "/admin/overview")
          return { ...overview, status: { ...status, phase: "DRAFT" } };
        if (!options?.method && path === "/admin/draft") return board;
        if (path === "/admin/draft/picks/88" && options?.method === "PATCH") {
          const result: Pick = {
            ...pick(initial),
            status: "FORFEITED",
            resolutionNotes: "No valid selection.",
          };
          board = {
            ...board,
            onTheClock: null,
            picks: [result],
            actions: [
              {
                auditId: 22,
                id: 88,
                kind:
                  initial === "AVAILABLE"
                    ? "DRAFT_PICK_PASSED"
                    : "DRAFT_PICK_RESOLVED",
              },
            ],
          };
          return { data: result, auditId: 22, undoable: true };
        }
        return unexpected(path, options);
      });
      const user = open("/office/draft");
      if (initial === "UNRESOLVED") {
        await screen.findByText(
          "Resolve the on-the-clock pick to continue the draft.",
        );
        expect(
          screen.queryByRole("button", { name: "Select prospect" }),
        ).toBeNull();
        await user.click(get(/Edit pick 1,/));
        await user.selectOptions(
          screen.getByRole("combobox", { name: "Status" }),
          "FORFEITED",
        );
      } else
        await user.click(
          await screen.findByRole("button", { name: "Pass pick" }),
        );
      const label = initial === "AVAILABLE" ? "Pass pick" : "Resolve pick";
      await user.type(
        panel(`${label} 1`).getByRole("textbox", { name: "Reason" }),
        "No valid selection.",
      );
      await user.click(
        panel(`${label} 1`).getByRole("button", { name: label }),
      );
      await confirm(
        user,
        initial === "AVAILABLE"
          ? "Pass the on-the-clock pick?"
          : "Apply this pick ruling?",
        label,
      );
      await screen.findByText(
        initial === "AVAILABLE" ? "Draft pick passed." : "Draft pick resolved.",
      );
      expect(calls("/admin/draft/picks/88", "PATCH")[0]?.body).toEqual({
        status: "FORFEITED",
        reason: "No valid selection.",
        expectedStatus: initial,
        expectedOwnerTeam: pick(initial).ownerTeam,
        expectedPickNumber: 1,
      });
      await waitFor(() => {
        expect(disabled(get("Undo last pick"))).toBe(false);
      });
      expect(
        Boolean(screen.queryByRole("button", { name: "Save pick order" })),
      ).toBe(initial === "UNRESOLVED");
      expect(document.activeElement).toBe(
        screen.getByRole("heading", { name: "Draft board" }),
      );
      expect(
        screen.queryByRole("heading", { name: "Draft lottery" }),
      ).toBeNull();
    },
  );
});

function auditEntry(): Audit {
  return {
    id: 52,
    kind: "SNAPSHOT_CREATED",
    seasonYear: 2026,
    simDay: 7,
    summary: "Pre-game checkpoint",
    teams: [],
    playerSlug: null,
    createdAt: "2026-12-11T00:00:00Z",
    actorNote: null,
    before: null,
    after: null,
    hasSnapshot: true,
    revertsId: null,
    rolledBackById: null,
  };
}

describe("Rollback previews", () => {
  const changes = Array.from({ length: 100 }, (_, index) => ({
    ...auditEntry(),
    id: 153 - index,
    summary:
      index === 0 ? "Later setting discarded" : "Change " + String(index),
  }));
  it.each([
    {
      recoverable: false,
      nextOffset: null,
      message: "This checkpoint is unavailable.",
    },
    {
      recoverable: true,
      nextOffset: 100,
      message:
        "The rollback impact changed. Open the preview again to review the changes.",
    },
  ])(
    "refuses an unsafe rollback preview ($message)",
    async ({ recoverable, nextOffset, message }) => {
      const entry = auditEntry();
      admin.mockImplementation((path, options) => {
        if (!options?.method && path === "/admin/overview") return overview;
        if (!options?.method && path === "/admin/audit")
          return {
            entries: [{ ...entry, recoverable: true }],
            latestId: 0,
            nextOffset: null,
          };
        if (!options?.method && path === "/admin/snapshots/52")
          return {
            revision: options?.query?.offset === undefined ? 153 : 154,
            snapshot: { ...entry, recoverable },
            affectedEntries:
              nextOffset && options?.query?.offset === undefined ? changes : [],
            reactivatedEntries: [],
            nextOffset:
              options?.query?.offset !== undefined ? null : nextOffset,
          };
        return unexpected(path, options);
      });
      const user = open("/office/audit?offset=3.5&kind=legacy");
      await user.click(
        await screen.findByRole("button", { name: "Roll back to here · #52" }),
      );
      expect((await screen.findByRole("alert")).textContent).toContain(message);
      expect(screen.queryByRole("dialog")).toBeNull();
      expect(calls("/admin/snapshots/52/rollback", "POST")).toHaveLength(0);
      expect(
        calls("/admin/audit").find((call) => call?.query?.limit === 30)?.query,
      ).toEqual({ team: "", kind: "", offset: 0, limit: 30 });
    },
  );

  it("shows changes from later pages before allowing rollback confirmation", async () => {
    let restored = 51;
    const entry = auditEntry();
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (!options?.method && path === "/admin/audit")
        return {
          entries: [{ ...entry, recoverable: true }],
          latestId: 0,
          nextOffset: null,
        };
      if (options?.method || path !== "/admin/snapshots/52")
        return unexpected(path, options);
      const snapshot = { ...entry, recoverable: true };
      if (options?.query?.offset === 100)
        return {
          revision: 153,
          snapshot,
          affectedEntries: [],
          reactivatedEntries: [
            {
              ...entry,
              id: restored,
              rolledBackById: 53,
              summary: "Previous setting restored",
            },
          ],
          nextOffset: null,
        };
      return {
        revision: 153,
        snapshot,
        affectedEntries: changes,
        reactivatedEntries: [],
        nextOffset: 100,
      };
    });
    const user = open("/office/audit");
    await user.click(
      await screen.findByRole("button", { name: "Roll back to here · #52" }),
    );
    const preview = within(await dialog("Roll back to this snapshot?"));
    expect(
      within(
        preview.getByRole("list", { name: "Changes to discard" }),
      ).getByText("Later setting discarded"),
    ).toBeTruthy();
    expect(
      within(
        preview.getByRole("list", { name: "Changes to reactivate" }),
      ).getByText("Previous setting restored"),
    ).toBeTruthy();
    expect(disabled(preview.getByRole("button", { name: "Roll back" }))).toBe(
      true,
    );
    expect(
      preview.getByRole("region", { name: "Rollback impact" }).tabIndex,
    ).toBe(0);
    restored = 50;
    await user.type(preview.getByLabelText(/Type ROLLBACK/), "ROLLBACK");
    await user.type(
      preview.getByLabelText("Rollback reason"),
      "Restore settings",
    );
    await user.click(preview.getByRole("button", { name: "Roll back" }));
    expect((await screen.findByRole("alert")).textContent).toContain(
      "impact changed",
    );
    expect(calls("/admin/snapshots/52/rollback", "POST")).toHaveLength(0);
    const trigger = get("Roll back to here · #52");
    await user.click(trigger);
    const retry = within(await dialog("Roll back to this snapshot?"));
    expect(retry.getByLabelText("Rollback reason")).toHaveProperty(
      "value",
      "Restore settings",
    );
    expect(retry.getByLabelText(/Type ROLLBACK/)).toHaveProperty("value", "");
    await user.click(retry.getByRole("button", { name: "Cancel" }));
    expect(document.activeElement).toBe(trigger);
  });

  it("cancels a preview on navigation and reports a failed write on the destination page", async () => {
    const entry = { ...auditEntry(), recoverable: true, rolledBackById: 55 };
    let resolve!: (value: unknown) => void;
    let reject!: (error: Error) => void;
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (!options?.method && path === "/admin/audit")
        return { entries: [entry], latestId: 55, nextOffset: null };
      if (!options?.method && path === "/admin/snapshots/52")
        return new Promise((done) => {
          resolve = done;
        });
      if (path === "/admin/snapshots" && options?.method === "POST")
        return new Promise((_, fail) => {
          reject = fail;
        });
      return unexpected(path, options);
    });
    const user = open("/office/audit");
    await user.click(
      await screen.findByRole("button", { name: "Roll back to here · #52" }),
    );
    await user.click(screen.getByRole("link", { name: "Dashboard" }));
    expect(calls("/admin/snapshots/52")[0]?.signal?.aborted).toBe(true);
    resolve({
      snapshot: entry,
      revision: 55,
      affectedEntries: [],
      reactivatedEntries: [],
      nextOffset: null,
    });
    await screen.findByRole("button", { name: "Advance phase" });
    expect(screen.queryByRole("dialog")).toBeNull();
    await user.click(screen.getByRole("link", { name: "Audit Log" }));
    await user.type(await screen.findByLabelText("Reason"), "Checkpoint");
    const note = screen.getByLabelText(/Private actor note/);
    fireEvent.change(note, { target: { value: "é".repeat(151) } });
    expect(disabled(get("Save snapshot"))).toBe(true);
    fireEvent.change(note, { target: { value: "Office only" } });
    await user.click(get("Save snapshot"));
    expect(calls("/admin/snapshots", "POST")[0]?.body).toEqual({
      reason: "Checkpoint",
      actorNote: "Office only",
    });
    await user.click(screen.getByRole("link", { name: "Dashboard" }));
    reject(new Error("Disk unavailable"));
    expect((await screen.findByRole("alert")).textContent).toContain(
      "Save snapshot failed. Disk unavailable",
    );
  });

  it("shows only recoverable actions and matches nested rows by player", async () => {
    const entry = {
      ...auditEntry(),
      kind: "CONTRACT_EDIT",
      teams: ["BOS"],
      playerSlug: "jayson-tatum",
      recoverable: true,
      before: [
        { slug: "first", cost: 1 },
        { slug: "second", cost: 2 },
      ],
      after: [
        { slug: "second", cost: 3 },
        { slug: "first", cost: 1 },
      ],
    };
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (!options?.method && path === "/admin/audit")
        return {
          entries: [entry, { ...entry, id: 49, recoverable: false }],
          latestId: 52,
          nextOffset: null,
        };
      if (path === "/admin/audit/52/undo" && options?.method === "POST")
        return { data: status, auditId: 53, undoable: true };
      return unexpected(path, options);
    });
    const user = open("/office/audit");
    const subject = await screen.findByText("#52 · BOS · jayson-tatum");
    expect(screen.getByText("Unavailable")).toBeTruthy();
    expect(screen.queryByRole("button", { name: /Roll back/ })).toBeNull();
    expect(document.querySelector(".audit-diff")).toBeNull();
    await user.click(subject);
    const changes = within(
      await screen.findByRole("table", { name: "Audit field changes" }),
    );
    expect(
      changes.getAllByRole("rowheader").map((cell) => cell.textContent),
    ).toEqual(["Second · cost"]);
    expect(
      changes.getAllByRole("cell").map((cell) => cell.textContent),
    ).toEqual(["2", "3"]);
    await user.click(get("Undo change #52"));
    expect((await dialog("Undo the latest change?")).textContent).toContain(
      "#52 · BOS · jayson-tatum",
    );
    await confirm(user, "Undo the latest change?", "Undo");
    await screen.findByText("Change undone.");
    expect(screen.queryByRole("button", { name: "Undo" })).toBeNull();
  });

  it("keeps keyboard position and stops before the pagination limit", async () => {
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (!options?.method && path === "/admin/audit") {
        const last = options?.query?.offset === 99990;
        return {
          entries: last ? [] : [auditEntry()],
          nextOffset: last ? 100020 : 99990,
          latestId: 0,
        };
      }
      return unexpected(path, options);
    });
    const user = open("/office/audit?offset=99960");
    await user.click(
      await screen.findByRole("button", { name: "Next entries" }),
    );
    await screen.findByText("There are no entries on this page.");
    expect(document.activeElement).toBe(
      screen.getByRole("region", { name: /Audit results/ }),
    );
    expect(disabled(get("Next entries"))).toBe(true);
  });
});

describe("Roster corrections", () => {
  it("uses the league limits at the individual and total rotation boundaries", async () => {
    const team = recording.teamProfiles.BOS;
    const fallback = publicRead.getMockImplementation();
    assert(fallback, "Expected the public API fixture.");
    publicRead.mockImplementation((path, options) =>
      path === "/teams/BOS"
        ? {
            ...team,
            cap: { ...team.cap, maxStarters: 5, regulationMinutes: 48 },
            roster: team.roster.map((p, i) => ({
              ...p,
              targetMinutes: i < 5 ? 48 : null,
            })),
          }
        : fallback(path, options),
    );
    admin.mockImplementation((path, options) =>
      path === "/admin/overview" ? overview : unexpected(path, options),
    );
    const user = open("/office/rosters");
    await user.selectOptions(
      await screen.findByRole("combobox", { name: "Team" }),
      "BOS",
    );
    const minutes = await screen.findAllByRole("spinbutton", {
      name: /target minutes/,
    });
    const starter = minutes[0];
    const firstReserve = minutes[5];
    const secondReserve = minutes[6];
    if (
      !(starter instanceof HTMLInputElement) ||
      !firstReserve ||
      !secondReserve
    ) {
      throw new Error(
        "Expected minute controls for a starter and two reserves.",
      );
    }
    expect(starter.checkValidity()).toBe(true);
    await user.clear(starter);
    await user.type(starter, "49");
    expect(starter.checkValidity()).toBe(false);
    expect(disabled(get("Save rotation"))).toBe(true);
    await user.clear(starter);
    await user.type(starter, "47");
    await user.type(firstReserve, "1");
    expect(disabled(get("Save rotation"))).toBe(false);
    await user.type(secondReserve, "1");
    expect(disabled(get("Save rotation"))).toBe(true);
  });

  it("sends only the changed contract term and keeps the form on rejection", async () => {
    const team = recording.teamProfiles.BOS;
    const tatum = recording.playerProfiles["jayson-tatum"];
    let contract = {
      status: "ACTIVE",
      salaryCost: 4,
      startSeasonYear: 2026,
      endSeasonYear: 2028,
    };
    let accepted = false;
    let moved = false;
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (!options?.method && path === "/admin/settings") return settings;
      if (
        path === "/admin/players/jayson-tatum/contract" &&
        options?.method === "PATCH"
      ) {
        if (!accepted)
          throw new ApiError("The active roster changed.", 409, "CONFLICT");
        contract = { ...contract, endSeasonYear: 2027 };
        return { data: contract, auditId: 13, undoable: true };
      }
      return unexpected(path, options);
    });
    const fallback = publicRead.getMockImplementation();
    assert(fallback, "Expected the public API fixture.");
    publicRead.mockImplementation((path, options) => {
      if (path === "/players/jayson-tatum")
        return {
          ...tatum,
          player: { ...tatum.player, team: moved ? "LAL" : "BOS" },
          contract,
        };
      if (path === "/teams/BOS") return team;
      return fallback(path, options);
    });
    const user = open("/office/rosters");
    await user.selectOptions(
      await screen.findByRole("combobox", { name: "Team" }),
      "BOS",
    );
    await user.selectOptions(
      await screen.findByRole("combobox", { name: "Player" }),
      "jayson-tatum",
    );
    const edit = await screen.findByRole<HTMLInputElement>("spinbutton", {
      name: "Final season",
    });
    await user.clear(edit);
    await user.type(edit, "2027");
    await user.type(
      screen.getByLabelText("Private reason"),
      "Correct the paper contract.",
    );
    await user.click(get("Amend contract"));
    await confirm(user, "Amend Jayson Tatum’s contract?", "Amend contract");
    expect((await screen.findByRole("alert")).textContent).toContain(
      "The active roster changed.",
    );
    expect(edit.value).toBe("2027");
    expect(
      screen.getByLabelText<HTMLInputElement>("Private reason").value,
    ).toBe("Correct the paper contract.");
    moved = true;
    await user.click(get("Amend contract"));
    await confirm(user, "Amend Jayson Tatum’s contract?", "Amend contract");
    await screen.findByText(/Jayson Tatum has moved/);
    expect(calls("/admin/players/jayson-tatum/contract", "PATCH")).toHaveLength(
      1,
    );
    expect(edit.value).toBe("2027");
    moved = false;
    accepted = true;
    await user.click(get("Amend contract"));
    await confirm(user, "Amend Jayson Tatum’s contract?", "Amend contract");
    await screen.findByText("Contract amended.");
    expect(
      calls("/admin/players/jayson-tatum/contract", "PATCH").map(
        (call) => call?.body,
      ),
    ).toEqual([
      {
        fromTeam: "BOS",
        endSeasonYear: 2027,
        reason: "Correct the paper contract.",
      },
      {
        fromTeam: "BOS",
        endSeasonYear: 2027,
        reason: "Correct the paper contract.",
      },
    ]);
  });
});

describe("Office write coordination", () => {
  it("waits for a write before offering Undo and drops an action that the server marks stale", async () => {
    const entry = auditEntry();
    let complete: (value: unknown) => void = () => {
      throw new Error("The test promise is not initialized.");
    };
    const pending = new Promise((resolve) => {
      complete = resolve;
    });
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (path === "/admin/settings" && options?.method === "PATCH")
        return pending;
      if (!options?.method && path === "/admin/settings") return settings;
      if (!options?.method && path === "/admin/audit")
        return {
          entries: [{ ...entry, recoverable: true }],
          latestId: 0,
          nextOffset: null,
        };
      if (path === "/admin/snapshots" && options?.method === "POST")
        return { data: entry, auditId: 52, undoable: false };
      if (path === "/admin/audit/11/undo" && options?.method === "POST")
        throw new ApiError(
          "Only the latest change can be undone.",
          409,
          "STALE_UNDO",
        );
      return unexpected(path, options);
    });
    const user = open("/office/settings");
    const maximum = await screen.findByLabelText<HTMLInputElement>(
      "Maximum roster size",
    );
    await user.clear(maximum);
    await user.type(maximum, "16");
    await user.type(screen.getByLabelText("Reason"), "Committee vote.");
    await user.click(get("Save league limits"));
    await confirm(user, "Change league limits?", "Save limits");
    await waitFor(() => {
      expect(disabled(maximum)).toBe(true);
    });
    await user.click(screen.getByRole("link", { name: "Audit Log" }));
    const reason = await screen.findByRole("textbox", { name: "Reason" });
    expect((reason as HTMLInputElement).disabled).toBe(true);
    expect(disabled(get("Save snapshot"))).toBe(true);
    expect(screen.queryByRole("button", { name: "Undo" })).toBeNull();
    complete({
      data: { ...settings, rosterMax: 16 },
      auditId: 11,
      undoable: true,
    });
    await user.click(await screen.findByRole("button", { name: "Undo" }));
    await screen.findByText("Only the latest change can be undone.");
    expect(screen.queryByRole("button", { name: "Undo" })).toBeNull();
    expect(calls("/admin/audit/11/undo", "POST")).toHaveLength(1);
    await user.click(get("Dismiss"));
    expect(
      screen.queryByText("Only the latest change can be undone."),
    ).toBeNull();
  });

  it("excludes an unchanged cap and checks relationships before opening the limits dialog", async () => {
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (path === "/admin/settings" && options?.method === "PATCH") {
        return {
          data: { ...settings, rosterMin: 10 },
          auditId: 14,
          undoable: true,
        };
      }
      if (!options?.method && path === "/admin/settings") return settings;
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
    await screen.findByText(
      "The minimum roster size must be at most the maximum roster size.",
    );
    expect(disabled(get("Save league limits"))).toBe(true);
    expect(screen.queryByRole("dialog")).toBeNull();
    await user.clear(minimum);
    await user.type(minimum, "10");
    await user.click(get("Save league limits"));
    expect(
      within(await dialog("Change league limits?")).queryByText(/Type CAPS/),
    ).toBeNull();
    await confirm(user, "Change league limits?", "Save limits");
    await screen.findByText("League settings updated.");
    expect(calls("/admin/settings", "PATCH")[0]?.body).toEqual({
      rosterMin: 10,
      expectedSettings: { rosterMin: 12 },
      expectedSeasonYear: 2026,
      reason: "Committee vote.",
      confirmation: undefined,
    });
  });
});

describe("Office refreshes", () => {
  it("keeps a sibling tactics draft when saving a staff assignment refreshes the team", async () => {
    const baseline = recording.teamProfiles.BOS;
    const coach = {
      role: "HEAD_COACH" as const,
      name: "Rehearsal coach",
      quality: 5,
      plan: null,
    };
    const roster = baseline.roster.map((player) => ({
      ...player,
      openingSalaryCost: player.salaryCost,
      activeSalaryCost: player.salaryCost,
    }));
    let team = { ...baseline, roster, tactics: null, staff: [] } as TeamDetail;
    const fallback = publicRead.getMockImplementation();
    assert(fallback, "Expected the public API fixture.");
    publicRead.mockImplementation((path, options) =>
      path === "/teams/BOS" ? team : fallback(path, options),
    );
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (
        path === "/admin/teams/BOS/staff/HEAD_COACH" &&
        options?.method === "PUT"
      ) {
        team = { ...team, staff: [{ ...coach, name: "Confirmed coach" }] };
        return { data: coach, auditId: 15, undoable: true };
      }
      return unexpected(path, options);
    });
    const user = open("/office/tactics");
    await user.selectOptions(
      await screen.findByRole("combobox", { name: "Team" }),
      "BOS",
    );
    await user.type(
      await screen.findByLabelText("Tactics notes"),
      "Try a bigger lineup.",
    );
    const coachName =
      panel("Head coach").getByLabelText<HTMLInputElement>("Staff name");
    await user.type(coachName, coach.name);
    await user.click(
      panel("Head coach").getByRole("button", {
        name: "Save staff · BOS Head coach",
      }),
    );
    await confirm(user, "Apply BOS · Head coach assignment?", "Apply staff");
    await screen.findByText("Staff assignment saved.");
    expect(
      calls("/admin/teams/BOS/staff/HEAD_COACH", "PUT").map(
        (call) => call?.body,
      ),
    ).toEqual([{ name: coach.name, quality: 5, plan: null, expected: null }]);
    await waitFor(() => {
      expect(panel("Head coach").getByLabelText("Staff name")).toHaveProperty(
        "value",
        "Confirmed coach",
      );
    });
    expect(
      screen.getByLabelText<HTMLTextAreaElement>("Tactics notes").value,
    ).toBe("Try a bigger lineup.");
  });

  it("reconciles a simulation while staff are on a different Office page", async () => {
    let complete: (result: unknown) => void = () => {
      throw new Error("The test promise is not initialized.");
    };
    const progress = new Promise((resolve) => {
      complete = resolve;
    });
    sessionStorage.setItem("league-office-simulation-job", "4");
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview") return overview;
      if (!options?.method && path === "/admin/settings") return settings;
      if (!options?.method && path === "/admin/simulate/4") return progress;
      if (path === "/admin/simulate/preview" && options?.method === "POST")
        return { ...running, planVersion: "next" };
      if (path === "/admin/audit/50/undo" && options?.method === "POST")
        return { data: status, auditId: 51, undoable: true };
      return unexpected(path, options);
    });
    const user = open("/office/settings");
    await screen.findByRole("heading", { name: "2026–27 season limits" });
    await waitFor(() => {
      expect(calls("/admin/simulate/4")).toHaveLength(1);
    });
    complete({
      ...running,
      mode: "DAY",
      toDay: 8,
      gameCount: 1,
      stage: "REGULAR_SEASON",
      injuries: 0,
      status: "COMPLETED",
      auditId: 50,
      completedGames: 1,
      completedBatches: 1,
      gameIds: [88],
    });
    await screen.findByText("Simulation completed.");
    expect(sessionStorage.getItem("league-office-simulation-job")).toBeNull();
    await user.click(get("Undo"));
    await screen.findByText("Change undone.");
    expect(calls("/admin/audit/50/undo", "POST")).toHaveLength(1);
    expect(screen.queryByRole("button", { name: "Undo" })).toBeNull();
    await user.click(screen.getByRole("link", { name: "Simulate" }));
    await screen.findByRole("heading", { name: "Regular season controls" });
    expect(
      screen.queryByRole("heading", { name: "Simulation result" }),
    ).toBeNull();
    expect(screen.queryByText("Game #88")).toBeNull();
  });
});

it("shows the Office fallback on direct navigation to an unknown tool", async () => {
  open("/office/unknown");
  await screen.findByRole("heading", { name: "Office page unavailable" });
  expect(
    screen.getByRole("navigation", { name: "League Office" }),
  ).toBeTruthy();
});

describe("League limits", () => {
  it.each([
    ["Team salary cap", "salaryCap", 46],
    ["Individual salary maximum", "maxIndividualSalary", 4],
  ] as const)(
    "publishes only %s after exact CAPS confirmation",
    async (label, key, value) => {
      admin.mockImplementation((path, options) => {
        if (!options?.method && path === "/admin/overview") return overview;
        if (path === "/admin/settings" && options?.method === "PATCH")
          return {
            data: { ...settings, [key]: value },
            auditId: 22,
            undoable: true,
          };
        if (!options?.method && path === "/admin/settings") return settings;
        return unexpected(path, options);
      });
      const user = open("/office/settings");
      const field = await screen.findByLabelText(label);
      await user.clear(field);
      expect(screen.getByRole("alert").textContent).toContain("whole number");
      await user.type(field, String(value));
      await user.type(screen.getByLabelText("Reason"), "Public vote");
      await user.click(get("Save league limits"));
      const modal = await dialog("Change league limits?");
      expect(modal.textContent).toContain(
        `${String(settings[key])} → ${String(value)}`,
      );
      expect(modal.textContent).toContain("Public vote");
      const phrase = within(modal).getByLabelText(/Type CAPS/);
      await user.type(phrase, "caps{Enter}");
      expect(calls("/admin/settings", "PATCH")).toHaveLength(0);
      await user.clear(phrase);
      await user.type(phrase, "CAPS{Enter}");
      await screen.findByText("League settings updated.");
      expect(
        calls("/admin/settings", "PATCH").map((call) => call?.body),
      ).toEqual([
        {
          [key]: value,
          expectedSettings: { [key]: settings[key] },
          expectedSeasonYear: 2026,
          confirmation: "CAPS",
          reason: "Public vote",
        },
      ]);
    },
  );

  it.each(["season", "limit"])(
    "requires review after a concurrent %s change",
    async (changed) => {
      let current = settings;
      admin.mockImplementation((path, options) => {
        if (!options?.method && path === "/admin/overview") return overview;
        if (path === "/admin/settings" && !options?.method) return current;
        return unexpected(path, options);
      });
      const user = open("/office/settings");
      const field = await screen.findByLabelText("Maximum roster size");
      await user.clear(field);
      await user.type(field, "18");
      await user.type(screen.getByLabelText("Reason"), "Committee vote");
      await user.click(get("Save league limits"));
      current = {
        ...settings,
        ...(changed === "season" ? { seasonYear: 2027 } : { rosterMax: 17 }),
      };
      await confirm(user, "Change league limits?", "Save limits");
      if (changed === "season")
        await screen.findByRole("heading", { name: "2027–28 season limits" });
      else {
        await screen.findByText(/changed from 15 to 17/);
        expect(disabled(get("Save league limits"))).toBe(true);
        expect(field).toHaveProperty("value", "18");
        await user.click(get("Use current value"));
        expect(field).toHaveProperty("value", "17");
      }
      expect(calls("/admin/settings", "PATCH")).toHaveLength(0);
    },
  );

  it("binds phase advancement to the season and shows the teams blocking it", async () => {
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview")
        return { ...overview, status: { ...status, phase: "DRAFT" } };
      if (path === "/admin/phase/advance" && options?.method === "POST")
        throw new ApiError("Resolve rosters.", 409, "CONFLICT", {
          teams: ["BOS", "LAL"],
        });
      return unexpected(path, options);
    });
    const user = open("/office");
    await user.click(
      await screen.findByRole("button", { name: "Advance phase" }),
    );
    await user.type(
      await screen.findByLabelText(/Type ADVANCE/),
      "ADVANCE{Enter}",
    );
    expect((await screen.findByRole("alert")).textContent).toContain(
      "Review BOS, LAL",
    );
    expect(calls("/admin/phase/advance", "POST")[0]?.body).toEqual({
      confirmation: "ADVANCE",
      expectedPhase: "DRAFT",
      expectedSeasonYear: 2026,
    });
  });
});

describe("Draft safeguards", () => {
  const [recordedProspect] = recording.teamProfiles.BOS.roster;
  assert(recordedProspect, "Expected a recorded player");
  const firstPick = { ...pick("AVAILABLE"), year: 2027 };
  const board: OfficeDraft = {
    year: 2027,
    actions: [],
    caps: {
      BOS: {
        ...recording.teamProfiles.BOS.cap,
        rosterMax: 15,
        rosterCount: 15,
        used: 45,
        limit: 45,
        room: 0,
      },
    },
    lottery: { ran: true, revealedCount: 0, total: 16, teams: [], slots: [] },
    picks: [firstPick],
    onTheClock: 88,
    prospects: [
      {
        id: 4,
        scoutingRank: 1,
        scoutingNotes: null,
        player: {
          ...recordedProspect,
          name: "Alex",
          salaryCost: 1,
          openingSalaryCost: 1,
          activeSalaryCost: null,
        },
      },
    ],
  };

  it("honors disabled shortcuts and binds native reveal to the displayed slot", async () => {
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview")
        return {
          ...overview,
          status: { ...status, seasonYear: 2027, phase: "DRAFT_LOTTERY" },
        };
      if (!options?.method && path === "/admin/draft") return board;
      if (path === "/admin/lottery/reveal" && options?.method === "POST")
        return { data: board, auditId: 1, undoable: true };
      return unexpected(path, options);
    });
    const user = open("/office/draft");
    const reveal = await screen.findByRole("button", {
      name: /Reveal pick #16/,
    });
    await user.click(screen.getByLabelText("Keyboard shortcuts"));
    await user.click(document.body);
    await user.keyboard(" ");
    expect(screen.queryByText("Space")).toBeNull();
    expect(calls("/admin/lottery/reveal", "POST")).toHaveLength(0);
    reveal.focus();
    await user.keyboard(" ");
    expect(
      calls("/admin/lottery/reveal", "POST").map((call) => call?.body),
    ).toEqual([
      { count: 1, expectedRevealedCount: 0, expectedSeasonYear: 2027 },
    ]);
  });

  it("clears hidden prospects and resets the search and boost when the clock changes", async () => {
    let draft = board;
    admin.mockImplementation((path, options) => {
      if (!options?.method && path === "/admin/overview")
        return {
          ...overview,
          status: { ...status, seasonYear: 2027, phase: "DRAFT" },
        };
      if (!options?.method && path === "/admin/draft") return draft;
      if (path === "/admin/draft/picks/88" && options?.method === "PATCH") {
        const passed: Pick = { ...firstPick, status: "FORFEITED" };
        draft = {
          ...board,
          onTheClock: 89,
          picks: [passed, { ...firstPick, id: 89, pickNumber: 2 }],
        };
        return { data: passed, auditId: 8, undoable: true };
      }
      return unexpected(path, options);
    });
    const user = open("/office/draft");
    const search = await screen.findByLabelText("Find a prospect");
    await user.click(get(/#1\s*Alex/));
    await user.type(search, "unknown{Enter}");
    expect(screen.queryByRole("dialog")).toBeNull();
    expect(disabled(get("Select prospect"))).toBe(true);
    await user.clear(search);
    await user.type(search, "alex");
    await user.click(get(/#1\s*Alex/));
    await user.click(screen.getByLabelText("Morale boost"));
    await user.click(get("Select Alex"));
    expect((await dialog("Select Alex?")).textContent).toContain(
      "Payroll 46/45 · Roster 16/15. Over limit",
    );
    await user.click(get("Cancel"));
    expect(search).toHaveProperty("value", "alex");
    await user.click(get("Pass pick"));
    await user.type(
      panel("Pass pick 1").getByLabelText("Reason"),
      "No selection",
    );
    await user.click(
      panel("Pass pick 1").getByRole("button", { name: "Pass pick" }),
    );
    await confirm(user, "Pass the on-the-clock pick?", "Pass pick");
    await screen.findByText("BOS on the clock · Pick 2");
    expect(screen.getByLabelText("Find a prospect")).toHaveProperty(
      "value",
      "",
    );
    expect(screen.getByLabelText("Morale boost")).toHaveProperty(
      "checked",
      false,
    );
    expect(disabled(get("Select prospect"))).toBe(true);
  });
});

it("validates the rotation and preserves the distinction between zero and cleared minutes", async () => {
  const roster = recording.teamProfiles.BOS.roster;
  admin.mockImplementation((path, options) => {
    if (!options?.method && path === "/admin/overview") return overview;
    if (path === "/admin/teams/BOS/rotation" && options?.method === "PUT")
      return { data: roster, auditId: 72, undoable: true };
    return unexpected(path, options);
  });
  const user = open("/office/rosters");
  await user.selectOptions(
    await screen.findByRole("combobox", { name: "Team" }),
    "BOS",
  );
  const [starter] = roster;
  const sixthPlayer = roster[5];
  assert(
    starter && sixthPlayer,
    "Expected at least six players in the recording",
  );
  const order = await screen.findByLabelText(`${starter.name} rotation order`);
  const change = (field: HTMLElement, value: string) =>
    fireEvent.change(field, { target: { value } });
  const save = get("Save rotation");
  change(order, "2");
  expect(screen.getByText(/Duplicate orders 2/)).toBeTruthy();
  expect(save.matches(":disabled")).toBe(true);
  change(order, "");
  const sixth = screen.getByLabelText(`${sixthPlayer.name} starter`);
  await user.click(sixth);
  expect(screen.getByText(/6\/5 starters/)).toBeTruthy();
  expect(save.matches(":disabled")).toBe(true);
  await user.click(sixth);
  const minutes = screen.getAllByLabelText(/target minutes/);
  const reserve = minutes[5];
  const nextReserve = minutes[6];
  assert(reserve && nextReserve, "Expected target minutes for the reserves");
  for (const input of minutes.slice(0, 5)) change(input, "48");
  change(reserve, "1");
  expect(screen.getByText(/241\/240/)).toBeTruthy();
  expect(save.matches(":disabled")).toBe(true);
  change(reserve, "0");
  change(nextReserve, "1");
  change(nextReserve, "");
  expect(screen.getByText(/240\/240/)).toBeTruthy();
  await user.click(save);
  await confirm(user, "Save rotation?", "Save rotation");
  await screen.findByText("Rotation saved.");
  expect(
    calls("/admin/teams/BOS/rotation", "PUT").map((call) => call?.body),
  ).toEqual([
    {
      expected: roster.map(
        ({ slug, rotationOrder, isStarter, targetMinutes }) => ({
          slug,
          rotationOrder,
          isStarter,
          targetMinutes,
        }),
      ),
      players: roster.map(({ slug, rotationOrder, isStarter }, index) => ({
        playerSlug: slug,
        rotationOrder: index ? rotationOrder : null,
        isStarter,
        targetMinutes: index < 5 ? 48 : index === 5 ? 0 : null,
      })),
    },
  ]);
});
