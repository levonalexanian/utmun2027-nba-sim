import {existsSync} from "node:fs";
import {DatabaseSync} from "node:sqlite";

function preflight(path) {
    if (!path?.trim()) throw new Error("DB_PATH must identify the database to migrate");
    if (!existsSync(path)) return;
    const db = new DatabaseSync(path, {readOnly: true});
    try {
        const columns = db.prepare('PRAGMA table_info("Team")').all().map(({name}) => name);
        if (columns.join(",") !== "id,name,wins") return;
        const hasHistory = db.prepare(`
            SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = '_prisma_migrations'
        `).get();
        const leagueApplied = hasHistory && db.prepare(`
            SELECT 1 FROM "_prisma_migrations"
            WHERE "migration_name" = '20261211120154_league_schema'
                AND "finished_at" IS NOT NULL AND "rolled_back_at" IS NULL
        `).get();
        if (!leagueApplied && db.prepare('SELECT 1 FROM "Team" LIMIT 1').get()) {
            throw new Error("The league migration needs metadata for the legacy Team rows. Map the teams using the "
                + "Character Guide before upgrading, or rebuild a disposable database with make db-fresh.");
        }
    } finally {
        db.close();
    }
}

try {
    preflight(process.env.DB_PATH);
} catch (error) {
    console.error(error.message);
    process.exitCode = 1;
}
