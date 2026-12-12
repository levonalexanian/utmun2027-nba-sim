import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {mkdtempSync, mkdirSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import test from "node:test";
import {historyTotals, openingRosters, readLiteralInserts, seedInputs} from "./inputs.mjs";

function tempDirectory(t) {
    const dir = mkdtempSync(join(tmpdir(), "nba-seed-input-"));
    t.after(() => rmSync(dir, {recursive: true, force: true}));
    return dir;
}

test("restricted inserts handle doubled apostrophes, comments, column order and multiple rows", (t) => {
    const dir = tempDirectory(t);
    writeFileSync(join(dir, "seed.sql"), `
        -- Opening facts
        insert /* note */ into "Player" ("name", "position", "slug", "jerseyNumber")
        values ('De''Aaron Fox', 'PG', 'deaaron-fox', '00'), ('Test', 'C', 'test', NULL);
    `);
    const rows = readLiteralInserts("seed.sql", ["Player"], dir).get("Player");
    assert.deepEqual(rows.map(({slug, name, jerseyNumber, college, yearsPro}) => [slug, name, jerseyNumber, college, yearsPro]),
        [["deaaron-fox", "De'Aaron Fox", "00", null, null], ["test", "Test", null, null, null]]);
});

test("restricted inserts reject invalid grammar and literal types before SQLite can coerce them", (t) => {
    const dir = tempDirectory(t);
    const insert = "INSERT INTO Player (slug, name, position) VALUES ('test', 'Test', 'PG')";
    const cases = [
        [insert, /expected ;/],
        [`${insert}; dangling`, /expected INSERT/],
        [`${insert}; DELETE FROM Player;`, /expected INSERT/],
        [`${insert}; /* unclosed`, /expected a SQL keyword/],
        [insert.replace("slug, name", "slug, slug") + ";", /duplicate or unsupported columns/],
        [insert.replace("'Test'", "NULL") + ";", /Player.name requires a quoted string/],
        [insert.replace("position)", "position, jerseyNumber)").replace("'PG')", "'PG', 0)") + ";", /jerseyNumber requires a quoted string/],
    ];
    for (const value of ["NULL", "-1", "2.5", "'3'", "-1e-400", "52627152.999999999"]) {
        cases.push([insert.replace("position)", "position, yearsPro)").replace("'PG')", `'PG', ${value})`) + ";",
            /yearsPro requires a nonnegative integer/]);
    }
    writeFileSync(join(dir, "valid.sql"), historyInsert);
    assert.equal(readLiteralInserts("valid.sql", ["HistoricalSeasonStat"], dir).get("HistoricalSeasonStat")[0].per, 12);
    cases.push([historyInsert.replace("12);", "'invalid');"), /HistoricalSeasonStat.per requires a number/]);
    cases.push(["INSERT INTO Player (slug,name,position,nbaPlayerId) VALUES ('test','Test','C',\n '123'\n);",
        /bad.sql:2: Player.nbaPlayerId requires an integer/]);
    for (const [sql, expected] of cases) {
        writeFileSync(join(dir, "bad.sql"), sql);
        assert.throws(() => readLiteralInserts("bad.sql", ["Player", "HistoricalSeasonStat"], dir), expected);
    }
});

test("rotation slots require exactly three fields and a canonical decimal order", (t) => {
    const file = join(tempDirectory(t), "opening-rosters.tsv");
    const contents = readFileSync(new URL("opening-rosters.tsv", import.meta.url), "utf8");
    for (const invalid of ["+1", "1e1", "0xF", "01", "1\t"]) {
        writeFileSync(file, contents.replace(/\t1\r?\n/, `\t${invalid}\n`));
        assert.throws(() => openingRosters(file), /invalid or duplicate assignment/);
    }
    writeFileSync(file, contents.replace(/\r?\n$/, "\t\n"));
    assert.throws(() => openingRosters(file), /invalid or duplicate assignment/);
});

test("draft entrants cannot supply an NBA draft pick number", (t) => {
    const dir = tempDirectory(t);
    mkdirSync(join(dir, "prospects"));
    writeFileSync(join(dir, "prospects/test.sql"), `
        INSERT INTO Player (slug, name, position, draftPickNumber) VALUES ('test', 'Test', 'C', 1);
        INSERT INTO DraftProspect (draftYear, scoutingRank) VALUES (2026, 1);
    `);
    assert.throws(() => seedInputs(new Map(), new Set(), new Set(), undefined, dir),
        /prospects\/test.sql: Player.draftPickNumber must be NULL/);
});

test("historical totals reject a missing or incorrect aggregate and out-of-window years", () => {
    const row = {seasonYear: 2025, teamCode: "BOS", games: 2, minutes: 40};
    const split = {...row, teamCode: "LAL"};
    const total = {...row, teamCode: "TOT", games: 3, minutes: 80};
    const report = (valid, message) => assert.ok(valid, message);
    assert.throws(() => historyTotals([row, split], report), /needs one team row, or all team splits and a TOT row/);
    assert.throws(() => historyTotals([row, split, total], report), /TOT games differs/);
    assert.throws(() => historyTotals([{...row, seasonYear: 2020}], report), /outside the 2021–25 history window/);
});

const line = {
    teamCode: "BOS", seasonYear: 2025, games: 2, starts: 1, minutes: 30, points: 6, rebounds: 2,
    offensiveRebounds: 1, defensiveRebounds: 1, assists: 2, steals: 1, blocks: 1, turnovers: 1, fouls: 1,
    fieldGoalsMade: 2, fieldGoalsAttempted: 5, threesMade: 1, threesAttempted: 2,
    freeThrowsMade: 1, freeThrowsAttempted: 2, per: 12,
};
const historyInsert = `INSERT INTO HistoricalSeasonStat (${Object.keys(line).join(",")})
    VALUES ('BOS',${Object.values(line).slice(1).join(",")});`;

test("team workloads, aggregate rounding and shooting denominators are checked independently", () => {
    const totals = (...rows) => historyTotals(rows, (valid, message) => assert.ok(valid, message));
    for (const games of [83, 560]) assert.throws(() => totals({...line, games}), /82 games/);
    totals({...line, games: 1, minutes: 51});
    assert.throws(() => totals({...line, minutes: 9000}), /minutes/);
    const split = {...line, teamCode: "LAL", games: 82};
    const total = Object.fromEntries(Object.entries(line).map(([key, value]) => [key, value * 2]));
    Object.assign(total, {teamCode: "TOT", games: 84, minutes: 61, seasonYear: 2025});
    assert.equal(totals(line, split, total)[0].games, 84);
    assert.throws(() => totals(line, split, {...total, minutes: 62}), /TOT minutes/);
    const zero = {...line, points: 0, fieldGoalsMade: 0, fieldGoalsAttempted: 0, threesMade: 0,
        threesAttempted: 0, freeThrowsMade: 0, freeThrowsAttempted: 0, trueShootingPct: null, effectiveFieldGoalPct: null};
    totals(zero);
    for (const [field, value] of [["trueShootingPct", 6 / 11.76], ["effectiveFieldGoalPct", 0.5]]) {
        totals({...line, [field]: value + 0.0005});
        assert.throws(() => totals({...line, [field]: value + 0.00051}), new RegExp(field));
        assert.throws(() => totals({...zero, [field]: 0}), new RegExp(field));
    }
});

test("player inputs enforce UTF-8, usable names and slugs, experience and class eligibility", (t) => {
    const dir = tempDirectory(t);
    for (const pool of ["free-agents", "prospects"]) mkdirSync(join(dir, pool));
    const load = () => seedInputs(new Map(), new Set(["BOS"]), new Set(), undefined, dir).people[0].player;
    const file = join(dir, "free-agents/test.sql");
    const player = "INSERT INTO Player (slug,name,position) VALUES ('test','René','C');";
    writeFileSync(file, Buffer.from(player, "latin1"));
    assert.throws(load, /test.sql: invalid UTF-8/);
    writeFileSync(file, player.replace("René", "\t"));
    assert.throws(load, /blank/);
    for (const [field, value, expected] of [["yearsPro", 0, /yearsPro/], ["draftYear", 2026, /first NBA/],
        ["draftYear,yearsPro", "2024,2", /exceeds possible/]]) {
        writeFileSync(file, player.replace("position)", `position,${field})`).replace("'C')", `'C',${value})`) + historyInsert);
        assert.throws(load, expected);
    }
    writeFileSync(file, player + historyInsert);
    assert.equal(load().name, "René");
    assert.equal(load().yearsPro, 0);
    rmSync(file);
    const prospect = join(dir, "prospects/test.sql");
    const rank = "INSERT INTO DraftProspect (draftYear,scoutingRank) VALUES (2027,1);";
    writeFileSync(prospect, player + rank);
    assert.equal(load().draftYear, 2027);
    for (const [field, value, expected] of [["draftYear", "2026", /prospect class/], ["birthDate", "'2015-01-01'", /turn 19/]]) {
        writeFileSync(prospect, player.replace("position)", `position,${field})`).replace("'C')", `'C',${value})`) + rank);
        assert.throws(load, expected);
    }
    rmSync(prospect);
    for (const length of [80, 81]) {
        const slug = "a".repeat(length);
        const path = join(dir, "free-agents", slug + ".sql");
        writeFileSync(path, player.replace("test", slug));
        if (length === 80) assert.equal(load().slug, slug);
        else assert.throws(load, /invalid or duplicate player slug/);
        rmSync(path);
    }
});

test("expansion franchises retain all assets and opening forfeitures have no owner", (t) => {
    const dir = tempDirectory(t);
    mkdirSync(join(dir, "draft-picks"));
    for (const [origin, year, status, error] of [
        ["SEA",2026,"AVAILABLE",/self-owned/], ["SEA",2031,"AVAILABLE",/self-owned/],
        ["BOS",2027,"FORFEITED",/forfeitures/],
    ]) {
        const file = join(dir, "draft-picks", origin + ".sql");
        writeFileSync(file, `INSERT INTO DraftPick (draftYear,round,originalTeam,ownerTeam,originalPickNumber,status)
            VALUES (${year},1,'${origin}','BOS',NULL,'${status}');`);
        assert.throws(() => seedInputs(new Map(), new Set(["BOS"]), new Set(["SEA"]), undefined, dir), error);
        rmSync(file);
    }
});

test("opening membership matches the Character Guide independently of rotation order", () => {
    const guide = {
        ATL: "e67b9845ff25f4c2a51d1180252eadafe99c8782c8ee17db41f198dea7030191",
        BKN: "f70a75b674aeabeb28df034bba361e5f132d51797f3655a61977bd11fd8b7192",
        BOS: "de68ea658c0f272f6c3c3850dd1ab89fe4119bb2dc0dbff6bf5b96d13d0cd2fd",
        CHA: "4c31e4bb1ee32465f85e2be8e7e4d90595c0a98afc3bc3ee2039345053a48fab",
        CHI: "a325a8e758bcdb77c40a1a3e52383dd99bbcac5bd2973291630bf34f861c3658",
        CLE: "a4d4f252ffabfbbcd34af9cb3394ed6734da4005233bda93c07f58c476cd84c3",
        DAL: "c556da2c554f4a01c93620ebd6bae4667fdd0905f3e91bf62b4a140c238c667d",
        DEN: "76d39d3b31332e7a582f327623ffd4c1cfb6326c60d4adf41c96147aa0134c4e",
        DET: "ef03b68e81b9ffbf04bc3263c14ffd3d591a37f37d2a4ab542935360b2b9ac03",
        GSW: "15ab0f976003775c8b432f9641e725581574db87393b2e2e6075c9089417847d",
        HOU: "83204b3b5cf300959fb12987c907783c09aa6618aee467d26fd98faca4c2aed8",
        IND: "3fbf765d113accbba7c96fa5cb8e5da3e3847b6d4a40db11d9abe2cc569a4f9f",
        LAC: "e8b45bf5bffdf731e41261019f0fb1af92b80c47cb48c843f974e6b1175750cf",
        LAL: "808e886040c20044a2bf2bf90c360896aa2bf7738a5efc35b511ef19fc725c09",
        MEM: "c585e05168c9c4aec923ce1fc768d1104981f9b88dde2422921dc08542cc6b48",
        MIA: "9a9a241b5f1ce2e5321f7af79dafd7633bb00d01f9947b7d9edab1e440ad26f0",
        MIL: "dd7d4bfa157154d6c69fbc92a0b7db4e7462720a1dba92d37474a6095cb669c9",
        MIN: "a0e1e92a1d4300e6d28cbbfb8a66a5e4bc08fedcaca2141e233b97ce28c84b9c",
        NOP: "9717908197893e627a6a016893b009e7f55efdd275b6b01421997a7bed42f10d",
        NYK: "9051b6916c8f0ca910d309c903075f039b42259d0e69365f892de6c522d0eb4c",
        OKC: "99187ef2a615536d03d3d57503c0b263a3b6c109da73fccb9af7aa5227e84297",
        ORL: "82d17c2a3843591702f2bdb3eac2834332932c12fd4646cec384acbd094d9746",
        PHI: "e128c772aad6529f3d89fb08f09624c5a91b20317ff93df29bfcb58e683212b7",
        PHX: "94ffa819829937e61789fc6f14b9140332f803a9ec9572a133bad898394fb6b6",
        POR: "e6ab1e1483c5bf123267b0e702b9491ace0dc33eeddad199ab6e496c317c5d5c",
        SAC: "692687d3947f3f6ec4227a515541feb1e6d15f653692d1b5fca01a9c1144a88c",
        SAS: "28b3c6a279600378435668d9827df16d685504ad96726fb7944c4d378b8d1d54",
        TOR: "0e383100930a8d626361e7ff7d53d89066495d30faebc610423f07396104e5b6",
        UTA: "aea31f852e86db5bb384e2e60517f2ecda46a6cbfff36e677fc7be7d7f9998b2",
        WAS: "debf1ff55cb5b87689ce0c5b6c988a7bb5578b99b01a9be9f30f993f3fa6ac9c",
    };
    const roster = openingRosters();
    const digest = (team) => createHash("sha256").update([...roster].filter(([, row]) => row.team === team)
        .map(([slug]) => slug).sort().join("\n")).digest("hex");
    for (const [team, expected] of Object.entries(guide)) assert.equal(digest(team), expected, team);
    roster.get("tony-bradley").team = "BKN";
    roster.get("malachi-smith").team = "ATL";
    assert.notEqual(digest("ATL"), guide.ATL);
});
