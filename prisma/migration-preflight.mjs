import {existsSync, mkdtempSync, readFileSync, readdirSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {isAbsolute, join} from "node:path";
import {DatabaseSync} from "node:sqlite";

function rejectRows(db, query, problem) {
    const ids = db.prepare(query).all().map(({id}) => id);
    if (ids.length) throw new Error(`${problem} (IDs: ${ids.join(", ")}). See prisma/README.md before retrying.`);
}

function checkLegacy(db, applied) {
    if (!applied.has("20261211120154_league_schema")) {
        if (db.prepare("SELECT 1 FROM sqlite_schema WHERE type='table' AND name='Team' COLLATE NOCASE").get()
            && db.prepare("SELECT 1 FROM Team LIMIT 1").get()) {
            throw new Error("Back up and export legacy Team rows, migrate an empty placeholder, then import mapped "
                + "Character Guide data. For a disposable scratch DB use make db-fresh DB_PATH=/absolute/scratch/league.db.");
        }
        return;
    }
    if (!applied.has("20261211153000_league_office_audit")) {
        rejectRows(db, `
            SELECT id FROM LeagueTransaction WHERE isPublic=1 AND (
                (kind='TRADE_APPROVED' AND json_extract("after",'$.status') IN ('PENDING','REJECTED'))
                OR (kind='FREE_AGENT_LISTED' AND (freeAgentBidId IS NOT NULL OR json_extract("after",'$.status')='WITHDRAWN'))
                OR (kind='PHASE_CHANGE' AND json_type("after",'$.revealedGameIds')='array')
                OR (kind='SETTINGS_EDIT' AND json_extract("after",'$.action')='SNAPSHOT')
            )`, "Review public audit entries that must become private");
    }
    if (!applied.has("20261211160000_enforce_league_invariants")) {
        rejectRows(db, "SELECT playerId AS id FROM PlayerContract WHERE status='EXPIRING' AND endSeasonYear IS NULL",
            "Supply approved end years for expiring contracts");
        rejectRows(db, `SELECT i.id FROM Injury i LEFT JOIN Game g ON g.id=i.gameId
            WHERE i.gameId IS NOT NULL AND i.seasonId IS NOT g.seasonId`, "Correct injury game seasons");
    }
}

function rehearse(db, pending) {
    const dir = mkdtempSync(join(tmpdir(), "nba-migration-"));
    try {
        const copy = join(dir, "upgrade.db");
        db.prepare("VACUUM INTO ?").run(copy);
        const candidate = new DatabaseSync(copy, {enableForeignKeyConstraints: false});
        try {
            for (const name of pending) {
                const sql = readFileSync(new URL(`migrations/${name}/migration.sql`, import.meta.url), "utf8");
                candidate.exec(sql);
            }
            if (candidate.prepare("PRAGMA foreign_key_check").get()) throw new Error("Foreign key violation after upgrade");
            for (const {name, seq} of db.prepare("SELECT name,seq FROM sqlite_sequence").all()) {
                const next = candidate.prepare("SELECT seq FROM sqlite_sequence WHERE name=?").get(name);
                if ((next?.seq ?? 0) < seq) {
                    throw new Error(`Upgrade would reuse deleted ${name} IDs through ${seq}. See prisma/README.md.`);
                }
            }
        } finally {
            candidate.close();
        }
    } finally {
        rmSync(dir, {recursive: true, force: true});
    }
}

function preflight(path) {
    if (!path || !isAbsolute(path) || /[?#%]/.test(path)) throw new Error("Use an absolute DB_PATH without URL delimiters (?, #, %)");
    if (!existsSync(path)) return;
    const db = new DatabaseSync(path, {readOnly: true});
    try {
        const history = db.prepare("SELECT 1 FROM sqlite_schema WHERE type='table' AND name='_prisma_migrations'").get();
        const applied = new Set(history ? db.prepare(`
            SELECT migration_name FROM _prisma_migrations WHERE finished_at IS NOT NULL AND rolled_back_at IS NULL
        `).all().map(({migration_name}) => migration_name) : []);
        checkLegacy(db, applied);
        const pending = readdirSync(new URL("migrations/", import.meta.url), {withFileTypes: true})
            .filter((entry) => entry.isDirectory() && !applied.has(entry.name)).map(({name}) => name).sort();
        if (applied.size && pending.length) rehearse(db, pending);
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
