-- https://www.nba.com/stats/player/1629026
-- https://www.basketball-reference.com/players/w/willike04.html
-- https://www.salaryswish.com/players/kenrich-williams

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kenrich-williams', 1629026, 'Kenrich Williams', 'PF', 'SF',
    79, 210, '1994-12-02', 'USA', 'TCU', 'TCU',
    NULL, NULL, 8, '34', 7163000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2021, 49, 0, 1072, 363, 220, 75, 145, 108, 44, 10, 46, 81,
        146, 317, 41, 121, 30, 55, 0.532, 0.525, 0.156, 13.3, 1.8, -0.3, 0.5),
    ('OKC', 2022, 53, 10, 1206, 425, 261, 97, 164, 105, 45, 14, 32, 112,
        179, 346, 50, 134, 17, 39, 0.585, 0.590, 0.137, 14.4, 3.3, 0.5, 0.8),
    ('OKC', 2023, 69, 1, 1029, 325, 209, 61, 148, 93, 38, 9, 32, 101,
        131, 280, 56, 141, 7, 14, 0.568, 0.568, 0.134, 11.9, 2.5, -0.8, 0.3),
    ('OKC', 2024, 69, 7, 1132, 436, 241, 65, 176, 97, 43, 10, 39, 110,
        171, 354, 66, 171, 28, 39, 0.587, 0.576, 0.154, 13.7, 3.6, 0.6, 0.7),
    ('OKC', 2025, 56, 2, 855, 363, 187, 59, 128, 79, 31, 5, 43, 59,
        140, 296, 50, 129, 33, 52, 0.569, 0.557, 0.183, 14.2, 2.3, 0.2, 0.5);
