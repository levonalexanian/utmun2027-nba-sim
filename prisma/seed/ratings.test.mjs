import assert from "node:assert/strict";
import test from "node:test";
import {historyTotals} from "./inputs.mjs";
import {playerRatings, salaryTier} from "./ratings.mjs";

test("opening salary changes tiers at the documented boundaries", () => {
    const salaries = [null, 0, 4_999_999, 5_000_000, 14_999_999, 15_000_000, 29_999_999, 30_000_000];
    assert.deepEqual(salaries.map(salaryTier), [1, 1, 1, 2, 2, 3, 3, 4]);
});

test("projected ratings use position, rank and draft pick fallback", () => {
    assert.deepEqual(playerRatings({position: "C"}, []), {
        basis: "PROJECTION", offense: 55, defense: 64, shooting: 44, playmaking: 47, rebounding: 66, durability: 70, overall: 56,
    });
    const ranked = {
        basis: "PROJECTION", offense: 70, defense: 79, shooting: 59, playmaking: 62, rebounding: 81, durability: 70, overall: 70,
    };
    assert.deepEqual(playerRatings({position: "C", draftPickNumber: 60}, [], 4), ranked);
    assert.deepEqual(playerRatings({position: "C", draftPickNumber: 4}, []), ranked);
});

const counts = {
    starts: 0, points: 0, rebounds: 0, offensiveRebounds: 0, defensiveRebounds: 0, assists: 0, steals: 0,
    blocks: 0, turnovers: 0, fouls: 0, fieldGoalsMade: 0, fieldGoalsAttempted: 0, threesMade: 0,
    threesAttempted: 0, freeThrowsMade: 0, freeThrowsAttempted: 0,
};

test("NBA ratings weight historical seasons, using TOT once and full weight for missing seasons", () => {
    const first = {...counts, teamCode: "BOS", seasonYear: 2023, games: 82, minutes: 820};
    const home = {...counts, teamCode: "BOS", seasonYear: 2025, games: 21, minutes: 420, points: 400, fieldGoalsMade: 200, fieldGoalsAttempted: 300};
    const away = {...home, teamCode: "LAL", games: 20, minutes: 400, points: 200, fieldGoalsMade: 100, fieldGoalsAttempted: 170};
    const total = {...home, teamCode: "TOT", games: 41, minutes: 820, points: 600, fieldGoalsMade: 300, fieldGoalsAttempted: 470};
    const seasons = historyTotals([home, first, total, away], (valid, message) => assert.ok(valid, message));
    assert.deepEqual(playerRatings({draftYear: 2022}, seasons), {
        basis: "NBA_STATS", offense: 68, defense: 50, shooting: 65, playmaking: 50, rebounding: 37, durability: 61, overall: 57,
    });
});

test("exact halves in the weighted overall score round up", () => {
    const total = {
        seasonYear: 2025, minutes: 1842, games: 68, points: 1128, steals: 48, blocks: 34, defensiveRebounds: 249,
        offensiveRebounds: 46, assists: 195, turnovers: 70, fieldGoalsAttempted: 779,
        threesAttempted: 294, threesMade: 65, fieldGoalsMade: 478, freeThrowsMade: 107, freeThrowsAttempted: 280,
    };
    assert.deepEqual(playerRatings({}, [total]), {
        basis: "NBA_STATS", offense: 74, defense: 70, shooting: 37, playmaking: 66, rebounding: 59, durability: 89, overall: 65,
    });
});

test("playmaking rounds a combined rate of exactly 69.5 up", () => {
    const season = {...counts, games: 5, seasonYear: 2025, minutes: 117, assists: 28, turnovers: 9};
    assert.equal(playerRatings({}, [season]).playmaking, 70);
});

test("projection bonuses step down every four ranks and stop at zero", () => {
    const baselines = {PG: [58,54,61,66,43], SG: [59,55,63,55,46], SF: [58,58,58,54,52],
        PF: [56,61,53,49,61], C: [55,64,44,47,66]};
    for (const [position, base] of Object.entries(baselines)) {
        for (const [rank, bonus] of [[4,15], [5,14], [60,1], [61,0], [64,0]]) {
            const {offense, defense, shooting, playmaking, rebounding} = playerRatings({position}, [], rank);
            assert.deepEqual([offense, defense, shooting, playmaking, rebounding], base.map((value) => value + bonus));
        }
    }
});
