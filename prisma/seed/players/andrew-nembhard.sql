-- https://www.nba.com/stats/player/1629614
-- https://www.basketball-reference.com/players/n/nembhan01.html
-- https://www.salaryswish.com/players/andrew-nembhard

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'andrew-nembhard', 1629614, 'Andrew Nembhard', 'PG', 'SG',
    76, 191, '2000-01-16', 'Canada', 'Gonzaga', 'Gonzaga',
    2022, 31, 4, '2', 18102000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('IND', 2022, 75, 63, 2073, 709, 199, 35, 164, 341, 70, 13, 126, 179,
        284, 644, 92, 263, 49, 62, 0.528, 0.512, 0.161, 10, 1.2, -3.2, -0.6),
    ('IND', 2023, 68, 47, 1697, 626, 141, 36, 105, 280, 63, 6, 101, 143,
        260, 522, 61, 171, 45, 56, 0.573, 0.557, 0.160, 11.3, 2, -2.2, -0.1),
    ('IND', 2024, 65, 65, 1881, 653, 216, 34, 182, 326, 79, 11, 112, 149,
        247, 539, 51, 175, 108, 136, 0.545, 0.506, 0.163, 11.7, 2.8, -2.3, -0.1),
    ('IND', 2025, 57, 57, 1786, 966, 160, 25, 135, 437, 51, 8, 137, 126,
        333, 753, 107, 296, 193, 234, 0.564, 0.513, 0.236, 15.7, 2.8, -0.8, 0.6);
