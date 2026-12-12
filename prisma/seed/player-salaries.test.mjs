import assert from "node:assert/strict";
import test from "node:test";
import {readLiteralInserts} from "./inputs.mjs";

function salary(slug) {
    return readLiteralInserts(`players/${slug}.sql`, ["Player", "HistoricalSeasonStat"]).get("Player")[0].salary2025Usd;
}

test("separate contracts count once each after waivers and buyouts", () => {
    assert.equal(salary("dalano-banton"), 141_463 + 141_463 + 28_293);
    assert.equal(salary("deandre-ayton"), 35_550_814 - 10_000_000 + 8_104_000);
    assert.equal(salary("haywood-highsmith"), 5_616_000 + 827_984);
    assert.equal(salary("jeremy-sochan"), 7_096_231 + 806_628);
    assert.equal(salary("jevon-carter"), 6_809_524 + 1_168_625);
});

test("two-way earnings stop the day before the standard contract begins", () => {
    for (const [slug, start, conversion, standard, guarantee] of [
        ["dalen-terry", "2026-02-10", "2026-04-10", 125_931, 5_399_118],
        ["daniss-jenkins", "2025-10-21", "2026-02-09", 3_809_524, 0],
        ["dominick-barlow", "2025-10-21", "2026-02-05", 3_415_000, 0],
        ["dylan-cardwell", "2025-10-21", "2026-02-05", 871_000, 0],
        ["jabari-walker", "2025-10-21", "2026-02-19", 724_598, 0],
        ["jahmir-young", "2025-10-21", "2026-04-11", 23_546, 0],
        ["jamal-cain", "2025-10-21", "2026-03-20", 328_120, 0],
        ["jamaree-bouyea", "2025-11-18", "2026-03-02", 574_210, 77_500],
        ["jamir-watkins", "2025-10-21", "2026-02-26", 1_131_970, 0],
        ["jordan-miller", "2025-10-21", "2026-02-18", 712_637, 0],
    ]) {
        const days = (Date.parse(conversion) - Date.parse(start)) / 86_400_000;
        assert.equal(salary(slug), guarantee + Math.round(636_435 * days / 174) + standard, slug);
    }
});
