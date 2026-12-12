import assert from "node:assert/strict";
import {execFileSync} from "node:child_process";
import {mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import test from "node:test";
import {checkProvenance} from "./provenance.mjs";
import {openingRosters, seedInputs} from "./inputs.mjs";

test("the full citation index matches regeneration and rejects stale references", (t) => {
    const index = readFileSync(new URL("sources.tsv", import.meta.url), "utf8");
    assert.equal(execFileSync(process.execPath, [join(import.meta.dirname, "provenance.mjs")], {encoding: "utf8"}), index);
    const rosters = openingRosters();
    const {people, picks} = seedInputs(rosters, new Set([...rosters.values()].map(({team}) => team)), new Set(["SEA", "LVJ"]));
    const directory = mkdtempSync(join(tmpdir(), "nba-sources-"));
    t.after(() => rmSync(directory, {recursive: true, force: true}));
    const file = "players/example.sql";
    mkdirSync(join(directory, "players"));
    writeFileSync(join(directory, file), "-- https://example.org/Name_(basketball)\n");
    writeFileSync(join(directory, "players/SOURCES.md"), "| Example | [Evidence](https://example.org/bio) |");
    const entry = `${file}\thttps://example.org/Name_(basketball) https://example.org/bio\n`;
    const shared = index.split("\n").slice(0, 5).join("\n") + "\n";
    const check = (text, mode = "full") => {
        writeFileSync(join(directory, "sources.tsv"), text);
        checkProvenance([{file}], [], (ok, message) => assert.ok(ok, message), mode, directory);
    };
    check(shared + entry);
    check(shared + entry + "players/other.sql\thttps://example.org/other\n", "partial");
    assert.throws(() => check(shared + entry.replace(" https", ",https")), /outdated/);
    assert.throws(() => check(shared + entry + "players/other.sql\thttps://example.org/other\n"), /orphaned/);
    for (const key of ["draft-rank/2026", "published-picks/2026"]) {
        const row = shared.split("\n").find((line) => line.startsWith(key));
        assert.throws(() => check(shared.replace(row, key + "\thttps://example.org/wrong") + entry), /outdated/);
        assert.throws(() => check(shared.replace(row + "\n", "") + entry), /missing/);
    }
    assert.throws(() => checkProvenance([{file: "free-agents/test.sql"}], [], (ok, message) => assert.ok(ok, message),
        "partial", directory), /Missing citations/);
    checkProvenance(people, picks, (ok, message) => assert.ok(ok, message), "full");
});
