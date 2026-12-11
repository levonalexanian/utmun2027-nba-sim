import assert from "node:assert/strict";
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
        [["deaaron-fox", "De'Aaron Fox", "00", null, 0], ["test", "Test", null, null, 0]]);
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
    for (const value of ["NULL", "-1", "2.5", "'3'"]) {
        cases.push([insert.replace("position)", "position, yearsPro)").replace("'PG')", `'PG', ${value})`) + ";",
            /yearsPro requires a nonnegative integer/]);
    }
    const history = readFileSync(new URL("players/lebron-james.sql", import.meta.url), "utf8");
    cases.push([history.replace("26.2,", "'invalid',"), /HistoricalSeasonStat.per requires a number/]);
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
