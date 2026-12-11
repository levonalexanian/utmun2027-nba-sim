-- https://www.nba.com/stats/player/1630696?PerMode=Totals
-- https://www.basketball-reference.com/players/s/smithdr01.html
-- https://www.salaryswish.com/players/dru-smith
-- https://basketball.realgm.com/nba/draft/past_drafts/2021

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dru-smith', 1630696, 'Dru Smith', 'SG', 'PG',
    74, 203, '1997-12-30', 'USA', 'Missouri', 'Sioux Falls Skyforce',
    2021, NULL, 4, '12', 2378870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2022, 15, 1, 158, 44, 24, 2, 22, 22, 10, 4, 3, 23,
        18, 45, 5, 19, 3, 3, 0.475, 0.456, 0.138, 11.4, 0.3, -0.9, 0.0),
    ('MIA', 2022, 5, 1, 67, 11, 9, 1, 8, 5, 4, 3, 1, 10,
        5, 14, 1, 6, 0, 0, 0.393, 0.393, 0.099, 7.1, 0.1, -3.1, 0.0),
    ('BKN', 2022, 10, 0, 92, 33, 15, 1, 14, 17, 6, 1, 2, 13,
        13, 31, 4, 13, 3, 3, 0.511, 0.484, 0.167, 14.6, 0.3, 0.7, 0.1),
    ('MIA', 2023, 9, 0, 131, 39, 14, 6, 8, 14, 9, 3, 5, 12,
        15, 33, 7, 17, 2, 2, 0.576, 0.561, 0.132, 12.8, 0.3, 1.4, 0.1),
    ('MIA', 2024, 14, 1, 268, 87, 36, 12, 24, 23, 21, 6, 17, 30,
        31, 61, 16, 30, 9, 12, 0.656, 0.639, 0.138, 13.3, 0.7, 2.1, 0.3),
    ('MIA', 2025, 70, 1, 1141, 395, 173, 62, 111, 180, 100, 21, 55, 109,
        135, 325, 38, 129, 87, 105, 0.532, 0.474, 0.152, 14.5, 3.0, 2.2, 1.2);
