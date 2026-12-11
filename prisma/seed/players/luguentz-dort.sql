-- https://www.nba.com/stats/player/1629652
-- https://www.basketball-reference.com/players/d/dortlu01.html
-- https://www.salaryswish.com/players/luguentz-dort

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'luguentz-dort', 1629652, 'Luguentz Dort', 'SF', 'PF',
    76, 220, '1999-04-19', 'Canada', 'Arizona State', 'Arizona State',
    NULL, NULL, 7, '5', 17722222
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2021, 51, 51, 1665, 877, 212, 38, 174, 88, 46, 18, 88, 149,
        293, 726, 130, 391, 161, 191, 0.541, 0.493, 0.233, 12.3, 1.4, -2.3, -0.1),
    ('OKC', 2022, 74, 73, 2272, 1013, 344, 128, 216, 154, 75, 23, 92, 243,
        339, 873, 135, 409, 200, 259, 0.513, 0.466, 0.198, 11.3, 2.9, -3.0, -0.6),
    ('OKC', 2023, 79, 79, 2246, 860, 284, 74, 210, 113, 72, 47, 74, 228,
        288, 657, 156, 396, 128, 155, 0.593, 0.557, 0.154, 11.1, 4.6, -1.6, 0.2),
    ('OKC', 2024, 71, 71, 2073, 719, 293, 89, 204, 115, 79, 39, 51, 208,
        258, 593, 170, 413, 33, 46, 0.586, 0.578, 0.136, 11.3, 5.6, 0.2, 1.2),
    ('OKC', 2025, 69, 69, 1849, 576, 245, 56, 189, 85, 62, 27, 54, 179,
        202, 524, 128, 372, 44, 58, 0.524, 0.508, 0.141, 8.3, 3.0, -2.0, 0.0);
