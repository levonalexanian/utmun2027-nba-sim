import {statSync} from "node:fs";
import {DatabaseSync} from "node:sqlite";
import {checkSeed} from "./check.mjs";
import {openingRosters, seedInputs} from "./inputs.mjs";
import {applySeed} from "./league.mjs";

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
            applySeed(db, inputs, rosters);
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

try {
    main();
} catch (error) {
    process.stderr.write(`${error.message}\n`);
    process.exitCode = 1;
}
