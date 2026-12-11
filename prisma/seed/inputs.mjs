import {existsSync, readFileSync, readdirSync} from "node:fs";
import {basename, join} from "node:path";

const seedDir = import.meta.dirname;
const slugPattern = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
const teamPattern = /^[A-Z]{3}$/;
const personGroups = ["players", "prospects", "free-agents"];

export const countingStats = [
    "games", "starts", "points", "rebounds", "offensiveRebounds", "defensiveRebounds",
    "assists", "steals", "blocks", "turnovers", "fouls", "fieldGoalsMade",
    "fieldGoalsAttempted", "threesMade", "threesAttempted", "freeThrowsMade", "freeThrowsAttempted",
];

const columns = {
    Player: {
        required: ["slug", "name", "position"],
        optional: [
            "nbaPlayerId", "secondaryPosition", "heightInches", "weightLbs", "birthDate", "country",
            "college", "previousTeam", "draftYear", "draftPickNumber", "yearsPro",
            "jerseyNumber", "salary2025Usd", "noHistoryReason",
        ],
    },
    HistoricalSeasonStat: {
        required: ["teamCode", "seasonYear", "minutes", ...countingStats],
        optional: ["trueShootingPct", "effectiveFieldGoalPct", "usagePct", "per", "winShares", "boxPlusMinus", "vorp"],
    },
    DraftProspect: {required: ["draftYear", "scoutingRank"], optional: ["scoutingNotes"]},
    DraftPick: {
        required: ["draftYear", "round", "originalTeam", "ownerTeam", "originalPickNumber", "status"],
        optional: ["protectionNotes"],
    },
};

export function openingRosters() {
    const [header, ...lines] = readFileSync(join(seedDir, "opening-rosters.tsv"), "utf8").trimEnd().split(/\r?\n/);
    const expected = new Map();
    const rotations = new Map();
    if (header !== "team\tslug\trotationOrder") throw new Error("Invalid opening-rosters.tsv header");
    for (const line of lines) {
        const [team, slug, order, ...extra] = line.split("\t");
        const rotationOrder = Number(order);
        if (!teamPattern.test(team) || !slugPattern.test(slug) || expected.has(slug) || extra.length
            || !Number.isInteger(rotationOrder) || rotationOrder < 1 || rotationOrder > 15) {
            throw new Error(`opening-rosters.tsv: invalid or duplicate assignment: ${line}`);
        }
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

function literals(file, allowedTables) {
    const input = readFileSync(join(seedDir, file), "utf8");
    const gap = /(?:\s+|--[^\n]*|\/\*[\s\S]*?\*\/)+/y;
    const token = /'(?:''|[^'])*'|"[A-Za-z][A-Za-z0-9]*"|[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?|[A-Za-z][A-Za-z0-9]*|[(),;]/y;
    let cursor = 0;
    let found;
    const fail = (message) => {
        const line = input.slice(0, cursor).split("\n").length;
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
        const {required, optional} = columns[table];
        const allowed = new Set([...required, ...optional]);
        if (new Set(keys).size !== keys.length || keys.some((key) => !allowed.has(key))) {
            fail(`${table} has duplicate or unsupported columns: ${keys.join(", ")}`);
        }
        if (required.some((key) => !keys.includes(key))) fail(`${table} requires ${required.join(", ")}`);
        expect("VALUES");
        for (;;) {
            const values = list(value);
            if (values.length !== keys.length) fail(`${table} has a different number of columns and values`);
            tables.get(table).push(Object.fromEntries(keys.map((key, index) => [key, values[index]])));
            if (found !== ",") break;
            take();
        }
        expect(";");
    }
    return tables;
}

function filesIn(group) {
    const directory = join(seedDir, group);
    if (!existsSync(directory)) return [];
    return readdirSync(directory, {withFileTypes: true})
        .filter((entry) => entry.isFile() && entry.name.endsWith(".sql"))
        .map(({name}) => name)
        .sort();
}

function readPerson(group, name, slug) {
    const file = join(group, name);
    const allowed = ["Player", "HistoricalSeasonStat"];
    if (group === "prospects") allowed.push("DraftProspect");
    const tables = literals(file, allowed);
    const [player] = tables.get("Player");
    if (tables.get("Player").length !== 1 || player.slug !== slug) {
        throw new Error(`${file}: expected exactly one Player row with slug '${slug}'`);
    }
    const prospects = tables.get("DraftProspect");
    if (prospects && prospects.length !== 1) throw new Error(`${file}: expected exactly one DraftProspect row`);
    const stats = tables.get("HistoricalSeasonStat");
    const keys = new Set(stats.map((row) => JSON.stringify([row.seasonYear, row.teamCode])));
    if (stats.length !== keys.size) throw new Error(`${file}: duplicate historical season/team rows`);
    return {file, slug, group, player, stats, prospect: prospects?.[0]};
}

export function seedInputs(rosters, legacyTeams, expansionTeams, team) {
    const people = [];
    const seen = new Set();
    for (const group of personGroups) {
        for (const name of filesIn(group)) {
            const slug = basename(name, ".sql");
            if (team && (group !== "players" || rosters.get(slug)?.team !== team)) continue;
            if (!slugPattern.test(slug) || seen.has(slug)) throw new Error(`${group}/${name}: invalid or duplicate player slug`);
            if (rosters.has(slug) !== (group === "players")) {
                throw new Error(`${group}/${name}: group does not match opening-rosters.tsv`);
            }
            seen.add(slug);
            people.push(readPerson(group, name, slug));
        }
    }
    const picks = [];
    for (const name of filesIn("draft-picks")) {
        const original = basename(name, ".sql");
        if (team && original !== team) continue;
        const file = join("draft-picks", name);
        const expansion = expansionTeams.has(original);
        if (!expansion && !legacyTeams.has(original)) throw new Error(`${file}: unknown original team`);
        const assets = literals(file, ["DraftPick"]).get("DraftPick");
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
