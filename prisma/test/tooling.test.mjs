import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {DatabaseSync} from "node:sqlite";
import test from "node:test";
import {fileURLToPath} from "node:url";

function fixture(t) {
    const dir = mkdtempSync(join(tmpdir(), "nba-cli-"));
    t.after(() => rmSync(dir, {recursive: true, force: true}));
    return join(dir, "league.db");
}

function run(script, path, ...args) {
    const file = fileURLToPath(new URL(`../${script}.mjs`, import.meta.url));
    const result = spawnSync(process.execPath, ["--disable-warning=ExperimentalWarning", file, ...args], {
        env: {...process.env, DB_PATH: path}, encoding: "utf8",
    });
    assert.ifError(result.error);
    return result;
}

test("constraint checker validates arguments and prints an actionable diff", (t) => {
    const path = fixture(t);
    const db = new DatabaseSync(path);
    const ddl = [
        'CREATE INDEX "filtered" ON "Probe" ("count") WHERE "count" > 0',
        'CREATE TABLE "Plain" (value TEXT)',
        'CREATE TABLE "Probe" ("count" INTEGER PRIMARY KEY CHECK /* positive */ ("count" > 0)) WITHOUT ROWID',
        'CREATE TABLE "WithCheck" (value INT CHECK /* positive */ (value > 0))',
        'CREATE TRIGGER log AFTER INSERT ON Probe BEGIN INSERT INTO Plain VALUES (NEW.count); END',
    ];
    for (const index of [1, 2, 3, 0, 4]) db.exec(ddl[index]);
    db.exec("CREATE TABLE _prisma_migrations (id INTEGER)");
    db.close();
    const badMode = run("check-constraints", path, "--pritn");
    assert.equal(badMode.status, 1);
    assert.match(badMode.stderr, /Usage:.*--print/);
    const extra = run("check-constraints", path, "--print", "extra");
    assert.equal(extra.status, 1);
    assert.match(extra.stderr, /Usage:/);
    assert.equal(extra.stdout, "");
    const noPath = run("check-constraints", "");
    assert.equal(noPath.status, 1);
    assert.match(noPath.stderr, /DB_PATH must point/);
    const diff = run("check-constraints", path);
    assert.equal(diff.status, 1);
    assert.match(diff.stderr, /^--- constraints.expected.sql\n\+\+\+ migrated SQLite schema\n/m);
    assert.match(diff.stderr, /^\+CREATE TABLE "Probe"/m);
    const printed = run("check-constraints", path, "--print");
    assert.equal(printed.status, 0);
    assert.equal(printed.stdout, ddl.join(";\n\n") + ";\n");
});

test("migration preflight catches populated legacy teams before schema deployment", (t) => {
    const path = fixture(t);
    assert.equal(run("migration-preflight", path).status, 0);
    const db = new DatabaseSync(path);
    try {
        db.exec('CREATE TABLE "Team" ("id" INTEGER PRIMARY KEY, "name" TEXT, "wins" INTEGER)');
        assert.equal(run("migration-preflight", path).status, 0);
        db.exec("INSERT INTO Team VALUES (1, 'Boston Celtics', 0)");
        const result = run("migration-preflight", path);
        assert.equal(result.status, 1);
        assert.match(result.stderr, /Character Guide.*make db-fresh/);
        db.exec('ALTER TABLE Team ADD COLUMN "abbreviation" TEXT');
        assert.equal(run("migration-preflight", path).status, 0);
    } finally {
        db.close();
    }
});
