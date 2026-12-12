export const phaseOrder = [
  "EXPANSION_DRAFT",
  "OFFSEASON",
  "DRAFT_LOTTERY",
  "DRAFT",
  "FREE_AGENCY",
  "REGULAR_SEASON",
  "PLAY_IN",
  "PLAYOFFS",
  "COMPLETE",
] as const;

export type Phase = (typeof phaseOrder)[number];
export const auditKinds = [
  "TRADE_APPROVED",
  "TRADE_PENDING",
  "TRADE_REJECTED",
  "TRADE_REVERTED",
  "FREE_AGENT_SIGNED",
  "FREE_AGENT_LISTED",
  "FREE_AGENT_BID",
  "FREE_AGENT_CLOSED",
  "PLAYER_RELEASED",
  "DRAFT_SELECTION",
  "DRAFT_PICK_RESOLVED",
  "DRAFT_PICK_PASSED",
  "DRAFT_RESET",
  "DRAFT_LOTTERY",
  "EXPANSION_SELECTION",
  "ROSTER_EDIT",
  "CONTRACT_EDIT",
  "TACTICS_EDIT",
  "STAFF_EDIT",
  "SETTINGS_EDIT",
  "PHASE_CHANGE",
  "POSTSEASON_REVEAL",
  "SNAPSHOT_CREATED",
  "SIM_RUN",
  "INJURY_EDIT",
  "POPULARITY_EDIT",
  "ROLLBACK",
] as const;

export type AuditKind = (typeof auditKinds)[number];
export type Conference = "EAST" | "WEST";
export interface Status {
  seasonYear: number;
  phase: Phase;
  simDay: number;
  popularity: number;
  tradeDeadlinePassed: boolean;
}
export interface Team {
  id: number;
  abbreviation: string;
  name: string;
  conference: Conference;
  division: string;
  gmName: string;
  isExpansion: boolean;
}
export interface Standing {
  team: string;
  seed: number;
  playoffSeed: number | null;
  wins: number;
  losses: number;
  winPct: number | null;
  gamesBack: number;
  homeWins: number;
  homeLosses: number;
  awayWins: number;
  awayLosses: number;
  lastTenWins: number;
  lastTenLosses: number;
  streak: string | null;
}
interface StandingGroup {
  conference: Conference;
  teams: Standing[];
}
export interface Standings {
  seasonYear: number;
  conferences: StandingGroup[];
  divisions: (StandingGroup & { division: string })[];
}
export const gameStages = ["REGULAR_SEASON", "PLAY_IN", "PLAYOFFS"] as const;
export const positions = ["PG", "SG", "SF", "PF", "C"] as const;
export const playerPools = ["ROSTER", "FREE_AGENT", "PROSPECT"] as const;
type GameStage = (typeof gameStages)[number];
type PlayoffRound =
  "FIRST_ROUND" | "CONFERENCE_SEMIFINALS" | "CONFERENCE_FINALS" | "FINALS";
export interface Game {
  id: number;
  seasonYear: number;
  stage: GameStage;
  day: number;
  homeTeam: string;
  awayTeam: string;
  status: "SCHEDULED" | "FINAL";
  homeScore: number | null;
  awayScore: number | null;
  overtimePeriods: number;
  revealed: boolean;
  playInSlot: string | null;
  seriesId: number | null;
  seriesGameNumber: number | null;
}
export interface Schedule {
  seasonYear: number;
  day: number | null;
  games: Game[];
  nextOffset: number | null;
}
export interface Totals {
  minutes: number;
  points: number;
  rebounds: number;
  offensiveRebounds: number;
  defensiveRebounds: number;
  assists: number;
  steals: number;
  blocks: number;
  turnovers: number;
  fouls: number;
  fieldGoalsMade: number;
  fieldGoalsAttempted: number;
  threesMade: number;
  threesAttempted: number;
  freeThrowsMade: number;
  freeThrowsAttempted: number;
}
export type Line = Totals & {
  playerSlug: string;
  playerName: string;
  isStarter: boolean;
  plusMinus: number;
  dnpReason: string | null;
};
export interface Box {
  team: string;
  lines: Line[];
  totals: (Totals & { plusMinus: number }) | null;
}
interface Injury {
  playerSlug: string;
  playerName?: string | null;
  description: string;
  gamesOut: number;
}
export interface GameDetail {
  game: Game;
  home: Box;
  away: Box;
  injuries: Injury[];
}
export interface PlayerCard {
  draftYear?: number | null;
  birthDate?: string | null;
  heightInches?: number | null;
  weightLbs?: number | null;
  id: number;
  slug: string;
  name: string;
  position: string;
  secondaryPosition: string | null;
  openingSalaryCost: number;
  activeSalaryCost: number | null;
  team: string | null;
  jerseyNumber: string | null;
  salaryCost: number;
  injured: boolean;
  freeAgent: boolean;
  prospect: boolean;
}
export type RosterPlayer = PlayerCard & {
  rotationOrder: number | null;
  isStarter: boolean;
  targetMinutes: number | null;
  overall: number | null;
};
export interface Bio {
  birthDate: string | null;
  heightInches: number | null;
  weightLbs: number | null;
  country: string | null;
  college: string | null;
  previousTeam: string | null;
  draftYear: number | null;
  draftPickNumber: number | null;
  draftClassYear?: number | null;
  yearsPro: number;
  salary2025Usd: number | null;
  noHistoryReason: string | null;
}
interface Ratings {
  basis: "NBA_STATS" | "PROJECTION";
  overall: number;
  offense: number;
  defense: number;
  shooting: number;
  playmaking: number;
  rebounding: number;
  durability: number;
}
type ContractStatus = "ACTIVE" | "EXPIRING";
export interface Contract {
  status: ContractStatus;
  salaryCost: number;
  startSeasonYear: number;
  endSeasonYear: number | null;
}
export type ContractPatch = Partial<Omit<Contract, "startSeasonYear">> & {
  reason: string;
  fromTeam: string;
};
export type SeasonStats = Totals & {
  seasonYear: number;
  games: number;
  starts: number;
};
type HistoricalStats = SeasonStats & {
  teamCode: string;
  trueShootingPct: number | null;
  effectiveFieldGoalPct: number | null;
  usagePct: number | null;
  per: number | null;
  winShares: number | null;
  boxPlusMinus: number | null;
  vorp: number | null;
};
export interface PlayerDetail {
  player: PlayerCard;
  bio: Bio;
  ratings: Ratings | null;
  contract: Contract | null;
  historicalStats: HistoricalStats[];
  currentSeasonStats: SeasonStats | null;
  seasonStats: SeasonStats[];
  gameLog: { game: Game; team: string; line: Line }[];
}
export interface Cap {
  maxIndividualSalary: number;
  maxStarters: number;
  regulationMinutes: number;
  used: number;
  limit: number;
  room: number;
  rosterCount: number;
  rosterMin: number;
  rosterMax: number;
}
export const defensiveFocuses = ["BALANCED", "PERIMETER", "INTERIOR"] as const;
export const developmentPlans = [
  "BALANCED",
  "SHOOTING",
  "PLAYMAKING",
  "DEFENSE",
  "REBOUNDING",
] as const;
export const staffRoles = ["HEAD_COACH", "DEVELOPMENT", "NUTRITION"] as const;
export interface Tactics {
  pace: number;
  threePointEmphasis: number;
  defensiveFocus: (typeof defensiveFocuses)[number];
  loadManagement: number;
  developmentPlan: (typeof developmentPlans)[number];
  notes: string | null;
}
export interface Staff {
  role: (typeof staffRoles)[number];
  name: string | null;
  quality: number;
  plan: string | null;
}
export interface TeamDetail {
  team: Team;
  standing: Standing;
  cap: Cap;
  roster: RosterPlayer[];
  picks: Pick[];
  unassignedPicks?: Pick[];
  tactics: Tactics | null;
  staff: Staff[];
  recentGames: Game[];
  transactions: Transaction[];
}
export interface Series {
  id: number;
  slot: string;
  round: PlayoffRound;
  conference: Conference | null;
  higherSeedTeam: string;
  lowerSeedTeam: string;
  higherSeed: number | null;
  lowerSeed: number | null;
  higherSeedWins: number;
  lowerSeedWins: number;
  winnerTeam: string | null;
  revealed: boolean;
  games: Game[];
}
export interface Playoffs {
  seasonYear: number;
  playIn: Game[];
  series: Series[];
}
export type PickStatus = "AVAILABLE" | "UNRESOLVED" | "USED" | "FORFEITED";
export interface Pick {
  id: number;
  year: number;
  round: number;
  originalTeam: string;
  ownerTeam: string | null;
  originalPickNumber: number | null;
  pickNumber: number | null;
  status: PickStatus;
  protectionNotes: string | null;
  resolutionNotes: string | null;
  playerSlug: string | null;
  playerName: string | null;
  moraleBoost: boolean;
}
export interface Draft {
  year: number;
  lottery: {
    ran: boolean;
    revealedCount: number;
    total: number;
    teams: { team: string; weight: number }[];
    slots: { pickNumber: number; team: string }[];
  };
  picks: Pick[];
  onTheClock: number | null;
  prospects: Prospect[];
}
export type OfficeDraft = Draft & {
  actions: { id: number; auditId: number; kind: AuditKind }[];
  caps: Record<string, Cap>;
};
export interface Prospect {
  id: number;
  scoutingRank: number;
  scoutingNotes: string | null;
  player: PlayerCard;
}
export interface FreeAgent {
  id: number;
  status: "AVAILABLE" | "SIGNED" | "WITHDRAWN";
  player: PlayerCard;
  allowedTeams: string[];
  signedTeam: string | null;
  salaryCost: number | null;
  notes: string | null;
}
export interface FreeAgentList {
  maxIndividualSalary: number;
  seasonYear: number;
  freeAgents: FreeAgent[];
}
export interface Transaction {
  id: number;
  kind: AuditKind;
  seasonYear: number;
  simDay: number;
  summary: string;
  teams: string[];
  playerSlug: string | null;
  createdAt: string;
}
export interface PopularityChange {
  id: number;
  seasonYear: number;
  previousValue: number;
  newValue: number;
  reason: string;
  createdAt: string;
}
export interface Popularity {
  value: number;
  history: PopularityChange[];
  nextOffset: number | null;
}
export const leaderStats = [
  "PTS",
  "REB",
  "AST",
  "STL",
  "BLK",
  "TOV",
  "MIN",
  "FG_PCT",
  "THREE_PCT",
  "FT_PCT",
] as const;
export type LeaderStat = (typeof leaderStats)[number];
export interface Leaders {
  seasonYear: number;
  stat: LeaderStat;
  minGames: number;
  leaders: { rank: number; player: PlayerCard; games: number; value: number }[];
}

export interface Write<T> {
  data: T;
  auditId: number;
  undoable: boolean;
}
export type Audit = Transaction & {
  actorNote: string | null;
  before: unknown;
  after: unknown;
  hasSnapshot: boolean;
  revertsId: number | null;
  rolledBackById: number | null;
};
export interface SnapshotPreview {
  revision: number;
  snapshot: Audit & { recoverable: boolean };
  affectedEntries: Audit[];
  reactivatedEntries: Audit[];
  nextOffset: number | null;
}
export interface Overview {
  status: Status;
  pendingTrades: number;
  pendingBids: number;
  lastSimulation: Audit | null;
  audit: Audit[];
}
export type SimulationMode =
  | "DAY"
  | "WEEK"
  | "TO_DEADLINE"
  | "TO_END_OF_SEASON"
  | "NEXT_GAME"
  | "FINISH_SERIES"
  | "FINISH_ROUND"
  | "FINISH_PLAYOFFS";
export type SimulationSelection =
  | { mode: "FINISH_SERIES"; seriesId?: number }
  | { mode: Exclude<SimulationMode, "FINISH_SERIES">; seriesId?: never };
interface SimulationRange {
  mode: SimulationMode;
  fromDay: number;
  toDay: number;
  gameCount: number;
  upperBound: boolean;
}
export interface ApiProblem {
  code: string;
  message: string;
  details: unknown;
}
export type SimulationPreview = SimulationRange & { planVersion: string };
export type SimulationJob = SimulationRange & {
  matchups?: { id: number; day: number; awayTeam: string; homeTeam: string }[];
  id: number;
  status: "RUNNING" | "COMPLETED" | "CANCELLED" | "FAILED";
  completedGames: number;
  completedBatches: number;
  gameIds: number[];
  auditId: number | null;
  error: ApiProblem | null;
  stage: GameStage | null;
  injuries: number | null;
  completion: {
    stageCompleted: boolean;
    completedSeriesIds: number[];
    completedRounds: PlayoffRound[];
    seasonCompleted: boolean;
    championTeamId: number | null;
  } | null;
};
export type TradeAsset = { fromTeam: string; toTeam: string } & (
  | { playerSlug: string; playerName?: string; pickId?: never }
  | {
      playerSlug?: never;
      playerName?: never;
      pickId: number;
      year?: number;
      round?: number;
      originalTeam?: string;
      pickNumber?: number | null;
      protectionNotes?: string | null;
      resolutionNotes?: string | null;
    }
);
export interface TradeRequest {
  participants: { team: string; signed: boolean }[];
  assets: TradeAsset[];
  notes: string | null;
}
export type Trade = TradeRequest & {
  id: number;
  seasonYear: number;
  status: "PENDING" | "APPROVED" | "REJECTED" | "REVERTED";
  decisionNotes: string | null;
  createdAt: string;
  decidedAt: string | null;
  revertedAt: string | null;
};
export interface TradeValidation {
  canSubmit: boolean;
  validationVersion: string;
  valid: boolean;
  issues: {
    code: string;
    message: string;
    team: string | null;
    overridable: boolean;
  }[];
  teams: {
    team: string;
    capBefore: number;
    capAfter: number;
    salaryCap: number;
    rosterBefore: number;
    rosterAfter: number;
    rosterMin: number;
    rosterMax: number;
  }[];
}
export interface Expansion {
  seasonYear: number;
  firstTeam: string | null;
  onTheClock: string | null;
  protectionsLockedAt: string | null;
  completedAt: string | null;
  protections: {
    team: string;
    playerSlugs: string[];
    playerNames?: Record<string, string>;
  }[];
  available: PlayerCard[];
  picks: {
    id: number;
    pickNumber: number;
    fromTeam: string;
    toTeam: string;
    playerSlug: string;
    playerName: string;
    pickedAt: string;
  }[];
}
export interface Bid {
  id: number;
  team: string;
  attempt: number;
  salaryCost: number;
  status: "PENDING" | "APPROVED" | "REJECTED" | "WITHDRAWN";
  notes: string | null;
  createdAt: string;
  decidedAt: string | null;
  capRoomAfter: number | null;
  valid: boolean;
}
export type OfficeFreeAgent = FreeAgent & {
  bidRound: number;
  attemptsUsed: Record<string, number>;
  bids: Bid[];
};
export interface Settings {
  seasonYear: number;
  salaryCap: number;
  maxIndividualSalary: number;
  rosterMin: number;
  rosterMax: number;
}
export interface Rotation {
  playerSlug: string;
  rotationOrder: number | null;
  isStarter: boolean;
  targetMinutes: number | null;
}
