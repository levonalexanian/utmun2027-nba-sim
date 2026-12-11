-- https://www.nba.com/stats/player/1630596
-- https://www.basketball-reference.com/players/m/mobleev01.html
-- https://www.salaryswish.com/players/evan-mobley

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'evan-mobley', 1630596, 'Evan Mobley', 'PF', NULL,
    83, 215, '2001-06-18', 'USA', 'Southern California', 'Southern California',
    2021, 3, 5, '4', 46394100
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2021, 69, 69, 2331, 1034, 570, 143, 427, 174, 56, 115, 133, 147,
        422, 830, 23, 92, 167, 252, 0.549, 0.522, 0.204, 16.1, 5.2, 0.6, 1.5),
    ('CLE', 2022, 79, 79, 2715, 1277, 711, 187, 524, 224, 60, 119, 146, 218,
        525, 947, 22, 102, 205, 304, 0.591, 0.566, 0.202, 17.9, 8.5, 1.7, 2.5),
    ('CLE', 2023, 50, 50, 1532, 785, 468, 111, 357, 160, 45, 72, 90, 134,
        320, 552, 22, 59, 123, 171, 0.626, 0.600, 0.206, 20.1, 5.5, 2.9, 1.9),
    ('CLE', 2024, 71, 71, 2167, 1316, 659, 164, 495, 226, 61, 113, 145, 141,
        505, 906, 85, 230, 221, 305, 0.633, 0.604, 0.232, 22.3, 9, 4.6, 3.6),
    ('CLE', 2025, 65, 63, 2074, 1180, 586, 156, 430, 234, 48, 113, 122, 159,
        469, 859, 62, 209, 180, 297, 0.596, 0.582, 0.226, 20, 6.5, 3, 2.6);
