import {existsSync, readFileSync, readdirSync} from "node:fs";
import {basename, join} from "node:path";

const seedDir = import.meta.dirname;

export function readUtf8(path) {
    const bytes = readFileSync(path);
    try {
        return new TextDecoder("utf-8", {fatal: true}).decode(bytes);
    } catch (cause) {
        throw new Error(`${path}: invalid UTF-8`, {cause});
    }
}

const slugPattern = /^(?=.{1,80}$)[a-z0-9]+(?:-[a-z0-9]+)*$/;
const teamPattern = /^[A-Z]{3}$/;
const personGroups = ["players", "prospects", "free-agents"];

const countingStats = [
    "games", "starts", "points", "rebounds", "offensiveRebounds", "defensiveRebounds",
    "assists", "steals", "blocks", "turnovers", "fouls", "fieldGoalsMade",
    "fieldGoalsAttempted", "threesMade", "threesAttempted", "freeThrowsMade", "freeThrowsAttempted",
];

const fields = (type, names, properties = {}) => Object.fromEntries(
    names.map((name) => [name, {type, ...properties}]),
);

const columns = {
    Player: {
        ...fields("text", ["slug", "name", "position"], {required: true}),
        ...fields("text", ["secondaryPosition", "birthDate", "country", "college", "previousTeam", "jerseyNumber",
            "noHistoryReason"], {nullable: true}),
        ...fields("integer", ["nbaPlayerId", "heightInches", "weightLbs", "draftYear", "draftPickNumber",
            "salary2025Usd"], {nullable: true}),
        yearsPro: {type: "integer", min: 0},
    },
    HistoricalSeasonStat: {
        teamCode: {type: "text", required: true},
        ...fields("integer", ["seasonYear", "minutes", ...countingStats], {required: true}),
        ...fields("number", ["trueShootingPct", "effectiveFieldGoalPct", "usagePct", "per", "winShares",
            "boxPlusMinus", "vorp"], {nullable: true}),
    },
    DraftProspect: {
        ...fields("integer", ["draftYear", "scoutingRank"], {required: true}),
        scoutingNotes: {type: "text", nullable: true},
    },
    DraftPick: {
        ...fields("integer", ["draftYear", "round"], {required: true}),
        ...fields("text", ["originalTeam", "status"], {required: true}),
        ownerTeam: {type: "text", required: true, nullable: true},
        originalPickNumber: {type: "integer", required: true, nullable: true},
        protectionNotes: {type: "text", nullable: true},
    },
};

export const historyYears = [2021, 2022, 2023, 2024, 2025];
const longestGameMinutes = 48 + 6 * 5;

export function historyTotals(rows, report) {
    const totals = [];
    for (const [year, entries] of Map.groupBy(rows, (row) => row.seasonYear)) {
        const aggregates = entries.filter((row) => row.teamCode === "TOT");
        const splits = entries.filter((row) => row.teamCode !== "TOT");
        const valid = splits.length === 1 ? !aggregates.length : splits.length > 1 && aggregates.length === 1;
        const inWindow = historyYears.includes(year);
        report(inWindow, `${year} is outside the 2021–25 history window`);
        report(valid, `${year} needs one team row, or all team splits and a TOT row`);
        if (!inWindow || !valid) continue;

        const [total = splits[0]] = aggregates;
        for (const row of entries) {
            report(row.teamCode === "TOT" || row.games <= 82, `${year} ${row.teamCode} exceeds 82 games`);
            report(row.minutes <= longestGameMinutes * row.games,
                `${year} ${row.teamCode} minutes exceed even six overtimes per appearance`);
            const tsAttempts = row.fieldGoalsAttempted + 0.44 * row.freeThrowsAttempted;
            const ts = tsAttempts ? row.points / (2 * tsAttempts) : null;
            const efg = row.fieldGoalsAttempted ? (row.fieldGoalsMade + 0.5 * row.threesMade) / row.fieldGoalsAttempted : null;
            report(row.trueShootingPct == null || (ts !== null && Math.abs(row.trueShootingPct - ts) <= 0.00050001),
                `${year} ${row.teamCode} trueShootingPct disagrees with PTS, FGA and FTA`);
            report(row.effectiveFieldGoalPct == null || (efg !== null && Math.abs(row.effectiveFieldGoalPct - efg) <= 0.00050001),
                `${year} ${row.teamCode} effectiveFieldGoalPct disagrees with FGM, 3PM and FGA`);
        }
        if (aggregates.length) {
            for (const field of countingStats) {
                report(total[field] === splits.reduce((sum, split) => sum + split[field], 0),
                    `${year} TOT ${field} differs from the team splits`);
            }
            const minutes = splits.reduce((sum, split) => sum + split.minutes, 0);
            report(Math.abs(total.minutes - minutes) <= Math.floor(splits.length / 2),
                `${year} TOT minutes differ from the team splits beyond rounding`);
        }
        totals.push(total);
    }
    return totals.sort((a, b) => a.seasonYear - b.seasonYear);
}

export function sameFacts(actual, expected) {
    return Object.entries(expected).every(([field, value]) => actual[field] === value);
}

export function sameHistory(actual, expected) {
    const bySeasonTeam = new Map(actual.map((row) => [`${row.seasonYear}/${row.teamCode}`, row]));
    return actual.length === expected.length && expected.every((row) => {
        const found = bySeasonTeam.get(`${row.seasonYear}/${row.teamCode}`);
        return found && sameFacts(found, row);
    });
}

export function openingRosters(file = join(seedDir, "opening-rosters.tsv")) {
    const [header, ...lines] = readUtf8(file).replace(/\r?\n$/, "").split(/\r?\n/);
    const expected = new Map();
    const rotations = new Map();
    if (header !== "team\tslug\trotationOrder") throw new Error("Invalid opening-rosters.tsv header");
    for (const line of lines) {
        const [team, slug, order, ...extra] = line.split("\t");
        if (!teamPattern.test(team) || !slugPattern.test(slug) || expected.has(slug) || extra.length
            || !/^(?:[1-9]|1[0-5])$/.test(order)) {
            throw new Error(`opening-rosters.tsv: invalid or duplicate assignment: ${line}`);
        }
        const rotationOrder = Number(order);
        if (!rotations.has(team)) rotations.set(team, new Set());
        const orders = rotations.get(team);
        if (orders.has(rotationOrder)) throw new Error(`opening-rosters.tsv: duplicate rotation ${team} #${rotationOrder}`);
        orders.add(rotationOrder);
        expected.set(slug, {team, rotationOrder, isStarter: Number(rotationOrder <= 5)});
    }
    if (expected.size !== 450 || rotations.size !== 30 || [...rotations.values()].some((orders) => orders.size !== 15)) {
        throw new Error("opening-rosters.tsv must give each of 30 teams 15 unique players and slots");
    }
    return expected;
}

export function readLiteralInserts(file, allowedTables, directory = seedDir) {
    const input = readUtf8(join(directory, file));
    const gap = /(?:\s+|--[^\n]*|\/\*[\s\S]*?\*\/)+/y;
    const token = /'(?:''|[^'])*'|"[A-Za-z][A-Za-z0-9]*"|[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?|[A-Za-z][A-Za-z0-9]*|[(),;]/y;
    let cursor = 0;
    let found;
    const fail = (message, offset = cursor) => {
        const line = input.slice(0, offset).split("\n").length;
        throw new Error(`${file}:${line}: ${message}`);
    };
    const advance = () => {
        gap.lastIndex = cursor;
        if (gap.test(input)) cursor = gap.lastIndex;
        token.lastIndex = cursor;
        found = token.exec(input)?.[0];
        if (!found && cursor < input.length) fail("expected a SQL keyword, identifier, or literal");
    };
    const take = () => {
        const value = found;
        cursor = token.lastIndex;
        advance();
        return value;
    };
    const expect = (value) => {
        if (found?.toUpperCase() !== value) fail(`expected ${value}, got ${found ?? "end of file"}`);
        take();
    };
    const identifier = () => {
        if (!found || !/^(?:"[A-Za-z][A-Za-z0-9]*"|[A-Za-z][A-Za-z0-9]*)$/.test(found)) fail("expected an identifier");
        return take().replaceAll('"', "");
    };
    const value = () => {
        if (found?.startsWith("'")) return take().slice(1, -1).replaceAll("''", "'");
        if (found?.toUpperCase() === "NULL") {
            take();
            return null;
        }
        if (found && /^[+\-.\d]/.test(found)) {
            const number = Number(found);
            if (Number.isFinite(number) && (!Number.isInteger(number) || Number.isSafeInteger(number))) {
                take();
                return number;
            }
        }
        fail("expected a quoted string, safe number, or NULL");
    };
    const list = (element) => {
        expect("(");
        const entries = [element()];
        while (found === ",") {
            take();
            entries.push(element());
        }
        expect(")");
        return entries;
    };

    advance();
    const tables = new Map(allowedTables.map((table) => [table, []]));
    while (found) {
        expect("INSERT");
        expect("INTO");
        const table = identifier();
        if (!tables.has(table)) fail(`${table} inserts are outside this file's scope`);
        const keys = list(identifier);
        const definitions = columns[table];
        const required = Object.keys(definitions).filter((key) => definitions[key].required);
        if (new Set(keys).size !== keys.length || keys.some((key) => !Object.hasOwn(definitions, key))) {
            fail(`${table} has duplicate or unsupported columns: ${keys.join(", ")}`);
        }
        if (required.some((key) => !keys.includes(key))) fail(`${table} requires ${required.join(", ")}`);
        expect("VALUES");
        for (;;) {
            const values = list(() => ({offset: cursor, raw: found, literal: value()}));
            if (values.length !== keys.length) fail(`${table} has a different number of columns and values`);
            const row = Object.fromEntries(Object.keys(definitions).map((key) => [key, null]));
            keys.forEach((key, index) => {
                const {type, nullable, min} = definitions[key];
                const {offset, raw, literal} = values[index];
                const valid = literal === null ? nullable : {
                    text: typeof literal === "string",
                    integer: /^[+-]?\d+$/.test(raw) && Number.isSafeInteger(literal),
                    number: Number.isFinite(literal),
                }[type];
                if (!valid || (literal !== null && min !== undefined && literal < min)) {
                    const descriptions = {text: "a quoted string", integer: "an integer", number: "a number"};
                    const expected = min === 0 ? "a nonnegative integer" : descriptions[type];
                    fail(`${table}.${key} requires ${expected}${nullable ? " or NULL" : ""}`, offset);
                }
                row[key] = literal;
            });
            tables.get(table).push(row);
            if (found !== ",") break;
            take();
        }
        expect(";");
    }
    return tables;
}

function filesIn(group, seedDirectory) {
    const directory = join(seedDirectory, group);
    if (!existsSync(directory)) return [];
    return readdirSync(directory, {withFileTypes: true})
        .filter((entry) => entry.isFile() && entry.name.endsWith(".sql"))
        .map(({name}) => name)
        .sort();
}

function readPerson(group, name, slug, directory, legacyTeams) {
    const file = join(group, name);
    const allowed = ["Player", "HistoricalSeasonStat"];
    if (group === "prospects") allowed.push("DraftProspect");
    const tables = readLiteralInserts(file, allowed, directory);
    const [player] = tables.get("Player");
    if (tables.get("Player").length !== 1 || player.slug !== slug) {
        throw new Error(`${file}: expected exactly one Player row with slug '${slug}'`);
    }
    if (!player.name.trim()) throw new Error(`${file}: player name must not be blank`);
    const prospects = tables.get("DraftProspect");
    if (prospects && prospects.length !== 1) throw new Error(`${file}: expected exactly one DraftProspect row`);
    if (prospects && player.draftPickNumber !== null) {
        throw new Error(`${file}: Player.draftPickNumber must be NULL for prospects`);
    }
    if (prospects) {
        const {draftYear} = prospects[0];
        player.draftYear ??= draftYear;
        if (player.draftYear !== draftYear) throw new Error(`${file}: Player.draftYear differs from prospect class`);
        if (player.birthDate && Number(player.birthDate.slice(0, 4)) > draftYear - 19) {
            throw new Error(`${file}: prospect must turn 19 by the end of the draft year`);
        }
    }
    const stats = tables.get("HistoricalSeasonStat");
    const keys = new Set(stats.map((row) => JSON.stringify([row.seasonYear, row.teamCode])));
    if (stats.length !== keys.size) throw new Error(`${file}: duplicate historical season/team rows`);
    for (const {teamCode} of stats) {
        if (teamCode !== "TOT" && !legacyTeams.has(teamCode)) throw new Error(`${file}: invalid historical team ${teamCode}`);
    }
    const totals = historyTotals(stats, (valid, message) => {
        if (!valid) throw new Error(`${file}: ${message}`);
    });
    if (player.draftYear !== null && player.draftYear > totals[0]?.seasonYear) {
        throw new Error(`${file}: draft year follows first NBA season`);
    }
    if (player.yearsPro !== null && player.yearsPro < totals.length) {
        throw new Error(`${file}: yearsPro below seasons with appearances`);
    }
    if (player.draftYear !== null && player.yearsPro > totals.length + Math.max(0, historyYears[0] - player.draftYear)) {
        throw new Error(`${file}: yearsPro exceeds possible seasons with appearances`);
    }
    player.yearsPro ??= 0;
    return {file, slug, group, player, stats, totals, prospect: prospects?.[0]};
}

export function seedInputs(rosters, legacyTeams, expansionTeams, team, directory = seedDir) {
    const people = [];
    const seen = new Set();
    for (const group of personGroups) {
        for (const name of filesIn(group, directory)) {
            const slug = basename(name, ".sql");
            if (team && (group !== "players" || rosters.get(slug)?.team !== team)) continue;
            if (!slugPattern.test(slug) || seen.has(slug)) throw new Error(`${group}/${name}: invalid or duplicate player slug`);
            if (rosters.has(slug) !== (group === "players")) {
                throw new Error(`${group}/${name}: group does not match opening-rosters.tsv`);
            }
            seen.add(slug);
            people.push(readPerson(group, name, slug, directory, legacyTeams));
        }
    }
    const picks = [];
    for (const name of filesIn("draft-picks", directory)) {
        const original = basename(name, ".sql");
        if (team && original !== team) continue;
        const file = join("draft-picks", name);
        const expansion = expansionTeams.has(original);
        if (!expansion && !legacyTeams.has(original)) throw new Error(`${file}: unknown original team`);
        const assets = readLiteralInserts(file, ["DraftPick"], directory).get("DraftPick");
        if (assets.length === 0) throw new Error(`${file}: no draft picks`);
        const keys = new Set();
        for (const asset of assets) {
            const {draftYear, round, originalTeam, ownerTeam, originalPickNumber, status} = asset;
            if (originalTeam !== original) throw new Error(`${file}: originalTeam must be '${original}'`);
            if (!Number.isInteger(draftYear) || draftYear < 2026 || draftYear > 2031 || ![1, 2].includes(round)) {
                throw new Error(`${file}: expected a 2026–2031 first or second round pick`);
            }
            if (!["AVAILABLE", "UNRESOLVED", "FORFEITED"].includes(status)) {
                throw new Error(`${file}: invalid opening status ${status}`);
            }
            if (ownerTeam !== null && !legacyTeams.has(ownerTeam) && !expansionTeams.has(ownerTeam)) {
                throw new Error(`${file}: unknown owning team ${ownerTeam}`);
            }
            if (status === "FORFEITED" && ownerTeam !== null) throw new Error(`${file}: opening forfeitures cannot have owners`);
            if (expansion && (ownerTeam !== original || status !== "AVAILABLE")) {
                throw new Error(`${file}: expansion picks must open available and self-owned`);
            }
            if (draftYear === 2026 && !expansion) {
                if (!Number.isInteger(originalPickNumber) || originalPickNumber < 1 + 30 * (round - 1)
                    || originalPickNumber > 30 * round) {
                    throw new Error(`${file}: invalid published 2026 round ${round} pick number`);
                }
            } else if (originalPickNumber !== null) {
                throw new Error(`${file}: only legacy teams get published 2026 pick numbers`);
            }
            const key = `${draftYear}/${round}`;
            if (keys.has(key)) throw new Error(`${file}: duplicate draft pick ${key}`);
            keys.add(key);
        }
        picks.push({file, team: original, assets});
    }
    return {people, picks};
}
