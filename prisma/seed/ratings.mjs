export function salaryTier(salary2025Usd) {
    if (salary2025Usd >= 30_000_000) return 4;
    if (salary2025Usd >= 15_000_000) return 3;
    if (salary2025Usd >= 5_000_000) return 2;
    return 1;
}

const rating = (value) => Math.max(1, Math.min(99, Math.round(value)));

export function overallRating({offense, defense, shooting, playmaking, rebounding, durability}) {
    return rating(
        0.29 * offense + 0.20 * defense + 0.17 * shooting +
        0.17 * playmaking + 0.12 * rebounding + 0.05 * durability,
    );
}

export function seasonTotals(rows) {
    return [...Map.groupBy(rows, (row) => row.seasonYear).values()]
        .map((entries) => entries.find((row) => row.teamCode === "TOT") ?? entries[0])
        .sort((a, b) => a.seasonYear - b.seasonYear);
}

export function playerRatings(player, rows, scoutingRank) {
    if (!rows.length) {
        return {basis: "PROJECTION", ...projectedRatings(player.position, scoutingRank ?? player.draftPickNumber)};
    }
    return {basis: "NBA_STATS", ...nbaRatings(seasonTotals(rows), player.draftYear)};
}

function nbaRatings(seasons, draftYear) {
    const total = (field) => seasons.reduce(
        (sum, row) => sum + (row.seasonYear - 2020) * row[field] / 5, 0,
    );
    const minutes = total("minutes");
    const per36 = (field, prior) => (36 * total(field) + 300 * prior) / (minutes + 300);
    const attempts = total("fieldGoalsAttempted") + 0.44 * total("freeThrowsAttempted");
    const trueShooting = (total("points") + 112) / (2 * (attempts + 100));
    const threePct = (total("threesMade") + 35) / (total("threesAttempted") + 100);
    const freeThrowPct = (total("freeThrowsMade") + 37.5) / (total("freeThrowsAttempted") + 50);
    const firstObserved = seasons[0].seasonYear;
    const firstEligible = Math.max(2021, Math.min(firstObserved, draftYear ?? firstObserved));
    const weight = (2026 - firstEligible) * (firstEligible - 2015) / 2;
    const availability = seasons.reduce((sum, row) => (
        sum + (row.seasonYear - 2020) * Math.min(1, row.games / 82)
    ), 0) / weight;
    const ratings = {
        offense: rating(50 + 1.5 * (per36("points", 14) - 12) + 125 * (trueShooting - 0.53)),
        defense: rating(45 + 13 * per36("steals", 1) + 11 * per36("blocks", 0.55) + 1.25 * per36("defensiveRebounds", 4.3)),
        shooting: rating(48 + 155 * (threePct - 0.30) + 80 * (freeThrowPct - 0.65) + 2.5 * Math.min(per36("threesAttempted", 3.5), 12)),
        playmaking: rating(48 + 6 * per36("assists", 2.8) - 2.5 * per36("turnovers", 1.75)),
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
