import {existsSync, readFileSync, readdirSync, statSync} from "node:fs";
import {join} from "node:path";
import {DatabaseSync} from "node:sqlite";
import {checkSeed} from "./check.mjs";

const seedDir = import.meta.dirname;
const groups = ["players", "draft-picks", "prospects", "free-agents"];

function seedFiles() {
    return ["00_league.sql", ...groups.flatMap((group) => {
        const directory = join(seedDir, group);
        if (!existsSync(directory)) return [];
        return readdirSync(directory, {withFileTypes: true})
            .filter((entry) => entry.isFile() && entry.name.endsWith(".sql"))
            .map((entry) => join(group, entry.name))
            .sort();
    })];
}

function applyFile(db, file) {
    let sql = readFileSync(join(seedDir, file), "utf8");
    let statements = 0;
    for (;;) {
        sql = sql.replace(/^(?:\s+|;|--[^\n]*|\/\*[\s\S]*?\*\/)*/, "");
        if (!sql) break;
        if (!/^(?:INSERT|WITH)\b/i.test(sql)) {
            throw new Error(`${file}: expected INSERT or WITH at statement ${statements + 1}`);
        }
        try {
            const statement = db.prepare(sql);
            statement.run();
            sql = sql.slice(statement.sourceSQL.length);
            statements++;
        } catch (error) {
            throw new Error(`${file}, statement ${statements + 1}: ${error.message}`);
        }
    }
    if (statements === 0) throw new Error(`${file}: no seed statements`);
}

function seed(db, files) {
    db.exec("BEGIN IMMEDIATE");
    for (const file of files) applyFile(db, file);
    const violation = db.prepare("PRAGMA foreign_key_check").get();
    if (violation) throw new Error(`Foreign key failure: ${JSON.stringify(violation)}`);
    db.exec("COMMIT");
}

try {
    const command = process.argv[2];
    if (command !== "apply" && command !== "check") throw new Error("Expected apply or check");
    const path = process.env.DB_PATH;
    if (!path || !statSync(path, {throwIfNoEntry: false})?.isFile()) {
        throw new Error("DB_PATH must point to an existing migrated database");
    }
    const files = seedFiles();
    const db = new DatabaseSync(path, {readOnly: command === "check", enableForeignKeyConstraints: true});
    try {
        db.exec("PRAGMA busy_timeout = 5000");
        if (command === "apply") {
            seed(db, files);
            process.stdout.write(`Applied ${files.length} seed files.\n`);
        } else {
            db.exec("BEGIN");
            checkSeed(db, files);
            db.exec("COMMIT");
        }
    } finally {
        db.close();
    }
} catch (error) {
    process.stderr.write(`${error.message}\n`);
    process.exitCode = 1;
}
