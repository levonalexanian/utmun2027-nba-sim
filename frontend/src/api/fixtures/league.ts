import type {
  Audit, Contract, Draft, Expansion, Game, OfficeFreeAgent, Pick, PlayerCard, Playoffs, PopularityChange,
  RosterPlayer, Settings, SimulationJob, Staff, Standing, Status, Tactics, Trade,
} from "../types";
import { alignment, openingRosters } from "./alignment";

const startYear = 2026;
const openingDemo = import.meta.env.VITE_FIXTURE_PHASE === "expansion";
export const asOf = "2027-02-12T18:00:00.000Z";
export const defaultTactics: Tactics = { pace: 0, threePointEmphasis: 0, defensiveFocus: "BALANCED", loadManagement: 0, developmentPlan: "BALANCED", notes: null };
const nameOverrides: Record<string, string> = {
  "lebron-james": "LeBron James", "luka-doncic": "Luka Dončić", "nikola-jokic": "Nikola Jokić",
  "shai-gilgeous-alexander": "Shai Gilgeous-Alexander", "victor-wembanyama": "Victor Wembanyama",
  "anthony-edwards": "Anthony Edwards", "deaaron-fox": "De’Aaron Fox", "lamelo-ball": "LaMelo Ball",
  "nickeil-alexander-walker": "Nickeil Alexander-Walker", "og-anunoby": "OG Anunoby",
};
const jersey: Record<string, string> = {
  "lebron-james": "23", "luka-doncic": "77", "nikola-jokic": "15", "shai-gilgeous-alexander": "2",
  "victor-wembanyama": "1", "scottie-barnes": "4", "jayson-tatum": "0", "stephen-curry": "30", "anthony-edwards": "5",
};

export function displayName(slug: string) {
  return nameOverrides[slug] ?? slug.split("-").map((word) => word[0]?.toUpperCase() + word.slice(1)).join(" ");
}

const ranked = [
  "BOS NYK CLE DET MIN TOR ORL PHI MIA ATL MIL IND CHI CHA BKN WAS",
  "OKC DEN SAS LAL HOU GSW SEA PHX DAL POR LAC MEM SAC LVJ UTA NOP",
].map((group) => group.split(" "));

export const standings: Standing[][] = ranked.map((group, conference) => group.map((team, index) => {
  const wins = 31 - index - Math.floor(index / 3) + conference;
  const losses = 40 - wins;
  const homeWins = Math.ceil(wins * .55);
  return {
    team, seed: index + 1, playoffSeed: index < 6 ? index + 1 : null, wins, losses,
    winPct: wins / 40, gamesBack: index + Math.floor(index / 3), homeWins, homeLosses: 20 - homeWins,
    awayWins: wins - homeWins, awayLosses: 20 - (wins - homeWins), lastTenWins: Math.round(wins / 4),
    lastTenLosses: 10 - Math.round(wins / 4), streak: index % 3 ? `W${index % 4 + 1}` : `L${index % 2 + 1}`,
  };
}));

const position = ["PG", "SF", "SG", "PF", "C"];

function player(id: number, slug: string, team: string | null, order: number): PlayerCard {
  return {
    id, slug, name: displayName(slug), team, position: position[(order - 1) % position.length]!,
    secondaryPosition: null, jerseyNumber: jersey[slug] ?? String((17 * id) % 54),
    salaryCost: order <= 3 ? 4 : order <= 6 ? 3 : order <= 11 ? 2 : 1,
    injured: slug === "jayson-tatum", freeAgent: false, prospect: false,
  };
}

export function game(id: number, day: number, awayTeam: string, homeTeam: string, awayScore: number | null = null, homeScore: number | null = null, stage = "REGULAR_SEASON"): Game {
  return {
    id, day, seasonYear: startYear, stage, awayTeam, homeTeam, awayScore, homeScore, overtimePeriods: 0,
    status: homeScore == null ? "SCHEDULED" : "FINAL", revealed: homeScore !== null, playInSlot: null,
    seriesId: null, seriesGameNumber: null,
  };
}

const games = [
  game(628, 41, "TOR", "BOS", 106, 117), game(629, 41, "DEN", "OKC", 115, 122),
  game(630, 41, "LAL", "GSW", 118, 112), game(631, 41, "NYK", "CLE", 105, 109),
  game(632, 41, "SEA", "LVJ", 113, 104), game(633, 41, "MIN", "CHI", 121, 110),
  game(634, 41, "PHX", "SAS", 112, 126), game(635, 41, "MIA", "ORL", 102, 110),
  game(650, 42, "TOR", "PHI"), game(651, 42, "HOU", "LAL"), game(652, 42, "SAS", "SEA"),
  game(653, 42, "BOS", "NYK"), game(620, 40, "OKC", "SAS", 123, 112),
  game(619, 40, "TOR", "DET", 116, 108), game(618, 40, "PHX", "LVJ", 118, 112),
];

const freeSlugs = ["malik-beasley", "ben-simmons", "markelle-fultz", "precious-achiuwa", "cam-reddish"];
const prospectSlugs = ["aj-dybantsa", "darryn-peterson", "cameron-boozer", "caleb-wilson", "kingston-flemings", "mikel-brown-jr", "jayden-quaintance", "nate-ament"];

const announcements = [
  ["POPULARITY_EDIT", "Expansion rivalry lifts league popularity after a sold-out game in Las Vegas.", ["SEA", "LVJ"]],
  ["TRADE_APPROVED", "Toronto acquires a 2028 second-round pick from Denver.", ["TOR", "DEN"]],
  ["FREE_AGENT_SIGNED", "Milwaukee confirms a free-agent signing.", ["MIL"]],
  ["INJURY_EDIT", "Boston lists Jayson Tatum as out for two games.", ["BOS"]],
  ["SETTINGS_EDIT", "League Office confirms the team salary cap at 45 units.", []],
  ["DRAFT_SELECTION", "Seattle announces its first rookie selection.", ["SEA"]],
] as const;

const audit: Audit[] = announcements.map(([kind, summary, teams], index) => ({
  id: 100 - index, kind, summary, teams: [...teams], seasonYear: startYear, simDay: 41 - Math.floor(index / 2),
  playerSlug: null, createdAt: asOf, actorNote: null, before: null, after: null,
  hasSnapshot: index === 0 || index === 4, revertsId: null, rolledBackById: null,
}));

const history: PopularityChange[] = [
  [50, 55, "Opening night drew a full house."], [55, 53, "Negotiations pushed back the schedule."],
  [53, 58, "The league announced an all-delegate event."], [58, 56, "An injury sidelined a marquee starter."],
  [56, 59, "Fans backed the updated conference schedule."], [59, 63, "Seattle and Las Vegas sold out their first rivalry game."],
].map(([previousValue, newValue, reason], index) => ({
  id: index + 1, seasonYear: startYear, previousValue: Number(previousValue), newValue: Number(newValue),
  reason: String(reason), createdAt: `2027-02-${String(index + 7).padStart(2, "0")}T18:00:00.000Z`,
}));

export type FixtureLeague = {
  status: Status;
  settings: Settings;
  roster: RosterPlayer[];
  games: Game[];
  playoffs: Playoffs;
  draft: Draft;
  expansion: Expansion;
  freeAgents: OfficeFreeAgent[];
  history: PopularityChange[];
  audit: Audit[];
  publicIds: number[];
  trades: Trade[];
  contracts: Record<string, Contract>;
  tactics: Record<string, Tactics>;
  staff: Record<string, Staff[]>;
  lotteryOrder: string[];
  recovery: Record<number, Partial<FixtureLeague>>;
  jobs: Record<number, { job: SimulationJob; ids: number[]; startedAt: number }>;
};

export function initialLeague(): FixtureLeague {
  const roster = Object.entries(openingRosters).flatMap(([team, slugs], teamIndex) => slugs.map((slug, index) => ({
    ...player(15 * teamIndex + index + 1, slug, team, index + 1),
    rotationOrder: index + 1, isStarter: index < 5, targetMinutes: index < 5 ? 30 : index < 10 ? 18 : 0,
    overall: index < 5 ? 90 - index * 4 : 72 - index,
  })));
  const ordered = [...ranked[0]!, ...ranked[1]!].reverse();
  const picks: Pick[] = [1, 2].flatMap((round) => ordered.map((team, index) => ({
    id: (round - 1) * 32 + index + 1, year: startYear, round, originalTeam: team,
    ownerTeam: team, originalPickNumber: index + 1, pickNumber: (round - 1) * 32 + index + 1,
    status: "AVAILABLE", protectionNotes: index === 20 ? "Top-10 protected" : null, resolutionNotes: null,
    playerSlug: null, moraleBoost: false,
  })));
  for (const abbr of openingDemo ? [] : ["SEA", "LVJ"]) {
    const incoming = roster.filter((person) => person.rotationOrder === (abbr === "SEA" ? 15 : 14)).slice(abbr === "SEA" ? 0 : 12, abbr === "SEA" ? 12 : 24);
    incoming.forEach((person, index) => {
      person.team = abbr;
      person.rotationOrder = index + 1;
      person.isStarter = index < 5;
    });
  }
  return {
    status: { seasonYear: startYear, phase: openingDemo ? "EXPANSION_DRAFT" : "REGULAR_SEASON", simDay: openingDemo ? 0 : 41, popularity: openingDemo ? 50 : 63, tradeDeadlinePassed: false },
    settings: { seasonYear: startYear, salaryCap: 45, maxIndividualSalary: 4, rosterMin: 12, rosterMax: 15 },
    roster, games: [...games, ...Array.from({ length: 40 }, (_, index) => game(700 + index, 43 + index, ranked[0]![index % 16]!, ranked[1]![index % 16]!))],
    playoffs: { seasonYear: startYear, playIn: [], series: [] },
    draft: {
      year: startYear, lottery: { ran: false, revealedCount: 0, total: 16, teams: ordered.slice(0, 16).map((team, index) => ({ team, weight: 16 - index })), slots: [] },
      onTheClock: null, picks, prospects: prospectSlugs.map((slug, index) => ({
        id: 500 + index, scoutingRank: index + 1, scoutingNotes: null, player: { ...player(500 + index, slug, null, index + 1), prospect: true },
      })),
    },
    expansion: {
      seasonYear: startYear, firstTeam: null, onTheClock: null, completedAt: null, protectionsLockedAt: null,
      protections: alignment.filter((team) => !team.isExpansion).map(({ abbreviation: team }) => ({ team, playerSlugs: roster.filter((person) => person.team === team).slice(0, 8).map((person) => person.slug) })),
      available: [], picks: [],
    },
    freeAgents: freeSlugs.map((slug, index) => ({
      id: 800 + index, status: "AVAILABLE", player: { ...player(800 + index, slug, null, index + 5), freeAgent: true },
      allowedTeams: index === 0 ? ["SEA", "LVJ", "TOR", "LAL"] : [], signedTeam: null, salaryCost: null, notes: null, bids: [],
    })),
    history, audit, publicIds: audit.map((entry) => entry.id), trades: [], contracts: {}, tactics: {}, staff: {}, lotteryOrder: [], recovery: {}, jobs: {},
  };
}

const storage = "league-fixture-v2";
let memory: FixtureLeague | undefined;

export function readLeague(): FixtureLeague {
  try {
    const raw = localStorage.getItem(storage);
    return raw ? JSON.parse(raw) as FixtureLeague : structuredClone(initialLeague());
  } catch {
    return structuredClone(memory ?? initialLeague());
  }
}

export function saveLeague(state: FixtureLeague) {
  memory = structuredClone(state);
  try { localStorage.setItem(storage, JSON.stringify(state)); } catch { return; }
}
