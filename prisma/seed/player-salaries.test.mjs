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
