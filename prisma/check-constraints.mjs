import {spawnSync} from "node:child_process";
import {fileURLToPath} from "node:url";
import {DatabaseSync} from "node:sqlite";

function main([mode, ...extra], path) {
    if (extra.length || (mode !== undefined && mode !== "--print")) {
        throw new Error("Usage: DB_PATH=/path/to/league.db node prisma/check-constraints.mjs [--print]");
    }
    if (!path?.trim()) throw new Error("DB_PATH must point to an existing migrated database");

    const db = new DatabaseSync(path, {readOnly: true});
    let actual;
    try {
        const rows = db.prepare(`
            SELECT type, sql FROM sqlite_master
            WHERE sql IS NOT NULL ORDER BY type, name
        `).all();
        actual = rows.filter(({type, sql}) => (
            (type === "table" && /\b(?:CHECK\s*\(|WITHOUT\s+ROWID\b)/i.test(sql))
            || (type === "index" && /\bWHERE\b/i.test(sql))
            || type === "trigger"
        )).map(({sql}) => `${sql};\n`).join("\n");
    } finally {
        db.close();
    }
    if (mode === "--print") {
        process.stdout.write(actual);
        return;
    }
    const expected = fileURLToPath(new URL("constraints.expected.sql", import.meta.url));
    const result = spawnSync("diff", ["-u", "--label", "constraints.expected.sql", "--label", "migrated SQLite schema",
        expected, "-"], {input: actual, encoding: "utf8"});
    if (result.error) throw result.error;
    if (result.status === 1) {
        process.stderr.write(result.stdout);
        process.exitCode = 1;
        return;
    }
    if (result.status !== 0) throw new Error(result.stderr.trim() || "Could not compare SQLite constraints");
    console.log("SQLite constraints match.");
}

try {
    main(process.argv.slice(2), process.env.DB_PATH);
} catch (error) {
    console.error(error.message);
    process.exitCode = 1;
}
