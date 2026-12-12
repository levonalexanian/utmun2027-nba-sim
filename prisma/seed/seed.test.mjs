import assert from "node:assert/strict";
import {database} from "../test/fixture.mjs";
import test from "node:test";
import {checkSeed} from "./check.mjs";
import {openingRosters, seedInputs} from "./inputs.mjs";
import {applySeed, opening} from "./league.mjs";
import {spawnSync} from "node:child_process";
import {mkdtempSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const rosters = openingRosters();
const legacyTeams = new Set([...rosters.values()].map(({team}) => team));
const expansionTeams = new Set(["LVJ", "SEA"]);
const inputs = seedInputs(rosters, legacyTeams, expansionTeams);

function seed(db, records = inputs) {
    applySeed(db, records, rosters);
}

test("the committee starts with the expansion draft and two future offseasons", () => {
    assert.equal(opening.settings.currentYear, 2026);
    assert.deepEqual(opening.seasons.map(({startYear, phase}) => [startYear, phase]), [
        [2026, "EXPANSION_DRAFT"], [2027, "OFFSEASON"], [2028, "OFFSEASON"],
    ]);
});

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
    const changed = structuredClone(incomplete);
    changed.stats[0].fouls++;
    assert.throws(() => seed(db, {people: [other, changed], picks: []}), /differ from seed/);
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
        ["UPDATE Team SET gmName='Wrong GM' WHERE abbreviation='BOS'", /team identity/],
        [`UPDATE Team SET conference=CASE abbreviation WHEN 'BOS' THEN 'WEST' ELSE 'EAST' END,
            division=CASE abbreviation WHEN 'BOS' THEN 'PACIFIC' ELSE 'ATLANTIC' END WHERE abbreviation IN ('BOS','LAL')`, /team identity/],
        ["INSERT INTO FreeAgent (seasonId,playerId,status) SELECT 2,playerId,'WITHDRAWN' FROM FreeAgent", /future free-agent/],
        ["INSERT INTO FreeAgent (seasonId,playerId) VALUES (3,1)", /future free-agent/],
        ["INSERT INTO Game (seasonId,stage,day,homeTeamId,awayTeamId,seed) VALUES (1,'REGULAR_SEASON',1,1,2,1)", /no opening Game/],
        ["INSERT INTO Injury (playerId,seasonId,description,gamesOut,gamesRemaining) VALUES (1,1,'Out',3,3)", /no opening Injury/],
        ["INSERT INTO Trade (seasonId) VALUES (1)", /no opening Trade/],
        ["INSERT INTO LeagueTransaction (seasonId,kind,notes,simDay) VALUES (1,'ROSTER_EDIT','edited',0)", /no opening LeagueTransaction/],
        ["INSERT INTO PopularityLog (seasonId,previousValue,newValue,reason) VALUES (1,50,51,'changed')", /no opening PopularityLog/],
        [`INSERT INTO PlayoffSeries (seasonId,round,slot,higherSeedTeamId,lowerSeedTeamId)
            VALUES (1,'FINALS','FINALS',1,2)`, /no opening PlayoffSeries/],
        ["UPDATE DraftPick SET ownerTeamId=1 WHERE originalPickNumber=1", /published 2026/],
        ["UPDATE DraftProspect SET scoutingRank=99 WHERE draftYear=2026 AND scoutingRank=1", /pinned board/],
        ...["https://example.org", "No experience", "No experience https://"].map((reason) => [
            `UPDATE Player SET noHistoryReason='${reason}' WHERE id=(SELECT min(playerId) FROM DraftProspect)`, /sourced noHistoryReason/,
        ]),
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
        [`UPDATE HistoricalSeasonStat SET trueShootingPct=NULL WHERE (playerId,seasonYear,teamCode) =
            (SELECT playerId,seasonYear,teamCode FROM HistoricalSeasonStat WHERE trueShootingPct IS NOT NULL LIMIT 1)`,
            /loaded historical stats differ/],
        [`UPDATE DraftPick SET protectionNotes='stale' WHERE id=(SELECT min(id) FROM DraftPick WHERE protectionNotes IS NULL)`,
            /loaded opening picks differ/],
        ["UPDATE FreeAgent SET bidRound=2 WHERE id=1", /round 1 with no notes or bids/],
        ["UPDATE FreeAgent SET notes='stale' WHERE id=1", /round 1 with no notes or bids/],
        ["INSERT INTO FreeAgentAllowedTeam VALUES (1, 1)", /round 1 with no notes or bids/],
        ["INSERT INTO FreeAgentBid (freeAgentId,teamId,attempt,salaryCost) VALUES (1,1,1,1)", /round 1 with no notes or bids/],
    ];
    const max = opening.settings.rosterMax;
    try {
        opening.settings.rosterMax = 14;
        assert.throws(check, /Configured roster limits/);
    } finally {
        opening.settings.rosterMax = max;
    }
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

test("team checks scope people by manifest and membership and assets by original team", (t) => {
    const dir = mkdtempSync(join(tmpdir(), "nba-team-"));
    t.after(() => rmSync(dir, {recursive: true, force: true}));
    const path = join(dir, "league.db");
    const db = database(t, undefined, path);
    seed(db);
    const run = (team, mode = "partial") => spawnSync(process.execPath,
        ["--disable-warning=ExperimentalWarning", join(import.meta.dirname, "seed.mjs"), "check"],
        {encoding: "utf8", env: {...process.env, DB_PATH: path, SEED_CHECK_MODE: mode, TEAM: team}});
    assert.match(run("LAL").stdout, /15 player files and 1 draft-pick/);
    assert.match(run("SEA").stdout, /0 player files and 1 draft-pick/);
    assert.match(run("LAL", "full").stderr, /TEAM can only/);
    assert.match(run("ZZZ").stderr, /Unknown TEAM/);
    db.exec("UPDATE DraftPick SET ownerTeamId=1 WHERE originalPickNumber=54");
    assert.match(run("LAL").stderr, /loaded opening picks differ/);
    assert.equal(run("GSW").status, 0);
    db.exec(`UPDATE DraftPick SET ownerTeamId=(SELECT id FROM Team WHERE abbreviation='GSW') WHERE originalPickNumber=54;
        UPDATE Player SET name='Changed' WHERE slug='lebron-james'`);
    assert.match(run("LAL").stderr, /loaded bio differs/);
    assert.equal(run("BOS").status, 0);
    db.exec(`UPDATE RosterSpot SET teamId=1, rotationOrder=NULL WHERE playerId=(SELECT id FROM Player WHERE slug='lebron-james')`);
    assert.match(run("LAL").stderr, /expected current assignment/);
    assert.match(run("BOS").stderr, /no matching seed file/);
});
