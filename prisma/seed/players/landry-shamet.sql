-- https://www.basketball-reference.com/players/s/shamela01.html
-- https://www.nba.com/stats/player/1629013
-- https://www.salaryswish.com/players/landry-shamet

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'landry-shamet', 1629013, 'Landry Shamet', 'SG', NULL,
    77, 190, '1997-03-13', 'USA', 'Wichita State', 'Wichita State',
    2018, 26, 8, '44', 3080921
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHX', 2021, 69, 14, 1437, 573, 126, 16, 110, 108, 28, 9, 41, 92,
        191, 485, 123, 334, 68, 81, 0.550, 0.521, 0.168, 10.2, 2.6, -1.2, 0.3),
    ('PHX', 2022, 40, 9, 807, 346, 67, 11, 56, 93, 26, 5, 36, 61,
        113, 300, 75, 199, 45, 51, 0.537, 0.502, 0.189, 10.9, 1.2, -1.4, 0.1),
    ('WAS', 2023, 46, 5, 726, 327, 62, 16, 46, 54, 25, 10, 30, 76,
        118, 274, 53, 157, 38, 46, 0.556, 0.527, 0.188, 10.5, 0.3, -4.0, -0.4),
    ('NYK', 2024, 50, 0, 762, 286, 61, 11, 50, 27, 23, 2, 22, 52,
        106, 230, 62, 156, 12, 18, 0.601, 0.596, 0.148, 9.7, 1.0, -2.4, -0.1),
    ('NYK', 2025, 51, 12, 1171, 475, 92, 23, 69, 72, 31, 9, 30, 77,
        159, 364, 103, 263, 54, 76, 0.598, 0.578, 0.157, 11.2, 2.6, -0.3, 0.5);
