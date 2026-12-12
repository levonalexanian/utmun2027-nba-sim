import assert from "node:assert/strict";
import test from "node:test";
import {readLiteralInserts} from "./inputs.mjs";

function player(slug) {
    return readLiteralInserts(`players/${slug}.sql`, ["Player", "HistoricalSeasonStat"]).get("Player")[0];
}

test("undrafted players retain their class without a pick number", () => {
    for (const [slug, year] of [
        ["dominick-barlow", 2022], ["garrett-temple", 2009], ["jamaree-bouyea", 2022],
        ["joe-ingles", 2009], ["justin-edwards", 2024],
    ]) {
        const {draftYear, draftPickNumber} = player(slug);
        assert.deepEqual([draftYear, draftPickNumber], [year, null], slug);
    }
});

test("player bios distinguish college from an intervening G League team", () => {
    for (const [slug, school, club] of [
        ["dayron-sharpe", "North Carolina", "North Carolina"],
        ["drake-powell", "North Carolina", "North Carolina"],
        ["demar-derozan", "Southern California", "Southern California"],
        ["jordan-mclaughlin", "Southern California", "Long Island Nets"],
        ["jordan-goodwin", "St. Louis", "Capital City Go-Go"],
        ["gui-santos", null, "Santa Cruz Warriors"],
    ]) {
        const {college, previousTeam} = player(slug);
        assert.deepEqual([college, previousTeam], [school, club], slug);
    }
});

test("opening bios follow the 2025–26 team guides and Utah box score", () => {
    assert.equal(player("jay-huff").birthDate, "1998-08-25");
    assert.equal(player("jaxson-hayes").weightLbs, 242);
    assert.equal(player("gui-santos").weightLbs, 218);
    assert.equal(player("hayden-gray").jerseyNumber, "33");
});

test("opening positions retain alternate roles for player searches", () => {
    for (const [slug, primary, secondary] of [
        ["draymond-green", "PF", "C"],
        ["duncan-robinson", "SF", "SG"],
        ["dylan-harper", "SG", "PG"],
        ["evan-mobley", "PF", "C"],
    ]) {
        const {position, secondaryPosition} = player(slug);
        assert.deepEqual([position, secondaryPosition], [primary, secondary], slug);
    }
});
