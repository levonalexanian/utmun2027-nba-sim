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
