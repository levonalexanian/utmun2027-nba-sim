-- https://www.basketball-reference.com/players/c/claxtni01.html
-- https://www.nba.com/stats/player/1629651
-- https://www.salaryswish.com/players/nicolas-claxton

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'nic-claxton', 1629651, 'Nic Claxton', 'C', 'PF',
    83, 215, '1999-04-17', 'USA', 'Georgia', 'Georgia',
    2019, 31, 7, '33', 25352272
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2021, 47, 19, 974, 410, 264, 91, 173, 43, 24, 51, 38, 110,
        178, 264, 0, 0, 54, 93, 0.672, 0.674, 0.151, 18.6, 3.5, 0.5, 0.6),
    ('BKN', 2022, 76, 76, 2271, 961, 702, 184, 518, 144, 65, 189, 96, 212,
        414, 587, 0, 2, 133, 246, 0.691, 0.705, 0.154, 20.8, 9.2, 3.1, 2.9),
    ('BKN', 2023, 71, 71, 2116, 841, 706, 193, 513, 147, 46, 146, 93, 175,
        366, 582, 1, 5, 108, 196, 0.629, 0.630, 0.156, 18.7, 6.7, 1.2, 1.7),
    ('BKN', 2024, 70, 62, 1882, 724, 515, 157, 358, 157, 62, 100, 87, 150,
        320, 568, 5, 21, 79, 154, 0.569, 0.568, 0.168, 16.5, 4.3, 0.4, 1.1),
    ('BKN', 2025, 69, 68, 1920, 810, 478, 168, 310, 253, 45, 77, 96, 158,
        333, 583, 3, 19, 141, 229, 0.592, 0.574, 0.177, 17.6, 4.8, 0.9, 1.4);
