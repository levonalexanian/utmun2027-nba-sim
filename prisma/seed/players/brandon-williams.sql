-- https://www.nba.com/stats/player/1630314
-- https://www.basketball-reference.com/players/w/willibr03.html
-- https://www.salaryswish.com/players/brandon-williams
-- https://gleague.nba.com/news/westchesters-brandon-william-signs-with-portland

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'brandon-williams', 1630314, 'Brandon Williams', 'PG', NULL,
    73, 190, '1999-11-22', 'USA', 'Arizona', 'Westchester Knicks',
    2021, NULL, 4, '10', 2270735
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2021, 24, 16, 640, 309, 74, 19, 55, 94, 24, 10, 58, 52,
        105, 282, 31, 106, 68, 97, 0.476, 0.427, 0.259, 11, -0.5, -5.7, -0.6),
    ('DAL', 2023, 17, 0, 113, 54, 13, 4, 9, 17, 1, 1, 7, 4,
        20, 54, 3, 15, 11, 17, 0.439, 0.398, 0.260, 9.3, -0.1, -5.5, -0.1),
    ('DAL', 2024, 33, 3, 487, 275, 58, 12, 46, 76, 24, 5, 39, 33,
        98, 188, 24, 60, 55, 66, 0.634, 0.585, 0.226, 18.3, 1.3, 1, 0.4),
    ('DAL', 2025, 66, 15, 1463, 859, 191, 30, 161, 256, 62, 20, 125, 103,
        291, 617, 36, 155, 241, 304, 0.572, 0.501, 0.251, 16.8, 2.5, 0.4, 0.9);
