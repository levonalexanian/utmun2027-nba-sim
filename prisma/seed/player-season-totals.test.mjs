import assert from "node:assert/strict";
import test from "node:test";
import {readLiteralInserts} from "./inputs.mjs";

function season(slug, year, team) {
    const rows = readLiteralInserts(`players/${slug}.sql`, ["Player", "HistoricalSeasonStat"]);
    return rows.get("HistoricalSeasonStat").find(row => row.seasonYear === year && row.teamCode === team);
}

test("full-season minutes round once from NBA totals independently of team splits", () => {
    for (const [slug, year, team, minutes] of [
        ["draymond-green", 2022, "GSW", 2297.635],
        ["duncan-robinson", 2022, "MIA", 690.46],
        ["isaac-okoro", 2022, "CLE", 1652.5667],
        ["ivica-zubac", 2022, "LAC", 2169.41],
        ["joe-ingles", 2022, "MIL", 1043.4983],
        ["jordan-goodwin", 2022, "WAS", 1105.4233],
        ["deandre-ayton", 2023, "POR", 1783.4983],
        ["jabari-walker", 2023, "POR", 1700.5733],
        ["jordan-goodwin", 2023, "TOT", 1055.77],
        ["duncan-robinson", 2024, "MIA", 1785.595],
        ["dennis-schroder", 2025, "TOT", 1696.2983],
        ["ivica-zubac", 2025, "TOT", 1446.6983],
        ["julian-phillips", 2025, "TOT", 427.0167],
    ]) {
        assert.equal(season(slug, year, team).minutes, Math.round(minutes), `${slug} ${year} ${team}`);
    }
});

test("team minutes match Basketball Reference splits", () => {
    assert.equal(season("dru-smith", 2022, "BKN").minutes, 91);
    assert.equal(season("jonas-valanciunas", 2024, "WAS").minutes, 983);
});

test("effective field goal percentages round halfway values up to three decimals", () => {
    for (const [slug, year, team] of [
        ["jaylin-williams", 2025, "OKC"],
        ["jordan-mclaughlin", 2021, "MIN"],
        ["jordan-mclaughlin", 2024, "TOT"],
        ["josh-green", 2021, "DAL"],
        ["jusuf-nurkic", 2021, "POR"],
    ]) {
        const row = season(slug, year, team);
        const thousandths = (2 * row.fieldGoalsMade + row.threesMade) * 500 / row.fieldGoalsAttempted;
        assert.equal(row.effectiveFieldGoalPct, Math.round(thousandths) / 1000, `${slug} ${year} ${team}`);
    }
});
