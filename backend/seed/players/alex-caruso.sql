-- https://www.nba.com/stats/player/1627936
-- https://www.basketball-reference.com/players/c/carusal01.html
-- https://www.salaryswish.com/players/alex-caruso

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'alex-caruso', 1627936, 'Alex Caruso', 'SG', 'PG',
    77, 186, '1994-02-28', 'USA', 'Texas A&M', 'Oklahoma City Blue',
    NULL, NULL, 9, '9', 18102000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2021, 41, 18, 1147, 304, 148, 33, 115, 165, 71, 15, 57, 106,
        102, 256, 42, 126, 58, 73, 0.528, 0.480, 0.133, 11.7, 2.0, 0.2, 0.6),
    ('CHI', 2022, 67, 36, 1575, 374, 196, 42, 154, 193, 98, 46, 77, 159,
        130, 286, 55, 151, 59, 73, 0.588, 0.551, 0.111, 11.5, 3.6, 1.1, 1.2),
    ('CHI', 2023, 71, 57, 2040, 715, 273, 62, 211, 247, 120, 70, 102, 181,
        253, 541, 136, 333, 73, 96, 0.613, 0.593, 0.147, 14.5, 4.9, 2.5, 2.3),
    ('OKC', 2024, 54, 3, 1041, 382, 159, 38, 121, 137, 87, 30, 37, 102,
        140, 314, 60, 170, 42, 51, 0.568, 0.541, 0.152, 15.9, 3.9, 4.0, 1.6),
    ('OKC', 2025, 56, 0, 1020, 348, 155, 28, 127, 110, 72, 17, 48, 68,
        127, 300, 53, 181, 41, 51, 0.540, 0.512, 0.157, 12.8, 2.5, 1.9, 1.0);
