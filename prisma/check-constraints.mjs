import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {DatabaseSync} from "node:sqlite";

const db = new DatabaseSync(process.env.DB_PATH, {readOnly: true});
try {
    const rows = db.prepare(`
        SELECT type, sql FROM sqlite_master
        WHERE sql IS NOT NULL ORDER BY type, name
    `).all();
    const actual = rows.filter(({type, sql}) => (
        (type === "table" && /\b(?:CHECK\s*\(|WITHOUT\s+ROWID\b)/i.test(sql))
        || (type === "index" && /\bWHERE\b/i.test(sql))
        || type === "trigger"
    )).map(({sql}) => `${sql};\n`).join("\n");
    if (process.argv[2] === "--print") {
        process.stdout.write(actual);
    } else {
        const expected = readFileSync(new URL("constraints.expected.sql", import.meta.url), "utf8");
        assert.equal(actual, expected, "SQLite hand-written constraints differ from constraints.expected.sql");
        console.log("SQLite constraints match.");
    }
} finally {
    db.close();
}
