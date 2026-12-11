import assert from "node:assert/strict";
import {readdirSync, readFileSync} from "node:fs";
import {DatabaseSync} from "node:sqlite";
import test from "node:test";
import {leagueSql} from "../seed/league.mjs";

const migrations = readdirSync(new URL("../migrations/", import.meta.url), {withFileTypes: true})
    .filter((entry) => entry.isDirectory()).map(({name}) => name).sort();
const auditMigration = "20261211153000_league_office_audit";
const auditIndex = migrations.indexOf(auditMigration);

function migrate(db, names) {
    for (const name of names) {
        db.exec(readFileSync(new URL(`../migrations/${name}/migration.sql`, import.meta.url), "utf8"));
    }
}

function database(t, names = migrations) {
    const db = new DatabaseSync(":memory:", {enableForeignKeyConstraints: false});
    t.after(() => db.close());
    migrate(db, names);
    db.exec("PRAGMA foreign_keys=ON");
    return db;
}

function setupLeague(db) {
    db.exec(leagueSql);
    db.exec(`
        INSERT INTO Player (id, slug, name, position, openingSalaryCost)
        VALUES (1, 'test', 'Test player', 'PG', 1);
        INSERT INTO FreeAgent (id, seasonId, playerId) VALUES (1,1,1);
    `);
}

const schedule = "INSERT INTO Game (seasonId,stage,day,homeTeamId,awayTeamId,seed) VALUES (?, 'REGULAR_SEASON', ?, ?, ?, 1)";

test("schema rejects invalid stats, contracts, injuries and team bookings", (t) => {
    const db = database(t);
    setupLeague(db);
    const addGame = db.prepare(schedule);
    addGame.run(1, 1, 1, 2);
    addGame.run(1, 2, 3, 1);
    assert.throws(() => addGame.run(1, 1, 2, 1), /team already has a game/);
    assert.throws(() => db.exec("UPDATE Game SET day=1 WHERE id=2"), /team already has a game/);

    const addInjury = db.prepare(`
        INSERT INTO Injury (playerId, seasonId, gameId, description, gamesOut, gamesRemaining) VALUES (1, ?, 1, 'Test', 2, 1)
    `);
    assert.throws(() => addInjury.run(2), /same season/);
    addInjury.run(1);
    assert.throws(() => db.exec("UPDATE Injury SET seasonId=2 WHERE id=1"), /same season/);
    assert.throws(() => db.exec("UPDATE Game SET seasonId=2 WHERE id=1"), /season must match/);
    db.exec("UPDATE SimSeason SET id=12 WHERE id=1");
    assert.equal(db.prepare("SELECT seasonId FROM Injury").get().seasonId, 12);
    assert.equal(db.prepare("SELECT seasonId FROM Game WHERE id=1").get().seasonId, 12);

    const box = db.prepare(`
        INSERT INTO BoxScoreLine (gameId, playerId, teamId, minutes, dnpReason, points, rebounds,
          offensiveRebounds, defensiveRebounds, assists, steals, blocks, turnovers, fouls, fieldGoalsMade,
          fieldGoalsAttempted, threesMade, threesAttempted, freeThrowsMade, freeThrowsAttempted, plusMinus)
        VALUES (1,1,1,?,?,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,?)
    `);
    assert.throws(() => box.run(20, null, "bad"), /typeof\("plusMinus"\)/);
    assert.throws(() => box.run(20, null, 0.5), /typeof\("plusMinus"\)/);
    assert.throws(() => box.run(Infinity, null, 1), /"minutes" < 1e999/);
    assert.throws(() => box.run(0, "Injured", 1), /"dnpReason"/);
    box.run(0, "Injured", 0);

    db.exec("DELETE FROM Game WHERE id=1");
    assert.equal(db.prepare("SELECT gameId FROM Injury").get().gameId, null);
    assert.equal(db.prepare("SELECT count(*) AS n FROM BoxScoreLine").get().n, 0);
    assert.throws(() => db.exec("INSERT INTO PlayerContract VALUES (1, 'EXPIRING', 1, 2026, NULL)"),
        /PlayerContract_expiring_end_year/);
    db.exec("INSERT INTO PlayerContract VALUES (1, 'EXPIRING', 1, 2026, 2027)");

    db.exec(`
        INSERT INTO HistoricalSeasonStat (playerId, seasonYear, teamCode, teamId, games, starts, minutes, points,
          rebounds, offensiveRebounds, defensiveRebounds, assists, steals, blocks, turnovers, fouls, fieldGoalsMade,
          fieldGoalsAttempted, threesMade, threesAttempted, freeThrowsMade, freeThrowsAttempted)
        VALUES (1,2025,'BOS',1,1,0,10,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
    `);
    for (const field of ["trueShootingPct", "effectiveFieldGoalPct", "usagePct", "per", "winShares", "boxPlusMinus", "vorp"]) {
        const update = db.prepare(`UPDATE HistoricalSeasonStat SET "${field}" = ?`);
        assert.throws(() => update.run("bad"), new RegExp(field));
        assert.throws(() => update.run(Infinity), new RegExp(field));
    }
    assert.throws(() => db.exec("UPDATE HistoricalSeasonStat SET trueShootingPct=-1"), /trueShootingPct/);
    assert.throws(() => db.exec("UPDATE HistoricalSeasonStat SET effectiveFieldGoalPct=2"), /effectiveFieldGoalPct/);
    db.exec("UPDATE HistoricalSeasonStat SET per=-1, winShares=-2, boxPlusMinus=-3, vorp=-4");
    assert.deepEqual(db.prepare("PRAGMA foreign_key_check").all(), []);
});

test("populated audit and bid round upgrades preserve bid, team and listing relationships", (t) => {
    const db = database(t, migrations.slice(0, auditIndex));
    setupLeague(db);
    db.exec(`
        INSERT INTO FreeAgentAllowedTeam VALUES (1,1);
        INSERT INTO FreeAgentBid (id,freeAgentId,teamId,attempt,salaryCost) VALUES (1,1,1,1,1);
        INSERT INTO LeagueTransaction (id,seasonId,kind,notes,simDay,freeAgentBidId)
        VALUES (1,1,'FREE_AGENT_LISTED','Recorded bid',0,1);
        INSERT INTO LeagueTransactionTeam VALUES (1,1);
    `);
    migrate(db, [auditMigration]);
    db.exec("UPDATE sqlite_sequence SET seq=99 WHERE name IN ('FreeAgent', 'FreeAgentBid')");
    migrate(db, migrations.slice(auditIndex + 1));
    assert.deepEqual({...db.prepare("SELECT kind,freeAgentBidId FROM LeagueTransaction").get()},
        {kind: "FREE_AGENT_BID", freeAgentBidId: 1});
    assert.deepEqual({...db.prepare("SELECT * FROM LeagueTransactionTeam").get()}, {transactionId: 1, teamId: 1});
    assert.deepEqual({...db.prepare("SELECT * FROM FreeAgentAllowedTeam").get()}, {freeAgentId: 1, teamId: 1});
    assert.deepEqual(db.prepare("PRAGMA foreign_key_check").all(), []);

    for (const invalid of [0, 1.5, "bad"]) {
        assert.throws(() => db.prepare("UPDATE FreeAgent SET bidRound=?").run(invalid), /"bidRound"/);
        assert.throws(() => db.prepare("UPDATE FreeAgentBid SET bidRound=?").run(invalid), /"bidRound"/);
    }
    db.exec("UPDATE FreeAgentBid SET status='APPROVED'");
    const approve = db.prepare("INSERT INTO FreeAgentBid (freeAgentId,teamId,attempt,salaryCost,bidRound,status) VALUES (1,2,1,1,?,'APPROVED')");
    assert.throws(() => approve.run(1), /UNIQUE constraint/);
    assert.equal(approve.run(2).lastInsertRowid, 100);
    assert.equal(db.prepare("INSERT INTO FreeAgent (seasonId,playerId) VALUES (2,1)").run().lastInsertRowid, 100);
});

test("upgrade rejects an existing cross-season injury before recording any changes", (t) => {
    const db = database(t, migrations.slice(0, auditIndex + 1));
    setupLeague(db);
    db.prepare(schedule).run(1, 1, 1, 2);
    db.exec("INSERT INTO Injury (playerId,seasonId,gameId,description,gamesOut,gamesRemaining) VALUES (1,2,1,'Test',2,1)");
    assert.throws(() => migrate(db, migrations.slice(auditIndex + 1)), /existing injuries must reference games in the same season/);
    db.exec("ROLLBACK");
    assert.deepEqual({...db.prepare("SELECT seasonId,gameId FROM Injury").get()}, {seasonId: 2, gameId: 1});
    assert.equal(db.prepare("SELECT name FROM sqlite_master WHERE name='Game_seasonId_stage_day_idx'").get(), undefined);
});
