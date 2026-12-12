import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {existsSync, mkdtempSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {database, migrate, migrations} from "./fixture.mjs";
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
    const db = database(t, migrations.slice(0, 1), path);
    assert.equal(run("migration-preflight", path).status, 0);
    db.exec("INSERT INTO Team VALUES (1, 'Boston Celtics', 0)");
    assert.match(run("migration-preflight", path).stderr, /Character Guide.*make db-fresh/);
    db.exec('ALTER TABLE Team ADD COLUMN "abbreviation" TEXT');
    history(db, 1);
    const league = migrations[1];
    assert.equal(run("migration-preflight", path).status, 1);
    db.prepare("INSERT INTO _prisma_migrations VALUES (?,NULL,NULL)").run(league);
    assert.equal(run("migration-preflight", path).status, 1);
    db.prepare("UPDATE _prisma_migrations SET finished_at=1,rolled_back_at=1 WHERE migration_name=?").run(league);
    assert.equal(run("migration-preflight", path).status, 1);
    db.exec("DELETE FROM Team");
    migrate(db, [league]);
    db.prepare("UPDATE _prisma_migrations SET rolled_back_at=NULL WHERE migration_name=?").run(league);
    db.exec("INSERT INTO Team (name,abbreviation,conference,division,gmName) VALUES ('Boston','BOS','EAST','ATLANTIC','GM')");
    assert.equal(run("migration-preflight", path).status, 0);
});

function history(db, count) {
    db.exec("CREATE TABLE _prisma_migrations (migration_name TEXT, finished_at INTEGER, rolled_back_at INTEGER)");
    for (const name of migrations.slice(0, count)) {
        db.prepare("INSERT INTO _prisma_migrations VALUES (?,1,NULL)").run(name);
    }
}

test("migration commands reject ambiguous database paths before opening SQLite", (t) => {
    const path = fixture(t);
    for (const bad of ["relative.db", path + "?mode=rwc", path + "#copy", path + "%20"]) {
        const result = run("migration-preflight", bad);
        assert.equal(result.status, 1);
        assert.match(result.stderr, /absolute DB_PATH/);
        const make = spawnSync("make", ["db-migrate", `DB_PATH=${bad}`], {
            cwd: join(import.meta.dirname, "../.."), encoding: "utf8", env: {...process.env, MAKEFLAGS: ""},
        });
        assert.notEqual(make.status, 0);
        assert.match(make.stderr, /absolute DB_PATH/);
        assert.equal(existsSync(path), false);
    }
});

test("upgrade preflight reports public legacy conversions, failing copies and lost counters without changing history", (t) => {
    const path = fixture(t);
    const index = migrations.indexOf("20261211153000_league_office_audit");
    const db = database(t, migrations.slice(0, index), path);
    history(db, index);
    db.exec(`INSERT INTO SimSeason (startYear,seed,phase,salaryCap,maxIndividualSalary) VALUES
            (2026,1,'OFFSEASON',45,4), (2027,2,'OFFSEASON',45,4);
        INSERT INTO Team (name,abbreviation,conference,division,gmName) VALUES
            ('Boston','BOS','EAST','ATLANTIC','GM'),('Toronto','TOR','EAST','ATLANTIC','Other');
        INSERT INTO Player (slug,name,position,openingSalaryCost) VALUES ('example','Example','C',1);
        INSERT INTO FreeAgent (seasonId,playerId) VALUES (1,1);
        INSERT INTO FreeAgentBid (freeAgentId,teamId,attempt,salaryCost) VALUES (1,1,1,1);
        INSERT INTO LeagueTransaction (seasonId,kind,notes,simDay,isPublic,"after",freeAgentBidId) VALUES
            (1,'TRADE_APPROVED','pending',0,1,'{"status":"PENDING"}',NULL),
            (1,'TRADE_APPROVED','reject',0,1,'{"status":"REJECTED"}',NULL),
            (1,'PHASE_CHANGE','reveal',0,1,'{"revealedGameIds":[]}',NULL),
            (1,'SETTINGS_EDIT','snapshot',0,1,'{"action":"SNAPSHOT"}',NULL),
            (1,'FREE_AGENT_LISTED','close',0,1,'{"status":"WITHDRAWN"}',NULL),
            (1,'FREE_AGENT_LISTED','bid',0,1,NULL,1),
            (1,'FREE_AGENT_LISTED','list',0,1,'{"status":"AVAILABLE"}',NULL)`);
    const runCheck = () => run("migration-preflight", path);
    assert.match(runCheck().stderr, /private.*1, 2, 3, 4, 5, 6\)/);
    db.exec("UPDATE LeagueTransaction SET isPublic=0 WHERE id<=6");
    db.exec("INSERT INTO PlayerContract VALUES (1,'EXPIRING',1,2026,NULL)");
    assert.match(runCheck().stderr, /end years.*1/);
    db.exec(`UPDATE PlayerContract SET endSeasonYear=2027;
        INSERT INTO Game (seasonId,stage,day,homeTeamId,awayTeamId,seed) VALUES (1,'REGULAR_SEASON',1,1,2,1);
        INSERT INTO Injury (playerId,seasonId,gameId,description,gamesOut,gamesRemaining) VALUES (1,2,1,'Out',2,1)`);
    assert.match(runCheck().stderr, /injury game seasons.*1/);
    db.exec("UPDATE Injury SET seasonId=1; UPDATE Player SET name=char(9)");
    assert.match(runCheck().stderr, /CHECK/);
    db.exec("UPDATE Player SET name='Example'");
    const valid = runCheck();
    assert.equal(valid.status, 0, valid.stderr);
    for (const name of ["FreeAgentBid", "LeagueTransaction"]) {
        db.prepare("UPDATE sqlite_sequence SET seq=99 WHERE name=?").run(name);
        assert.match(runCheck().stderr, new RegExp(name + " IDs through 99"));
        db.prepare("UPDATE sqlite_sequence SET seq=(SELECT max(id) FROM " + name + ") WHERE name=?").run(name);
    }
    assert.equal(db.prepare("SELECT count(*) AS n FROM _prisma_migrations").get().n, index);
    assert.ok(!db.prepare("PRAGMA table_info(FreeAgent)").all().some(({name}) => name === "bidRound"));
    migrate(db, migrations.slice(index));
    assert.deepEqual(db.prepare("SELECT isPublic FROM LeagueTransaction ORDER BY id").all().map(({isPublic}) => isPublic),
        [0,0,0,0,0,0,1]);
});
