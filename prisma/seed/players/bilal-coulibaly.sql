-- https://www.nba.com/stats/player/1641731?PerMode=Totals
-- https://www.basketball-reference.com/players/c/coulibi01.html
-- https://www.salaryswish.com/players/bilal-coulibaly

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bilal-coulibaly', 1641731, 'Bilal Coulibaly', 'SG', 'SF',
    79, 195, '2004-07-26', 'France', 'Metropolitans 92',
    2023, 7, 3, '0', 7275600
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2023, 63, 15, 1715, 532, 256, 56, 200, 110, 57, 48, 87, 137,
        188, 432, 64, 185, 92, 131, 0.543, 0.509, 0.142, 8.9, 0.4, -4.2, -0.9),
    ('WAS', 2024, 59, 59, 1948, 727, 294, 91, 203, 199, 78, 41, 125, 139,
        263, 624, 63, 224, 138, 185, 0.515, 0.472, 0.179, 10.8, 0.3, -3.7, -0.8),
    ('WAS', 2025, 56, 56, 1468, 657, 243, 48, 195, 145, 75, 54, 81, 130,
        230, 541, 65, 204, 132, 177, 0.531, 0.485, 0.199, 13.5, 1.0, -2.1, -0.1);
