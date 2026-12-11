import { ApiError, type Query } from "../transport";
import type { Game, HistoricalStats, Line, PlayerCard, SeasonStats, Standing, TeamDetail, Totals } from "../types";
import { alignment } from "./alignment";
import { defaultTactics, standings, type FixtureLeague } from "./league";

export function notFound(kind: string): never {
  throw new ApiError(`${kind} could not be found.`, 404, "NOT_FOUND");
}

export function page<T>(items: T[], query: Query = {}) {
  const from = Number(query.offset ?? 0);
  const to = from + Number(query.limit ?? 50);
  return { items: items.slice(from, to), nextOffset: to < items.length ? to : null };
}

export function teamDetail(state: FixtureLeague, abbreviation: string): TeamDetail {
  const team = alignment.find((team) => team.abbreviation === abbreviation);
  if (!team) return notFound("Team");
  const roster = state.roster.filter((person) => person.team === abbreviation).sort((a, b) => (a.rotationOrder ?? 99) - (b.rotationOrder ?? 99));
  const { salaryCap: limit, rosterMin, rosterMax } = state.settings;
  const used = roster.reduce((sum, person) => sum + person.salaryCost, 0);
  return {
    team, roster, standing: standingGroups(state).flat().find((row) => row.team === abbreviation)!,
    cap: { used, limit, room: limit - used, rosterCount: roster.length, rosterMin, rosterMax },
    picks: state.draft.picks.filter((pick) => pick.ownerTeam === abbreviation),
    tactics: state.tactics[abbreviation] ?? defaultTactics,
    staff: state.staff[abbreviation] ?? ["HEAD_COACH", "DEVELOPMENT", "NUTRITION"].map((role) => ({ role, name: null, quality: 5, plan: null })),
    recentGames: state.games.filter((game) => game.revealed && involved(game, abbreviation)).sort((a, b) => b.day - a.day).slice(0, 5),
    transactions: publicTransactions(state).filter((entry) => entry.teams.includes(abbreviation)).slice(0, 10),
  };
}

function publicTransactions(state: FixtureLeague) {
  return state.audit.filter(({ id, rolledBackById }) => state.publicIds.includes(id) && rolledBackById === null)
    .map(({ id, kind, summary, teams, playerSlug, createdAt, simDay, seasonYear }) => ({ id, kind, summary, teams, playerSlug, createdAt, simDay, seasonYear }));
}

function involved(game: Game, team: string) {
  return game.awayTeam === team || game.homeTeam === team;
}

function standingGroups(state: FixtureLeague) {
  return standings.map((group) => {
    const rows = group.map((row) => {
      const next = { ...row };
      for (const game of state.games.filter((game) => game.day > 41 && game.stage === "REGULAR_SEASON" && game.revealed && involved(game, row.team))) {
        const atHome = game.homeTeam === row.team;
        const won = (game.homeScore! > game.awayScore!) === atHome;
        if (won) {
          next.wins++;
          if (atHome) next.homeWins++; else next.awayWins++;
        } else {
          next.losses++;
          if (atHome) next.homeLosses++; else next.awayLosses++;
        }
      }
      next.winPct = next.wins / (next.wins + next.losses);
      return next;
    }).sort((a, b) => b.winPct! - a.winPct! || a.team.localeCompare(b.team));
    const top = rows[0]!;
    return rows.map((row, index) => ({ ...row, seed: index + 1, gamesBack: gap(top, row) }));
  });
}

function gap(top: Standing, row: Standing) {
  return (top.wins - row.wins + row.losses - top.losses) / 2;
}

export function players(state: FixtureLeague): PlayerCard[] {
  return [...state.roster, ...state.freeAgents.filter((entry) => entry.status === "AVAILABLE").map((entry) => entry.player), ...state.draft.prospects.map((entry) => entry.player)];
}

function totals(points: number, index: number): Totals {
  return {
    minutes: Math.max(0, 36 - index * 2), points, rebounds: (index * 3 + 7) % 12,
    offensiveRebounds: index % 3, defensiveRebounds: (index * 3 + 7) % 12 - index % 3,
    assists: (index * 2 + 6) % 9, steals: (index + 1) % 3, blocks: index % 3, turnovers: (index + 2) % 5,
    fouls: (index + 2) % 5, fieldGoalsMade: Math.floor(points / 3), fieldGoalsAttempted: Math.floor(points / 2) + index % 4,
    threesMade: index % 4, threesAttempted: index % 4 + 2, freeThrowsMade: index % 6, freeThrowsAttempted: index % 6 + 1,
  };
}

export function boxLines(state: FixtureLeague, game: Game, team: string): Line[] {
  if (!game.revealed || game.status !== "FINAL") return [];
  const score = (game.homeTeam === team ? game.homeScore : game.awayScore) ?? 0;
  const roster = teamDetail(state, team).roster;
  const pointsShare = [25, 20, 16, 13, 11, 9, 8, 6, 5, 3];
  let unassigned = score;
  return roster.map((person, index) => {
    const dnpReason = person.injured ? "Injury" : index >= pointsShare.length ? "Coach’s decision" : null;
    const points = dnpReason ? 0 : index === pointsShare.length - 1 ? unassigned : Math.floor(score * pointsShare[index]! / 116);
    unassigned -= points;
    return {
      ...totals(points, index), playerSlug: person.slug, playerName: person.name, isStarter: person.isStarter,
      plusMinus: ((game.id + index * 5) % 29) - 11, dnpReason,
    };
  });
}

const statKeys = Object.keys(totals(0, 0)) as (keyof Totals)[];

function box(state: FixtureLeague, game: Game, team: string) {
  const lines = boxLines(state, game, team);
  const played = lines.filter((line) => !line.dnpReason);
  const sums = Object.fromEntries(statKeys.map((key) => [key, played.reduce((sum, line) => sum + line[key], 0)])) as Totals;
  return { team, lines, totals: played.length ? { ...sums, plusMinus: played.reduce((sum, line) => sum + line.plusMinus, 0) } : null };
}

function seasonStats(year: number, games: number, id: number): SeasonStats {
  const count = totals(14 + id % 18, id % 8);
  return {
    ...Object.fromEntries(statKeys.map((key) => [key, count[key] * games])) as Totals,
    seasonYear: year, games, starts: Math.max(0, games - id % 5),
  };
}

function publicGame(game: Game): Game {
  return game.revealed ? game : { ...game, status: "SCHEDULED", homeScore: null, awayScore: null, overtimePeriods: 0 };
}

function daysDescending(a: Game, b: Game) { return b.day - a.day || a.id - b.id; }

export function publicRead(state: FixtureLeague, path: string, query: Query = {}): unknown {
  const [, entity, resource] = path.split("/").map(decodeURIComponent);
  switch (entity) {
    case "health": return { status: "ok" };
    case "status": return state.status;
    case "standings": {
      const groups = standingGroups(state);
      return {
        seasonYear: state.status.seasonYear,
        conferences: ["EAST", "WEST"].map((conference, index) => ({ conference, teams: groups[index] })),
        divisions: [...new Set(alignment.map((team) => team.division))].map((division) => {
          const conference = alignment.find((team) => team.division === division)!.conference;
          const rows = groups.flat().filter((row) => alignment.find((team) => team.abbreviation === row.team)?.division === division);
          return { conference, division, teams: rows.map((row) => ({ ...row, gamesBack: gap(rows[0]!, row) })) };
        }),
      };
    }
    case "teams": return resource ? teamDetail(state, resource) :
      alignment.map((team) => ({ ...team, wins: standingGroups(state).flat().find((row) => row.team === team.abbreviation)?.wins ?? 0 }));
    case "schedule": {
      const day = query.day ? Number(query.day) : query.team ? null : state.games.filter((game) => game.revealed).sort(daysDescending)[0]?.day ?? 1;
      const list = state.games.filter((game) => (day === null || game.day === day) && (!query.team || involved(game, String(query.team))) && (!query.stage || game.stage === query.stage));
      const { items: games, nextOffset } = page(list, query);
      return { seasonYear: state.status.seasonYear, day, games: games.map(publicGame), nextOffset };
    }
    case "games": {
      const game = [...state.games, ...state.playoffs.playIn, ...state.playoffs.series.flatMap((series) => series.games)].find(({ id }) => id === Number(resource));
      if (!game) return notFound("Game");
      return {
        game: publicGame(game), home: box(state, game, game.homeTeam), away: box(state, game, game.awayTeam),
        injuries: game.revealed && involved(game, "BOS") ? [{ playerSlug: "jayson-tatum", playerName: "Jayson Tatum", description: "Ankle soreness", gamesOut: 2 }] : [],
      };
    }
    case "players": {
      const list = players(state);
      if (resource) {
        const player = list.find(({ slug }) => slug === resource);
        if (!player) return notFound("Player");
        const currentSeasonStats = player.team ? seasonStats(2026, 40 - player.id % 4, player.id) : null;
        const historicalStats: HistoricalStats[] = player.prospect ? [] : Array.from({ length: 5 }, (_, index) => ({
          ...seasonStats(2025 - index, 62 - index * 7, player.id - index),
          teamCode: player.team ?? "TOT", trueShootingPct: .571, effectiveFieldGoalPct: .531, usagePct: .264,
          per: null, winShares: null, boxPlusMinus: null, vorp: null,
        }));
        const gameLog = player.team ? state.games.filter((game) => game.revealed && involved(game, player.team!)).sort(daysDescending).flatMap((game) => {
          const line = boxLines(state, game, player.team!).find(({ playerSlug }) => playerSlug === player.slug);
          return line ? [{ line, game }] : [];
        }) : [];
        const bio = {
          birthDate: `${1984 + player.id % 22}-07-17`, heightInches: 73 + player.id % 12, weightLbs: 187 + player.id % 75,
          country: null, college: null, previousTeam: null, draftYear: null, draftPickNumber: null,
          yearsPro: player.prospect ? 0 : 3 + player.id % 9, salary2025Usd: null, noHistoryReason: player.prospect ? "Incoming draft prospect." : null,
        };
        return { player, bio, historicalStats, currentSeasonStats, seasonStats: currentSeasonStats ? [currentSeasonStats] : [], gameLog, ratings: null,
          contract: player.team ? state.contracts[player.slug] ?? { status: "ACTIVE", salaryCost: player.salaryCost, startSeasonYear: 2026, endSeasonYear: null } : null };
      }
      const normalize = (value: string) => value.normalize("NFD").replace(/\p{Diacritic}/gu, "").toLowerCase();
      const search = normalize(String(query.q ?? ""));
      const { items, nextOffset } = page(list.filter((player) =>
        (!search || normalize(player.name).includes(search) || player.slug.includes(search)) &&
        (!query.team || player.team === query.team) && (!query.position || player.position === query.position || player.secondaryPosition === query.position) &&
        (!query.pool || (query.pool === "ROSTER" && player.team) || (query.pool === "FREE_AGENT" && player.freeAgent) || (query.pool === "PROSPECT" && player.prospect)))
        .sort((a, b) => a.name.localeCompare(b.name)), query);
      return { players: items, nextOffset };
    }
    case "leaders": {
      const stat = String(query.stat ?? "PTS");
      const stars = ["shai-gilgeous-alexander", "luka-doncic", "nikola-jokic", "anthony-edwards", "victor-wembanyama", "scottie-barnes", "stephen-curry"];
      if (stat === "REB") stars.unshift(stars.splice(2, 1)[0]!);
      if (stat === "AST") stars.unshift(stars.splice(1, 1)[0]!);
      const list = [...stars.map((slug) => state.roster.find((item) => item.slug === slug)).filter((player) => player !== undefined),
        ...state.roster.filter((player) => player.isStarter && !stars.includes(player.slug))].slice(0, Number(query.limit ?? 20));
      const lead: Record<string, number> = { PTS: 32.6, REB: 13.8, AST: 10.7, STL: 2.3, BLK: 3.1, TOV: 4.5, MIN: 38.1, FG_PCT: .656, THREE_PCT: .462, FT_PCT: .946 };
      const max = lead[stat] ?? 32.6;
      return { seasonYear: state.status.seasonYear, stat, minGames: 20,
        leaders: list.map((player, index) => ({ rank: index + 1, player, games: 41 - index % 7, value: max * (1 - index * .019) })) };
    }
    case "playoffs": return { ...state.playoffs, series: state.playoffs.series.map((series) => ({
      ...series, games: series.games.map((game) => game.revealed ? game : { ...game, status: "SCHEDULED", homeScore: null, awayScore: null }),
    })).filter((series) => series.revealed),
    playIn: state.playoffs.playIn.map((game) => game.revealed ? game : { ...game, status: "SCHEDULED", homeScore: null, awayScore: null }) };
    case "draft": return { ...state.draft, lottery: {
      ...state.draft.lottery, slots: state.lotteryOrder.slice(0, state.draft.lottery.revealedCount)
        .map((team, index) => ({ team, pickNumber: state.lotteryOrder.length - index })),
    } };
    case "free-agents": return { seasonYear: state.status.seasonYear, freeAgents: state.freeAgents.map(({ bids, ...entry }) => {
      void bids;
      return entry;
    }) };
    case "transactions": {
      const list = publicTransactions(state).filter((entry) => (!query.team || entry.teams.includes(String(query.team))) && (!query.kind || entry.kind === query.kind));
      const { items: transactions, nextOffset } = page(list, query);
      return { seasonYear: state.status.seasonYear, transactions, nextOffset };
    }
    case "popularity": return { value: state.status.popularity, history: state.history };
    default: return notFound("Resource");
  }
}
