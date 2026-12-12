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
            SELECT sql FROM sqlite_schema
            WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*' AND name <> '_prisma_migrations'
                AND (type IN ('table', 'trigger') OR (type = 'index' AND (
                    name IN (SELECT name FROM pragma_index_list(tbl_name) WHERE partial)
                    OR EXISTS (SELECT 1 FROM pragma_index_xinfo(sqlite_schema.name) WHERE coll <> 'BINARY')
                )))
            ORDER BY type, name
        `).all();
        actual = rows.map(({sql}) => `${sql};\n`).join("\n");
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
