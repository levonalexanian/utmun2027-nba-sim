import assert from "node:assert/strict";
import {readdirSync, readFileSync} from "node:fs";
import {DatabaseSync} from "node:sqlite";
import test from "node:test";
import {checkSeed} from "./check.mjs";
import {openingRosters, seedInputs} from "./inputs.mjs";
import {applySeed} from "./seed.mjs";

const migrations = readdirSync(new URL("../migrations/", import.meta.url), {withFileTypes: true})
    .filter((entry) => entry.isDirectory()).map(({name}) => name).sort();

function migrate(db) {
    for (const name of migrations) {
        db.exec(readFileSync(new URL(`../migrations/${name}/migration.sql`, import.meta.url), "utf8"));
    }
}

function database(t) {
    const db = new DatabaseSync(":memory:", {enableForeignKeyConstraints: false});
    t.after(() => db.close());
    migrate(db);
    db.exec("PRAGMA foreign_keys=ON");
    return db;
}

const rosters = openingRosters();
const legacyTeams = new Set([...rosters.values()].map(({team}) => team));
const expansionTeams = new Set(["LVJ", "SEA"]);
const inputs = seedInputs(rosters, legacyTeams, expansionTeams);

function seed(db, records = inputs) {
    db.exec("BEGIN IMMEDIATE");
    try {
        applySeed(db, records, rosters);
        db.exec("COMMIT");
    } catch (error) {
        db.exec("ROLLBACK");
        throw error;
    }
}

test("repeat seed loads preserve sequences and differing history is rejected atomically", (t) => {
    const db = database(t);
    const {people, picks} = inputs;
    const full = people.find(({totals}) => totals.length > 1);
    const incomplete = {
        ...full,
        totals: full.totals.slice(0, -1),
        stats: full.stats.filter(({seasonYear}) => seasonYear !== full.totals.at(-1).seasonYear),
    };
    const other = people.find(({slug}) => slug !== full.slug);
    const first = {
        people: [incomplete],
        picks: [{...picks[0], assets: picks[0].assets.slice(0, 1)}],
    };
    seed(db, first);
    const playerBefore = db.prepare('SELECT * FROM "Player"').get();
    const statsQuery = db.prepare('SELECT * FROM "HistoricalSeasonStat" ORDER BY "seasonYear", "teamCode"');
    const historyBefore = statsQuery.all();
    const ratingQuery = db.prepare('SELECT * FROM "PlayerRating"');
    const ratingBefore = ratingQuery.get();
    const sequence = db.prepare('SELECT * FROM sqlite_sequence ORDER BY "name"');
    const before = sequence.all();
    seed(db, first);
    assert.deepEqual(sequence.all(), before);

    assert.throws(() => seed(db, {people: [other, full], picks: []}), /differ from seed; rebuild the scratch DB/);
    assert.deepEqual(sequence.all(), before);
    assert.deepEqual(db.prepare('SELECT * FROM "Player"').all(), [playerBefore]);
    assert.deepEqual(statsQuery.all(), historyBefore);
    assert.deepEqual(ratingQuery.get(), ratingBefore);

    const incremental = {people: people.map((person) => person === full ? incomplete : person), picks};
    seed(db, incremental);
    assert.equal(db.prepare('SELECT count(*) AS n FROM "Player"').get().n, people.length);
    assert.equal(db.prepare('SELECT count(*) AS n FROM "DraftPick"').get().n,
        picks.reduce((count, {assets}) => count + assets.length, 0));
    assert.deepEqual(db.prepare('SELECT * FROM "Player" WHERE "id" = ?').get(playerBefore.id), playerBefore);
    const after = sequence.all();
    seed(db, incremental);
    assert.deepEqual(sequence.all(), after);
});

test("full seed check rejects independent changes to the opening state", (t) => {
    const db = database(t);
    seed(db);
    const check = () => checkSeed(db, inputs, rosters, legacyTeams, expansionTeams, "full");
    check();
    const cases = [
        ["UPDATE LeagueSettings SET rosterMin=0", /opening league settings/],
        ["UPDATE LeagueSettings SET rosterMax=16", /opening league settings/],
        ["UPDATE LeagueSettings SET popularity=0", /opening league settings/],
        ["UPDATE SimSeason SET seed=0 WHERE startYear=2028", /configured seeds/],
        ["UPDATE SimSeason SET salaryCap=50 WHERE startYear=2027", /salary rules/],
        ["UPDATE SimSeason SET maxIndividualSalary=5 WHERE startYear=2026", /salary rules/],
        ["DELETE FROM SeasonTeam WHERE seasonId=1 AND teamId=1", /season\/team assignment/],
        ...["conferenceSeed", "playoffSeed", "lotteryOrder", "lotteryWeight"].map((field) => [
            `UPDATE SeasonTeam SET ${field}=1 WHERE seasonId=1 AND teamId=1`, /no standings or lottery fields/,
        ]),
        ["INSERT INTO ExpansionProtection VALUES (1, 1, 1, 1)", /no opening expansion protections or picks/],
        ["INSERT INTO ExpansionPick (seasonId,pickNumber,fromTeamId,toTeamId,playerId) VALUES (1,1,1,2,1)",
            /no opening expansion protections or picks/],
        ["DELETE FROM TeamTactics", /default opening tactics/],
        ["UPDATE TeamTactics SET loadManagement=1", /default opening tactics/],
        ["DELETE FROM TeamStaff", /default opening staff roles/],
        ["UPDATE TeamStaff SET quality=6", /default opening staff roles/],
        ["UPDATE RosterSpot SET targetMinutes=20 WHERE playerId=1", /no target minutes/],
        ["UPDATE Player SET draftYear=2026, draftPickNumber=10 WHERE id=(SELECT min(playerId) FROM DraftProspect)",
            /expected matching ranked prospect/],
        ["UPDATE Player SET college='stale' WHERE id=(SELECT min(id) FROM Player WHERE college IS NULL)",
            /loaded bio differs/],
        [`UPDATE HistoricalSeasonStat SET trueShootingPct=0 WHERE (playerId,seasonYear,teamCode) =
            (SELECT playerId,seasonYear,teamCode FROM HistoricalSeasonStat WHERE trueShootingPct IS NULL LIMIT 1)`,
            /loaded historical stats differ/],
        [`UPDATE DraftPick SET protectionNotes='stale' WHERE id=(SELECT min(id) FROM DraftPick WHERE protectionNotes IS NULL)`,
            /loaded opening picks differ/],
        ["UPDATE FreeAgent SET bidRound=2 WHERE id=1", /round 1 with no notes or bids/],
        ["UPDATE FreeAgent SET notes='stale' WHERE id=1", /round 1 with no notes or bids/],
        ["INSERT INTO FreeAgentAllowedTeam VALUES (1, 1)", /round 1 with no notes or bids/],
        ["INSERT INTO FreeAgentBid (freeAgentId,teamId,attempt,salaryCost) VALUES (1,1,1,1)", /round 1 with no notes or bids/],
    ];
    for (const [sql, error] of cases) {
        db.exec("SAVEPOINT corrupt_opening");
        try {
            db.exec(sql);
            assert.throws(check, error, sql);
        } finally {
            db.exec("ROLLBACK TO corrupt_opening; RELEASE corrupt_opening");
        }
    }
});
