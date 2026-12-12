import assert from "node:assert/strict";
import test from "node:test";
import {readLiteralInserts} from "./inputs.mjs";
import {playerRatings} from "./ratings.mjs";

function openingPlayer(slug) {
    const rows = readLiteralInserts(`players/${slug}.sql`, ["Player", "HistoricalSeasonStat"]);
    return {player: rows.get("Player")[0], stats: rows.get("HistoricalSeasonStat")};
}

test("Wallace's Clippers stint predates his first NBA appearance", () => {
    const {player, stats} = openingPlayer("keaton-wallace");
    assert.equal(player.previousTeam, "Ontario Clippers");
    assert.equal(player.yearsPro, 2);
    assert.deepEqual(stats.map((row) => row.seasonYear).sort(), [2024, 2025]);
});

test("undrafted players retain their draft class without a pick", () => {
    for (const [slug, year] of [
        ["kenrich-williams", 2018],
        ["keon-ellis", 2022],
        ["luguentz-dort", 2019],
        ["malachi-smith", 2023],
    ]) {
        const {player} = openingPlayer(slug);
        assert.equal(player.draftYear, year, slug);
        assert.equal(player.draftPickNumber, null, slug);
    }
});

test("Smith's durability includes both seasons before his NBA debut", () => {
    const {player, stats} = openingPlayer("malachi-smith");
    assert.equal(playerRatings(player, stats).durability, 40);
});

test("multi-team seasons retain independently rounded NBA totals and Basketball Reference splits", () => {
    for (const [slug, year, minutes] of [
        ["kelly-olynyk", 2023, {TOT: 1759, TOR: 740, UTA: 1019}],
        ["keon-ellis", 2025, {TOT: 1479, SAC: 758, CLE: 720}],
        ["kobe-brown", 2025, {TOT: 962, LAC: 295, IND: 668}],
        ["marvin-bagley-iii", 2024, {TOT: 265, WAS: 166, MEM: 99}],
        ["mason-plumlee", 2022, {TOT: 2053, CHA: 1597, LAC: 457}],
    ]) {
        const rows = openingPlayer(slug).stats.filter((row) => row.seasonYear === year);
        assert.deepEqual(Object.fromEntries(rows.map((row) => [row.teamCode, row.minutes])), minutes, slug);
    }
});

test("converted contracts include two-way earnings through the day before conversion", () => {
    for (const [slug, twoWay, standard] of [
        ["kobe-sanders", 398_686, 475_497],
        ["max-shulga", 530_362, 212_145],
        ["myron-gardner", 438_921, 395_029],
    ]) {
        assert.equal(openingPlayer(slug).player.salary2025Usd, twoWay + standard, slug);
    }
});
