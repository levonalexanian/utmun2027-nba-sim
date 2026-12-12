import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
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

function rows(file) {
    return readFileSync(new URL(file, import.meta.url), "utf8").trimEnd().split(/\r?\n/).slice(1)
        .map((line) => line.split("\t"));
}

const assets = picks.flatMap(({assets}) => assets);
const byPick = new Map(assets.map((pick) => [`${pick.draftYear} ${pick.originalTeam} round ${pick.round}`, pick]));

test("the 2026 assets match the published order plus four unnumbered expansion picks", () => {
    const opening = assets.filter(({draftYear}) => draftYear === 2026);
    const published = rows("draft-picks/published-2026.tsv");
    assert.equal(published.length, 60);
    assert.deepEqual(opening.filter(({originalTeam}) => legacy.has(originalTeam))
        .sort((a, b) => a.originalPickNumber - b.originalPickNumber)
        .map((p) => [String(p.originalPickNumber), String(p.round), p.originalTeam, p.ownerTeam]), published);
    for (const team of ["LVJ", "SEA"]) {
        for (const round of [1, 2]) {
            const pick = byPick.get(`2026 ${team} round ${round}`);
            assert.deepEqual([pick.originalPickNumber, pick.ownerTeam, pick.status], [null, team, "AVAILABLE"]);
        }
    }
});

test("fixed transfers match the Character Guide in all five future drafts", () => {
    const transfers = [
        [2027, 1, "ATL-SAS NYK-BKN PHX-HOU"],
        [2027, 2, "CHI-DAL CLE-CHI DEN-UTA LAC-UTA MEM-HOU MIN-POR UTA-IND WAS-NYK"],
        [2028, 1, "LAC-PHI ORL-POR"],
        [2028, 2, "ATL-BKN CLE-UTA DAL-LAC GSW-PHI MEM-BKN MIL-PHI MIN-SAS NOP-SAS OKC-PHI ORL-CHA SAC-POR UTA-OKC"],
        [2029, 1, "IND-LAC LAL-DAL NYK-BKN"],
        [2029, 2, "BOS-OKC CLE-ATL DAL-BKN GSW-BKN HOU-DAL LAC-SAS LAL-MEM MEM-BKN NOP-SAS POR-MEM SAC-HOU"],
        [2030, 1, "ORL-MEM"],
        [2030, 2, "BOS-BKN CLE-SAS DAL-BKN DEN-OKC HOU-OKC LAL-BKN MIA-OKC MIL-ORL MIN-DET NYK-ATL PHI-DAL SAC-SAS WAS-PHI"],
        [2031, 1, "MIN-SAC NYK-BKN PHX-MEM"],
        [2031, 2, "DAL-DET DEN-CHI LAL-BKN MIL-CHA NYK-CHI PHX-CHA SAC-SAS TOR-NOP"],
    ];
    for (const [year, round, expected] of transfers) {
        const fixed = assets.filter((p) => p.draftYear === year && p.round === round
            && p.status === "AVAILABLE" && p.originalTeam !== p.ownerTeam);
        assert.deepEqual(fixed.map((p) => `${p.originalTeam}-${p.ownerTeam}`).sort(), expected.split(" "), `${year} round ${round}`);
    }
});

function terms(key) {
    const pick = byPick.get(key);
    assert.equal(pick?.status, "UNRESOLVED", key);
    assert.ok(pick.protectionNotes, key);
    return pick.protectionNotes;
}

test("linked picks retain both sides of their protection boundaries", () => {
    assert.match(terms("2027 LAL round 1"), /LAL keeps legacy No\. 1–4\. Otherwise convey to MEM\. If protected, send LAL's 2027 second to MEM/);
    assert.match(terms("2027 LAL round 2"), /To BKN if the 2027 LAL first conveys to MEM\. Otherwise to MEM/);
    assert.match(terms("2028 BKN round 1"), /PHI keeps its first at legacy No\. 1–8 and sends BKN its 2028 second\. At legacy No\. 9–30, the PHI first enters the pool/);
    assert.match(terms("2027 SAS round 1"), /1–16 goes to SAC and OKC takes the 2027 SAC and CHA seconds\. Legacy No\. 17–30 goes to OKC and SAC takes both seconds/);
    for (const team of ["SAC", "CHA"]) {
        assert.match(terms(`2027 ${team} round 2`), /CHA and SAC seconds go to OKC if the 2027 SAS first is legacy No\. 1–16\. SAC gets both seconds if the SAS first is legacy No\. 17–30/);
    }
    assert.match(terms("2028 DEN round 2"), /31–33 and sends legacy No\. 34–60 to WAS/);
    assert.match(terms("2029 MIN round 2"), /If CHA receives the MIN first, the guide literally sends the second to UTA/);
    assert.match(terms("2030 MEM round 1"), /MEM gets the earlier .* PHX gets the latest of all three/);
    for (const team of ["HOU", "IND", "MIA", "SAS"]) {
        assert.match(terms(`2027 ${team} round 2`), /WAS claim to the middle of three pooled seconds/);
    }
    assert.doesNotMatch(terms("2027 PHI round 2"), /pending/i);
});

test("each origin in a shared pool gives the same allocation", () => {
    for (const [year, round, origins] of [
        [2029, 1, ["CLE", "MIN", "UTA"]], [2029, 1, ["BOS", "MIL", "POR"]],
        [2029, 1, ["DAL", "HOU", "PHX"]], [2029, 2, ["DET", "MIL", "NYK"]],
        [2030, 1, ["WAS", "PHX", "MEM"]], [2031, 2, ["IND", "MIA", "MEM"]],
    ]) {
        const notes = origins.map((team) => terms(`${year} ${team} round ${round}`));
        assert.equal(new Set(notes).size, 1, origins.join("/"));
    }
    const shared = terms("2028 NYK round 2");
    assert.match(shared, /^Pool the 2028 DET second at legacy No\. 31–55.*UTA gets the latest eligible second and DET keeps the rest\./);
    for (const team of ["DET", "CHA", "LAC", "MIA"]) {
        assert.ok(terms(`2028 ${team} round 2`).includes(shared), team);
    }
});

function resolveTerms(notes, key, path = new Set()) {
    assert.ok(!path.has(key), `Circular pick reference at ${key}`);
    const note = notes.get(key);
    assert.ok(note, `Missing terms for ${key}`);
    const links = [...note.matchAll(/See (20\d\d [A-Z]{3} round [12])/g)];
    if (links.length && note.replace(/See 20\d\d [A-Z]{3} round [12][^.]*\./g, "").trim() === "") {
        for (const [, target] of links) resolveTerms(notes, target, new Set([...path, key]));
    }
}

test("redirects lead to terms even when substantive notes refer back to one another", () => {
    const notes = new Map([...byPick].map(([key, pick]) => [key, pick.protectionNotes]));
    for (const [key, note] of notes) {
        for (const [, target] of note?.matchAll(/See (20\d\d [A-Z]{3} round [12])/g) ?? []) {
            assert.notEqual(key, target);
            resolveTerms(notes, target);
        }
    }
    notes.set("2027 CLE round 1", "See 2027 MIN round 1 for the linked terms.");
    notes.set("2027 MIN round 1", "See 2027 CLE round 1 for the linked terms.");
    assert.throws(() => resolveTerms(notes, "2027 CLE round 1"), /Circular pick reference/);
});

test("the source index includes evidence from both prospect reviews and the pick ledger", () => {
    const sources = new Map(rows("sources.tsv"));
    for (const [file, source] of [
        ["prospects/milos-uzan.sql", "https://www.sports-reference.com/cbb/players/milos-uzan-1.html"],
        ["prospects/nate-bittle.sql", "https://goducks.com/sports/mens-basketball/roster/nate-bittle/"],
        ["prospects/nasir-anderson.sql", "https://www.fiba.basketball/en/events/fiba-u16-americup-2025/"],
        ["prospects/navorro-bowman-jr.sql", "https://www.fiba.basketball/en/events/fiba-u17-basketball-world-cup-2026/"],
        ["draft-picks/PHI.sql", "https://www.nba.com/news/2026-offseason-trade-tracker"],
    ]) {
        assert.ok(sources.get(file)?.includes(source), file);
    }
});

test("committee ranks match each pinned board and preserve published gaps", () => {
    for (const year of [2026, 2027, 2028]) {
        const board = rows(`prospects/board-${year}.tsv`);
        const entrants = people.filter(({prospect}) => prospect?.draftYear === year)
            .sort((a, b) => a.prospect.scoutingRank - b.prospect.scoutingRank);
        assert.equal(entrants.length, board.length);
        let previous = 0;
        for (const [index, [rank, slug, published]] of board.entries()) {
            const entry = entrants[index];
            assert.equal(Number(rank), index + 1, slug);
            assert.equal(entry.slug, slug);
            assert.equal(entry.prospect.scoutingRank, Number(rank), slug);
            assert.ok(Number.isInteger(Number(published)) && Number(published) > previous, slug);
            const external = year === 2028
                ? entry.prospect.scoutingNotes.match(/UltimateNBA No\. (\d+)\b/)?.[1]
                : rank;
            assert.equal(published, external, slug);
            previous = Number(published);
        }
    }
});

test("draft profiles keep sourced eligibility, jersey zero and secondary positions", () => {
    for (const [slug, date] of [
        ["king-gibson", "2007-11-09"], ["marcis-ponder", "2007-07-20"], ["ahmed-nur", "2008-08-21"],
        ["jeremy-jenkins", "2009-03-23"], ["bryson-howard", "2008-08-12"], ["caleb-holt", "2007-11-26"],
        ["ryan-hampton", "2008-05-09"],
    ]) {
        assert.equal(bySlug.get(slug).player.birthDate, date, slug);
    }
    for (const [slug, primary, secondary] of [
        ["jakyi-miles", "SG", "PG"], ["michael-ruzic", "PF", "C"],
        ["ryan-hampton", "SF", "SG"], ["rj-moore", "SF", "SG"],
    ]) {
        const {player} = bySlug.get(slug);
        assert.deepEqual([player.position, player.secondaryPosition], [primary, secondary], slug);
    }
    assert.equal(bySlug.get("cherif-millogo").player.jerseyNumber, "0");
    assert.equal(bySlug.get("kevin-savage-iii").player.name, "Kevin Savage III");
    assert.equal(bySlug.get("mathias-alessanco").player.college, null);
    assert.equal(bySlug.get("nate-bittle").player.weightLbs, 250);
    assert.match(bySlug.get("rueben-chinyelu").prospect.scoutingNotes, /first 10 games.*9\.2 RPG/);
});
