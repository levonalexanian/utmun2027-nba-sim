import assert from "node:assert/strict";
import test from "node:test";
import {openingRosters, seedInputs} from "./inputs.mjs";
import {playerRatings} from "./ratings.mjs";

const rosters = openingRosters();
const legacy = new Set([...rosters.values()].map(({team}) => team));
const {people, picks} = seedInputs(rosters, legacy, new Set(["SEA", "LVJ"]));
const bySlug = new Map(people.map((entry) => [entry.slug, entry]));

test("free agents count regular seasons with appearances, including years before the history window", () => {
    const careers = {
        "ben-simmons": 7, "christian-wood": 8, "dante-exum": 8, "daquan-jeffries": 6,
        "dario-saric": 9, "ej-liddell": 3, "georges-niang": 9, "james-wiseman": 5,
        "lonzo-ball": 7, "tristan-thompson": 13, "victor-oladipo": 10,
    };
    for (const [slug, seasons] of Object.entries(careers)) {
        assert.equal(bySlug.get(slug).player.yearsPro, seasons, slug);
    }
    for (const {slug, group, player, totals} of people) {
        if (group !== "free-agents") continue;
        assert.ok(player.previousTeam, slug);
        assert.ok(!player.college?.includes(", "), slug);
        if (player.draftYear === null) continue;
        const seasons = totals.filter(({games}) => games > 0).length;
        const earlier = Math.max(0, 2021 - player.draftYear);
        assert.ok(player.yearsPro >= seasons && player.yearsPro <= earlier + seasons, slug);
    }
});

test("undrafted call-ups use their last club and first eligible year for availability", () => {
    for (const [slug, year, college, club] of [
        ["tyler-burton", 2024, "Villanova", "Memphis Hustle"],
        ["olivier-sarr", 2021, "Kentucky", "Oklahoma City Blue"],
    ]) {
        const {player} = bySlug.get(slug);
        assert.deepEqual([player.draftYear, player.draftPickNumber, player.college, player.previousTeam],
            [year, null, college, club]);
    }
    const {player, totals} = bySlug.get("tyler-burton");
    const {durability, overall} = playerRatings(player, totals);
    assert.deepEqual([durability, overall], [40, 62]);
});

test("free agent salaries include waived guarantees and separate equal-value contracts", () => {
    const salaries = {
        "cam-thomas": 5_993_172 + 905_366,
        "dariq-whitehead": 3_262_560 + 131_970,
        "ej-liddell": 636_434 + 706_898,
        "garrison-mathews": 2 * 165_197 + 297_356,
        "james-wiseman": 1_000_000 + 153_330,
        "jeremiah-robinson-earl": 3 * 141_463 + 325_365,
        "kennedy-chandler": 2 * 117_730,
        "kobe-bufkin": 4_503_720 + 2 * 131_970 + 844_607,
        "mo-bamba": 194_771 + 2 * 177_064,
        "tyler-burton": 2 * 73_153,
    };
    for (const [slug, salary] of Object.entries(salaries)) {
        assert.equal(bySlug.get(slug).player.salary2025Usd, salary, slug);
    }
});
