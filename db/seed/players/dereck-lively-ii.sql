-- https://www.nba.com/stats/player/1641726
-- https://www.basketball-reference.com/players/l/livelde01.html
-- https://www.salaryswish.com/players/dereck-lively-ii

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dereck-lively-ii', 1641726, 'Dereck Lively II', 'C', NULL,
    85, 230, '2004-02-12', 'USA', 'Duke', 'Duke',
    2023, 12, 3, '2', 5253360
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2023, 55, 42, 1294, 483, 378, 135, 243, 60, 36, 77, 50, 144,
        221, 296, 0, 2, 41, 81, 0.728, 0.747, 0.126, 18.1, 4.9, 0.5, 0.8),
    ('DAL', 2024, 36, 29, 833, 314, 270, 104, 166, 85, 20, 56, 41, 100,
        134, 191, 0, 0, 46, 73, 0.704, 0.702, 0.136, 20.1, 3.4, 3.3, 1.1),
    ('DAL', 2025, 7, 4, 115, 30, 37, 14, 23, 13, 4, 11, 10, 21,
        11, 18, 0, 0, 8, 10, 0.670, 0.611, 0.118, 15, 0.3, 0.6, 0.1);
