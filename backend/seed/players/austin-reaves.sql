-- https://www.nba.com/stats/player/1630559
-- https://www.basketball-reference.com/players/r/reaveau01.html
-- https://www.salaryswish.com/players/austin-reaves
-- https://www.nba.com/news/austin-reaves-lakers-free-agency-2026

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'austin-reaves', 1630559, 'Austin Reaves', 'SG', NULL,
    77, 197, '1998-05-29', 'USA', 'Oklahoma', 'Oklahoma',
    2021, NULL, 5, '15', 13937574
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAL', 2021, 61, 19, 1418, 444, 193, 45, 148, 110, 29, 20, 40, 87,
        146, 318, 53, 167, 99, 118, 0.600, 0.542, 0.124, 11.5, 2.9, -1.9, 0),
    ('LAL', 2022, 64, 22, 1843, 833, 193, 33, 160, 215, 33, 19, 99, 108,
        259, 490, 86, 216, 229, 265, 0.687, 0.616, 0.162, 14.9, 5.4, 0.7, 1.2),
    ('LAL', 2023, 82, 57, 2629, 1300, 352, 57, 295, 450, 66, 25, 174, 153,
        457, 940, 154, 420, 232, 272, 0.613, 0.568, 0.203, 15.5, 5.9, 0.4, 1.6),
    ('LAL', 2024, 73, 73, 2550, 1475, 329, 61, 268, 421, 81, 22, 177, 151,
        477, 1037, 200, 531, 321, 366, 0.616, 0.556, 0.237, 18.1, 7.6, 1.9, 2.6),
    ('LAL', 2025, 51, 45, 1762, 1187, 240, 33, 207, 280, 56, 20, 151, 110,
        373, 762, 118, 328, 323, 371, 0.641, 0.567, 0.267, 20.2, 5.6, 2.8, 2.1);
