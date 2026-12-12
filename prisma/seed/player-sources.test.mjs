import assert from "node:assert/strict";
import {execFileSync} from "node:child_process";
import {cpSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import test from "node:test";
import {pathToFileURL} from "node:url";

test("removing evidence from the contract review invalidates the player index", async (t) => {
    const dir = realpathSync(mkdtempSync(join(tmpdir(), "player-sources-")));
    t.after(() => rmSync(dir, {recursive: true, force: true}));
    cpSync(import.meta.dirname, dir, {recursive: true});
    const review = join(dir, "players/SOURCES.md");
    const index = join(dir, "sources.tsv");
    const generator = join(dir, "provenance.mjs");
    const source = "https://www.ldsport.com/jalen-green.html";
    const original = readFileSync(review, "utf8");
    assert.ok(original.includes(source));
    writeFileSync(review, original.replace(source, ""));

    const {checkProvenance} = await import(pathToFileURL(generator));
    const check = () => checkProvenance([{file: "players/jalen-green.sql"}], [], (ok, message) => {
        assert.ok(ok, message);
    });
    assert.throws(check, /outdated sources for players\/jalen-green\.sql/);
    writeFileSync(index, execFileSync(process.execPath, [generator]));
    check();
});
