-- https://www.nba.com/stats/player/1630264?PerMode=Totals
-- https://www.basketball-reference.com/players/g/gillan01.html
-- https://www.salaryswish.com/players/anthony-gill
-- https://basketball.realgm.com/nba/draft/past_drafts/2016

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'anthony-gill', 1630264, 'Anthony Gill', 'PF', NULL,
    79, 230, '1992-10-17', 'USA', 'Virginia', 'Khimki',
    2016, NULL, 6, '16', 2667947
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2021, 44, 0, 463, 180, 85, 33, 52, 27, 5, 11, 18, 58,
        62, 109, 14, 26, 42, 52, 0.682, 0.633, 0.144, 14.7, 1.4, -1.9, 0.0),
    ('WAS', 2022, 59, 8, 625, 195, 99, 37, 62, 34, 7, 12, 15, 70,
        71, 132, 4, 29, 49, 67, 0.604, 0.553, 0.123, 11.1, 1.3, -3.3, -0.2),
    ('WAS', 2023, 50, 3, 466, 189, 94, 37, 57, 34, 13, 11, 23, 48,
        75, 160, 10, 41, 29, 36, 0.537, 0.500, 0.180, 12.1, 0.4, -4.1, -0.3),
    ('WAS', 2024, 51, 0, 398, 129, 66, 18, 48, 16, 9, 2, 10, 30,
        43, 88, 10, 31, 33, 50, 0.586, 0.545, 0.127, 10.2, 0.5, -4.5, -0.3),
    ('WAS', 2025, 55, 8, 951, 321, 158, 58, 100, 69, 31, 21, 36, 88,
        135, 215, 17, 48, 34, 46, 0.682, 0.667, 0.119, 13.4, 1.7, -2.6, -0.2);
