import assert from "node:assert/strict";
import test from "node:test";
import {readLiteralInserts} from "./inputs.mjs";

function records(slug) {
    return readLiteralInserts(`players/${slug}.sql`, ["Player", "HistoricalSeasonStat"]);
}

function player(slug) {
    return records(slug).get("Player")[0];
}

test("opening bios distinguish college appearances from the last pre-NBA team", () => {
    const schools = {
        "naz-reid": "LSU", "neemias-queta": "Utah State", "sam-merrill": "Utah State",
        "tari-eason": "LSU", "thomas-sorber": "Georgetown", "trendon-watford": "LSU",
    };
    for (const [slug, college] of Object.entries(schools)) {
        assert.equal(player(slug).college, college, slug);
        assert.equal(player(slug).previousTeam, college, slug);
    }
    const teams = {
        "gary-payton-ii": "Rio Grande Valley Vipers",
        "haywood-highsmith": "Delaware Blue Coats",
        "jamaree-bouyea": "Sioux Falls Skyforce",
        "javonte-green": "Ratiopharm Ulm",
        "micah-potter": "Sioux Falls Skyforce",
        "mouhamadou-gueye": "Raptors 905",
        "naeqwan-tomlin": "Cleveland Charge",
        "nikola-vucevic": "Budućnost VOLI",
        "pat-spencer": "Santa Cruz Warriors",
        "pete-nance": "Cleveland Charge",
        "quenton-jackson": "Capital City Go-Go",
        "royce-oneale": "Gran Canaria",
        "seth-curry": "Santa Cruz Warriors",
        "shaedon-sharpe": "Dream City Christian Academy",
        "tolu-smith": "Motor City Cruise",
    };
    for (const [slug, previousTeam] of Object.entries(teams)) {
        assert.equal(player(slug).previousTeam, previousTeam, slug);
    }
    assert.equal(player("nikola-vucevic").college, "USC");
    assert.equal(player("royce-oneale").college, "Baylor");
    assert.equal(player("shaedon-sharpe").college, null);
    assert.equal(player("pat-spencer").college, "Northwestern");
});

test("known undrafted classes carry a year without a pick", () => {
    const classes = {
        "naeqwan-tomlin": 2024, "naz-reid": 2019, "pat-spencer": 2020,
        "pete-nance": 2023, "quenton-jackson": 2022, "sam-hauser": 2021,
        "seth-curry": 2013, "spencer-jones": 2024, "tolu-smith": 2024,
    };
    for (const [slug, year] of Object.entries(classes)) {
        const {draftYear, draftPickNumber} = player(slug);
        assert.equal(draftYear, year, slug);
        assert.equal(draftPickNumber, null, slug);
    }
});

test("Ronald Holland II's Detroit minutes use the NBA season total rounded once", () => {
    const stats = records("ron-holland").get("HistoricalSeasonStat");
    const season = stats.find((row) => row.seasonYear === 2025 && row.teamCode === "DET");
    assert.equal(season.minutes, Math.round(1550.4483333333333));
});

test("two-way earnings stop the day before the standard contract starts", () => {
    const conversions = {
        "bryce-mcgowens": [122, 710_927],
        "jd-davison": [168, 82_030],
        "naeqwan-tomlin": [113, 718_150],
        "olivier-maxence-prosper": [134, 527_879, 1_002_360],
        "pat-spencer": [109, 857_804],
        "pete-nance": [153, 600_000],
        "quenton-jackson": [130, 601_553],
        "ron-harper-jr": [165, 123_045],
        "ryan-nembhard": [130, 321_875],
        "sidy-cissoko": [122, 686_243],
        "spencer-jones": [121, 623_967],
        "tolu-smith": [168, 70_638],
        "tristan-vukcevic": [123, 2_857_143],
    };
    for (const [slug, [days, base, otherPay = 0]] of Object.entries(conversions)) {
        assert.equal(player(slug).salary2025Usd, Math.round(636_435 * days / 174) + base + otherPay, slug);
    }
});

test("opening bios match the official roster corrections", () => {
    assert.equal(player("jamal-shead").birthDate, "2002-07-24");
    assert.equal(player("dangelo-russell").jerseyNumber, null);
});

test("season base pay counts separate contracts once and accounts for buyouts", () => {
    const salaries = {
        "blake-wesley": 4_726_328 - 1_378_870 + 2_378_870,
        "damian-lillard": 21_311_053 + 14_104_000,
        "jalen-green": 33_333_333,
        "jordan-clarkson": 14_285_714 - 3_634_153 + 3_634_153,
        "mike-conley": 10_774_038 - 857_804 + 1_148_727,
        "nick-smith-jr": 2_710_680 + 649_632,
        "pat-connaughton": 9_423_869 + 1_315_814,
        "tony-bradley": 1_335_225 + 2 * 177_064 + 123_945,
        "tyus-jones": 7_000_000 + 814_552,
    };
    for (const [slug, salary] of Object.entries(salaries)) {
        assert.equal(player(slug).salary2025Usd, salary, slug);
    }
});
