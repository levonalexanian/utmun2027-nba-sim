-- https://www.nba.com/stats/player/203500
-- https://www.basketball-reference.com/players/a/adamsst01.html
-- https://www.salaryswish.com/players/steven-adams

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'steven-adams', 203500, 'Steven Adams', 'C', NULL,
    83, 265, '1993-07-20', 'New Zealand', 'Pittsburgh', 'Pittsburgh',
    2013, 12, 12, '12', 14130434
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 76, 75, 1999, 528, 760, 349, 411, 256, 65, 60, 115, 153,
        210, 384, 0, 1, 108, 199, 0.560, 0.547, 0.120, 17.6, 6.8, 2, 2),
    ('MEM', 2022, 42, 42, 1133, 361, 485, 214, 271, 97, 36, 46, 79, 98,
        157, 263, 0, 1, 47, 129, 0.564, 0.597, 0.146, 17.5, 3.4, 0.6, 0.7),
    ('HOU', 2024, 58, 3, 794, 225, 327, 166, 161, 66, 22, 28, 54, 60,
        91, 167, 0, 2, 43, 93, 0.541, 0.545, 0.136, 16.6, 2.3, 0.3, 0.5),
    ('HOU', 2025, 32, 11, 730, 187, 276, 145, 131, 48, 22, 20, 35, 55,
        70, 139, 0, 0, 47, 81, 0.535, 0.504, 0.121, 15.8, 2.1, -0.5, 0.3);
