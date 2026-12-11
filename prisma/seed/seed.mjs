import {statSync} from "node:fs";
import {DatabaseSync} from "node:sqlite";
import {pathToFileURL} from "node:url";
import {checkSeed} from "./check.mjs";
import {openingRosters, sameFacts, sameHistory, seedInputs} from "./inputs.mjs";
import {leagueSql, opening} from "./league.mjs";
import {playerRatings, salaryTier} from "./ratings.mjs";

function prepareInsert(db) {
    const statements = new Map();
    return (table, row) => {
        const columns = Object.keys(row).map((column) => `"${column}"`).join(", ");
        const key = `${table} (${columns})`;
        if (!statements.has(key)) {
            const params = Object.keys(row).map(() => "?").join(", ");
            statements.set(key, db.prepare(`INSERT INTO "${table}" (${columns}) VALUES (${params})`));
        }
        return statements.get(key).run(...Object.values(row));
    };
}

function addPlayers(db, insert, people, teams, openingSeasonId, rosters) {
    const findPlayer = db.prepare('SELECT * FROM "Player" WHERE "slug" = ?');
    const findStats = db.prepare('SELECT * FROM "HistoricalSeasonStat" WHERE "playerId" = ?');
    const findProspect = db.prepare('SELECT * FROM "DraftProspect" WHERE "playerId" = ?');
    const findRating = db.prepare('SELECT * FROM "PlayerRating" WHERE "playerId" = ?');
    for (const {file, player, group, slug, stats, totals, prospect} of people) {
        try {
            const openingSalaryCost = salaryTier(player.salary2025Usd);
            const bio = {...player, openingSalaryCost};
            const history = stats.map((row) => ({
                ...row,
                teamId: row.teamCode === "TOT" ? null : teams.get(row.teamCode),
            }));
            const rating = playerRatings(player, totals, prospect?.scoutingRank);
            const saved = findPlayer.get(slug);
            if (saved) {
                const savedProspect = findProspect.get(saved.id);
                const savedRating = findRating.get(saved.id);
                if (!sameFacts(saved, bio) || !sameHistory(findStats.all(saved.id), history)
                    || (prospect ? !savedProspect || !sameFacts(savedProspect, prospect) : savedProspect)
                    || !savedRating || !sameFacts(savedRating, rating)) {
                    throw new Error("Loaded bio, history, prospect or ratings differ from seed; rebuild the scratch DB");
                }
                continue;
            }

            const playerId = insert("Player", bio).lastInsertRowid;
            for (const row of history) insert("HistoricalSeasonStat", {...row, playerId});
            if (prospect) insert("DraftProspect", {...prospect, playerId});
            insert("PlayerRating", {...rating, playerId});

            if (group === "players") {
                const {team, rotationOrder, isStarter} = rosters.get(slug);
                const spot = {playerId, teamId: teams.get(team), rotationOrder, isStarter};
                insert("OpeningRosterSpot", spot);
                insert("RosterSpot", spot);
                insert("PlayerContract", {playerId, status: "ACTIVE", salaryCost: openingSalaryCost,
                    startSeasonYear: opening.settings.currentYear});
            } else if (group === "free-agents") {
                insert("FreeAgent", {playerId, seasonId: openingSeasonId});
            }
        } catch (error) {
            throw new Error(`${file}: ${error.message}`, {cause: error});
        }
    }
}

export function applySeed(db, {people, picks}, rosters) {
    const insert = prepareInsert(db);
    db.exec(leagueSql);
    const openingSeasonId = db.prepare('SELECT "id" FROM "SimSeason" WHERE "startYear" = ?').get(opening.settings.currentYear).id;
    const teams = new Map(db.prepare('SELECT "abbreviation", "id" FROM "Team"').all()
        .map(({abbreviation, id}) => [abbreviation, id]));
    addPlayers(db, insert, people, teams, openingSeasonId, rosters);
    const findPick = db.prepare('SELECT 1 FROM "DraftPick" WHERE "draftYear" = ? AND "round" = ? AND "originalTeamId" = ?');
    for (const {file, assets} of picks) {
        for (const {originalTeam, ownerTeam, ...row} of assets) {
            try {
                const originalTeamId = teams.get(originalTeam);
                if (findPick.get(row.draftYear, row.round, originalTeamId)) continue;
                insert("DraftPick", {
                    ...row, originalTeamId, ownerTeamId: ownerTeam === null ? null : teams.get(ownerTeam),
                });
            } catch (error) {
                throw new Error(`${file}: ${row.draftYear} round ${row.round}: ${error.message}`, {cause: error});
            }
        }
    }
    const violation = db.prepare("PRAGMA foreign_key_check").get();
    if (violation) throw new Error(`Foreign key failure: ${JSON.stringify(violation)}`);
}

function main() {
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
            applySeed(db, inputs, rosters);
            db.exec("COMMIT");
            console.log(`Processed opening league data, ${inputs.people.length} player files and ${inputs.picks.length} draft-pick files.`);
        } else {
            db.exec("BEGIN");
            checkSeed(db, inputs, rosters, legacyTeams, expansionTeams, mode, team);
            db.exec("COMMIT");
        }
    } finally {
        db.close();
    }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
    try {
        main();
    } catch (error) {
        process.stderr.write(`${error.message}\n`);
        process.exitCode = 1;
    }
}
