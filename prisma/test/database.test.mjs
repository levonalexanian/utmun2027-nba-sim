import assert from "node:assert/strict";
import {database, migrate, migrations} from "./fixture.mjs";
import test from "node:test";
import {leagueSql} from "../seed/league.mjs";

const auditMigration = "20261211153000_league_office_audit";
const auditIndex = migrations.indexOf(auditMigration);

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

    addGame.run(1, 1, 3, 4);
    for (const [home, away] of [[2, 5], [5, 2]]) {
        assert.throws(() => addGame.run(1, 1, home, away), /team already has a game/);
        assert.throws(() => db.prepare("UPDATE Game SET day=1,homeTeamId=?,awayTeamId=? WHERE id=2")
            .run(home, away), /team already has a game/);
    }
    const anotherSeason = addGame.run(2, 1, 1, 2).lastInsertRowid;
    const addInjury = db.prepare(`
        INSERT INTO Injury (playerId, seasonId, gameId, description, gamesOut, gamesRemaining) VALUES (1, ?, 1, 'Test', 2, 1)
    `);
    assert.throws(() => addInjury.run(2), /same season/);
    addInjury.run(1);
    assert.throws(() => db.prepare("UPDATE Injury SET gameId=?").run(anotherSeason), /same season/);
    assert.equal(db.prepare("SELECT gameId FROM Injury").get().gameId, 1);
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
    for (const reason of [null, "  ", "\t\n", Buffer.from("Out")]) {
        assert.throws(() => box.run(0, reason, 0), /"dnpReason"/);
    }
    assert.throws(() => box.run(1, "Out", 0), /"dnpReason"/);
    box.run(0, "Injured", 0);
    for (const field of ["isStarter", "assists"]) {
        assert.throws(() => db.exec(`UPDATE BoxScoreLine SET ${field}=1`), /"dnpReason"/);
    }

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
    for (const value of [-0.001, 1.001]) {
        assert.throws(() => db.prepare("UPDATE HistoricalSeasonStat SET usagePct=?").run(value), /usagePct/);
    }
    db.exec("UPDATE HistoricalSeasonStat SET usagePct=0; UPDATE HistoricalSeasonStat SET usagePct=1");
    for (const field of ["trueShootingPct", "effectiveFieldGoalPct"]) {
        assert.throws(() => db.exec(`UPDATE HistoricalSeasonStat SET ${field}=0`), /CHECK/);
    }
    db.exec(`UPDATE HistoricalSeasonStat SET points=6,fieldGoalsMade=2,fieldGoalsAttempted=5,
        threesMade=1,threesAttempted=2,freeThrowsMade=1,freeThrowsAttempted=2,
        trueShootingPct=0.510,effectiveFieldGoalPct=0.500`);
    for (const change of ["teamCode='LAL'", "teamCode=X'424F53'", "trueShootingPct=99", "effectiveFieldGoalPct=1.5"]) {
        assert.throws(() => db.exec(`UPDATE HistoricalSeasonStat SET ${change}`), /constraint failed/);
    }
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

test("display text, profile URLs and draft fields match the committee rules", (t) => {
    const db = database(t);
    setupLeague(db);
    const slug = db.prepare("UPDATE Player SET slug=?");
    slug.run("a".repeat(80));
    for (const bad of ["a".repeat(81), "mike\0/x", Buffer.from("test")]) {
        assert.throws(() => slug.run(bad), /CHECK/);
    }
    for (const field of ["Player SET name", "Team SET gmName", "Team SET name"]) {
        assert.throws(() => db.prepare(`UPDATE ${field}=? WHERE id=1`).run("\t\n"), /CHECK/);
    }
    assert.throws(() => db.exec("UPDATE SimSeason SET lotteryRevealedCount=1"), /lotterySeed/);
    db.exec("UPDATE SimSeason SET lotterySeed=0, lotteryRevealedCount=16 WHERE startYear=2027");
    db.exec("INSERT INTO DraftPick (draftYear,round,originalTeamId,ownerTeamId) VALUES (2026,1,1,1)");
    const set = db.prepare("UPDATE DraftPick SET round=?, originalPickNumber=?, pickNumber=?");
    for (const row of [[1,1,1], [1,30,32], [2,31,33], [2,60,64], [2,null,null]]) set.run(...row);
    for (const row of [[1,31,1], [2,30,33], [1,1,33], [2,31,32], [2,61,64]]) {
        assert.throws(() => set.run(...row), /CHECK/);
    }
    assert.throws(() => db.exec("UPDATE DraftPick SET draftYear=2027,originalPickNumber=31"), /CHECK/);
});

test("expansion lock and completion compare milliseconds across legacy storage types", (t) => {
    const index = migrations.indexOf("20261212170000_opening_integrity");
    const db = database(t, migrations.slice(0, index));
    setupLeague(db);
    db.exec("UPDATE ExpansionDraft SET firstTeamId=1,protectionsLockedAt=1767225600000,completedAt='2025-12-01 00:00:00'");
    for (const time of ["2025-12-01 00:00:00", "unparseable"]) {
        db.prepare("UPDATE ExpansionDraft SET completedAt=?").run(time);
        assert.throws(() => migrate(db, migrations.slice(index)), /CHECK/);
        db.exec("ROLLBACK");
    }
    db.exec("UPDATE ExpansionDraft SET protectionsLockedAt='2026-01-01 00:00:00.123',completedAt=NULL");
    migrate(db, migrations.slice(index));
    assert.equal(db.prepare("SELECT protectionsLockedAt FROM ExpansionDraft").get().protectionsLockedAt, 1767225600123);
    assert.throws(() => db.exec("UPDATE ExpansionDraft SET completedAt='2027-01-01'"), /CHECK/);
    db.exec("UPDATE ExpansionDraft SET completedAt=1767225600124");
});

test("deferred parent insertion cannot leave mismatched injury and game seasons", (t) => {
    const db = database(t);
    setupLeague(db);
    for (const table of ["Injury", "Game"]) {
        db.exec("BEGIN; PRAGMA defer_foreign_keys=ON");
        db.prepare(schedule).run(4, 1, 1, 2);
        db.exec(`INSERT INTO Injury (playerId,seasonId,gameId,description,gamesOut,gamesRemaining) VALUES (1,4,1,'Test',2,1);
            UPDATE ${table} SET seasonId=1;
            INSERT INTO SimSeason (id,startYear,seed,phase,salaryCap,maxIndividualSalary) VALUES (4,2029,1,'OFFSEASON',45,4)`);
        assert.throws(() => db.exec("COMMIT"), /FOREIGN KEY/);
        db.exec("ROLLBACK");
    }
});

test("trade assets require two participants and a unique player or pick, expansion losses are unique", (t) => {
    const db = database(t);
    setupLeague(db);
    db.exec(`INSERT INTO Player (slug,name,position,openingSalaryCost) VALUES ('two','Two','C',1);
        INSERT INTO Trade (seasonId) VALUES (1);
        INSERT INTO TradeParticipant (tradeId,teamId,slot) VALUES (1,1,1),(1,2,2);
        INSERT INTO DraftPick (draftYear,round,originalTeamId,ownerTeamId) VALUES (2026,1,1,1)`);
    const add = db.prepare("INSERT INTO TradeAsset (tradeId,fromTeamId,toTeamId,playerId,draftPickId) VALUES (1,?,?,?,?)");
    for (const row of [[1,3,1,null], [3,2,1,null], [1,2,1,1], [1,2,null,null]]) {
        assert.throws(() => add.run(...row), /constraint failed/);
    }
    for (const row of [[1,2,1,null], [1,2,null,1]]) {
        add.run(...row);
        assert.throws(() => add.run(...row), /UNIQUE/);
    }
    const pick = db.prepare("INSERT INTO ExpansionPick (seasonId,pickNumber,fromTeamId,toTeamId,playerId) VALUES (1,?,1,?,?)");
    pick.run(1, 20, 1);
    assert.throws(() => pick.run(2, 24, 2), /UNIQUE/);
});
