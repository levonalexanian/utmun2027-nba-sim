import {historyYears} from "./inputs.mjs";

export function salaryTier(salary2025Usd) {
    if (salary2025Usd >= 30_000_000) return 4;
    if (salary2025Usd >= 15_000_000) return 3;
    if (salary2025Usd >= 5_000_000) return 2;
    return 1;
}

const rating = (value) => Math.max(1, Math.min(99, Math.round(value)));

function overallRating({offense, defense, shooting, playmaking, rebounding, durability}) {
    return rating((29 * offense + 20 * defense + 17 * shooting + 17 * playmaking + 12 * rebounding + 5 * durability) / 100);
}

export function playerRatings(player, seasons, scoutingRank) {
    if (!seasons.length) {
        return {basis: "PROJECTION", ...projectedRatings(player.position, scoutingRank ?? player.draftPickNumber)};
    }
    return {basis: "NBA_STATS", ...nbaRatings(seasons, player.draftYear)};
}

const seasonWeight = (year) => year - historyYears[0] + 1;

function nbaRatings(seasons, draftYear) {
    const weighted = (field) => seasons.reduce(
        (sum, row) => sum + seasonWeight(row.seasonYear) * row[field], 0,
    );
    const total = (field) => weighted(field) / historyYears.length;
    const minutes = total("minutes");
    const per36 = (field, prior) => (36 * total(field) + 300 * prior) / (minutes + 300);
    const attempts = total("fieldGoalsAttempted") + 0.44 * total("freeThrowsAttempted");
    const trueShooting = (total("points") + 112) / (2 * (attempts + 100));
    const threePct = (total("threesMade") + 35) / (total("threesAttempted") + 100);
    const freeThrowPct = (total("freeThrowsMade") + 37.5) / (total("freeThrowsAttempted") + 50);
    const firstObserved = Math.min(...seasons.map((row) => row.seasonYear));
    const firstEligible = Math.max(historyYears[0], Math.min(firstObserved, draftYear ?? firstObserved));
    const weight = historyYears.filter((year) => year >= firstEligible)
        .reduce((sum, year) => sum + seasonWeight(year), 0);
    const availability = seasons.reduce((sum, row) => (
        sum + seasonWeight(row.seasonYear) * Math.min(1, row.games / 82)
    ), 0) / weight;
    // Combine both per-36 rates over one integer denominator so exact halves round up.
    const playmaking = 48 + (432 * weighted("assists") - 180 * weighted("turnovers") + 37275)
        / (2 * (weighted("minutes") + 1500));
    const ratings = {
        offense: rating(50 + 1.5 * (per36("points", 14) - 12) + 125 * (trueShooting - 0.53)),
        defense: rating(45 + 13 * per36("steals", 1) + 11 * per36("blocks", 0.55) + 1.25 * per36("defensiveRebounds", 4.3)),
        shooting: rating(48 + 155 * (threePct - 0.30) + 80 * (freeThrowPct - 0.65) + 2.5 * Math.min(per36("threesAttempted", 3.5), 12)),
        playmaking: rating(playmaking),
        rebounding: rating(32 + 4 * per36("offensiveRebounds", 1.2) + 4.8 * per36("defensiveRebounds", 4.3)),
        durability: rating(35 + 65 * availability),
    };
    return {...ratings, overall: overallRating(ratings)};
}

const positionPriors = {
    PG: [58, 54, 61, 66, 43],
    SG: [59, 55, 63, 55, 46],
    SF: [58, 58, 58, 54, 52],
    PF: [56, 61, 53, 49, 61],
    C: [55, 64, 44, 47, 66],
};

function projectedRatings(position, rank) {
    const bonus = rank == null ? 0 : Math.max(0, 15 - Math.floor((rank - 1) / 4));
    const [offense, defense, shooting, playmaking, rebounding] = positionPriors[position]
        .map((value) => rating(value + bonus));
    const ratings = {offense, defense, shooting, playmaking, rebounding, durability: 70};
    return {...ratings, overall: overallRating(ratings)};
}
