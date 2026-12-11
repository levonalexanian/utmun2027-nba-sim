-- https://www.nba.com/stats/player/203924
-- https://www.basketball-reference.com/players/g/grantje01.html
-- https://www.salaryswish.com/players/jerami-grant

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jerami-grant', 203924, 'Jerami Grant', 'PF', 'SF',
    79, 213, '1994-03-12', 'USA', 'Syracuse', 'Syracuse',
    2014, 39, 12, '9', 32000001
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2021, 47, 47, 1500, 904, 191, 28, 163, 111, 44, 49, 85, 107,
        298, 699, 91, 254, 217, 259, 0.556, 0.491, 0.257, 16.1, 2.3, 1.2, 1.2),
    ('POR', 2022, 63, 63, 2246, 1290, 283, 53, 230, 150, 51, 53, 116, 152,
        434, 913, 144, 359, 278, 342, 0.606, 0.554, 0.228, 16.0, 4.1, -0.2, 1.0),
    ('POR', 2023, 54, 54, 1830, 1132, 191, 37, 154, 152, 45, 34, 116, 117,
        383, 850, 111, 276, 255, 312, 0.573, 0.516, 0.257, 15.4, 2.7, -0.1, 0.9),
    ('POR', 2024, 47, 47, 1524, 677, 163, 26, 137, 101, 41, 46, 65, 109,
        214, 574, 108, 296, 141, 166, 0.523, 0.467, 0.194, 10.9, 1.8, -1.6, 0.1),
    ('POR', 2025, 57, 38, 1695, 1060, 198, 55, 143, 122, 42, 36, 119, 142,
        331, 730, 136, 350, 262, 322, 0.608, 0.547, 0.238, 15.4, 4.0, 0.0, 0.9);
