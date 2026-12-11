import {readFileSync, statSync} from "node:fs";
import {DatabaseSync} from "node:sqlite";
import {checkSeed} from "./check.mjs";
import {openingRosters, seedInputs} from "./inputs.mjs";
import {playerRatings, salaryTier} from "./ratings.mjs";

function insert(db, table, row, key) {
    const entries = Object.entries(row);
    const columns = entries.map(([column]) => `"${column}"`).join(", ");
    const params = entries.map(() => "?").join(", ");
    const conflict = key ? ` ON CONFLICT (${key}) DO NOTHING` : "";
    return db.prepare(`INSERT INTO "${table}" (${columns}) VALUES (${params})${conflict}`)
        .run(...entries.map(([, value]) => value));
}

function addPlayer(db, entry, teams, openingSeasonId, rosters) {
    const {player, group, slug, stats, prospect} = entry;
    const openingSalaryCost = salaryTier(player.salary2025Usd);
    const added = insert(db, "Player", {...player, openingSalaryCost}, '"slug"');
    const saved = db.prepare('SELECT * FROM "Player" WHERE "slug" = ?').get(slug);
    const playerId = saved.id;
    for (const row of stats) {
        const teamId = row.teamCode === "TOT" ? null : teams.get(row.teamCode);
        if (teamId === undefined) throw new Error(`unknown historical team ${row.teamCode}`);
        insert(db, "HistoricalSeasonStat", {...row, playerId, teamId}, '"playerId", "seasonYear", "teamCode"');
    }
    if (prospect) insert(db, "DraftProspect", {...prospect, playerId}, '"playerId"');

    const savedStats = db.prepare('SELECT * FROM "HistoricalSeasonStat" WHERE "playerId" = ?').all(playerId);
    const savedRank = db.prepare('SELECT "scoutingRank" FROM "DraftProspect" WHERE "playerId" = ?').get(playerId);
    const rating = playerRatings(saved, savedStats, savedRank?.scoutingRank);
    insert(db, "PlayerRating", {...rating, playerId}, '"playerId"');

    if (!added.changes) return;
    if (group === "players") {
        const {team, rotationOrder, isStarter} = rosters.get(slug);
        const spot = {playerId, teamId: teams.get(team), rotationOrder, isStarter};
        insert(db, "OpeningRosterSpot", spot);
        insert(db, "RosterSpot", spot);
        insert(db, "PlayerContract", {playerId, status: "ACTIVE", salaryCost: openingSalaryCost, startSeasonYear: 2026});
    } else if (group === "free-agents") {
        insert(db, "FreeAgent", {playerId, seasonId: openingSeasonId});
    }
}

function seed(db, inputs, rosters) {
    const teams = new Map(db.prepare('SELECT "abbreviation", "id" FROM "Team"').all()
        .map(({abbreviation, id}) => [abbreviation, id]));
    const openingSeasonId = db.prepare('SELECT "id" FROM "SimSeason" WHERE "startYear" = 2026').get().id;
    for (const entry of inputs.people) {
        try {
            addPlayer(db, entry, teams, openingSeasonId, rosters);
        } catch (error) {
            throw new Error(`${entry.file}: ${error.message}`, {cause: error});
        }
    }
    for (const {file, assets} of inputs.picks) {
        for (const {originalTeam, ownerTeam, ...row} of assets) {
            try {
                insert(db, "DraftPick", {
                    ...row,
                    originalTeamId: teams.get(originalTeam),
                    ownerTeamId: ownerTeam === null ? null : teams.get(ownerTeam),
                }, '"draftYear", "round", "originalTeamId"');
            } catch (error) {
                throw new Error(`${file}: ${row.draftYear} round ${row.round}: ${error.message}`, {cause: error});
            }
        }
    }
    const violation = db.prepare("PRAGMA foreign_key_check").get();
    if (violation) throw new Error(`Foreign key failure: ${JSON.stringify(violation)}`);
}

try {
    const command = process.argv[2];
    if (command !== "apply" && command !== "check") throw new Error("Expected apply or check");
    const path = process.env.DB_PATH;
    if (!path || !statSync(path, {throwIfNoEntry: false})?.isFile()) {
        throw new Error("DB_PATH must point to an existing migrated database");
    }
    const mode = command === "check" ? process.env.SEED_CHECK_MODE ?? "partial" : "partial";
    const team = command === "check" ? process.env.TEAM || undefined : undefined;
    if (!["partial", "full"].includes(mode)) throw new Error("SEED_CHECK_MODE must be partial or full");
    if (team && mode === "full") throw new Error("TEAM can only be used in partial mode");

    const rosters = openingRosters();
    const legacyTeams = new Set([...rosters.values()].map((assignment) => assignment.team));
    const expansionTeams = new Set(["LVJ", "SEA"]);
    if (team && !legacyTeams.has(team) && !expansionTeams.has(team)) throw new Error(`Unknown TEAM ${team}`);
    const inputs = seedInputs(rosters, legacyTeams, expansionTeams, team);
    const db = new DatabaseSync(path, {readOnly: command === "check", enableForeignKeyConstraints: true});
    try {
        db.exec("PRAGMA busy_timeout = 5000");
        if (command === "apply") {
            db.exec("BEGIN IMMEDIATE");
            db.exec(readFileSync(new URL("00_league.sql", import.meta.url), "utf8"));
            seed(db, inputs, rosters);
            db.exec("COMMIT");
            console.log(`Applied league data, ${inputs.people.length} player files and ${inputs.picks.length} draft-pick files.`);
        } else {
            db.exec("BEGIN");
            checkSeed(db, inputs, rosters, legacyTeams, expansionTeams, mode, team);
            db.exec("COMMIT");
        }
    } finally {
        db.close();
    }
} catch (error) {
    process.stderr.write(`${error.message}\n`);
    process.exitCode = 1;
}
