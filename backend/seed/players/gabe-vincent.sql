-- https://www.nba.com/stats/player/1629216?PerMode=Totals
-- https://www.basketball-reference.com/players/v/vincega01.html
-- https://www.salaryswish.com/players/gabe-vincent
-- https://basketball.realgm.com/nba/draft/past_drafts/2018

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'gabe-vincent', 1629216, 'Gabe Vincent', 'PG', NULL,
    74, 200, '1996-06-14', 'USA', 'UC Santa Barbara', 'Stockton Kings',
    2018, NULL, 7, '4', 11500000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2021, 68, 27, 1589, 591, 126, 22, 104, 210, 62, 12, 98, 158,
        214, 513, 119, 323, 44, 54, 0.551, 0.533, 0.178, 10.6, 2.5, -1.4, 0.2),
    ('MIA', 2022, 68, 34, 1759, 641, 145, 27, 118, 167, 62, 5, 92, 154,
        228, 567, 117, 350, 68, 78, 0.533, 0.505, 0.175, 9.0, 1.4, -3.4, -0.6),
    ('LAL', 2023, 11, 0, 218, 34, 9, 4, 5, 21, 9, 0, 5, 19,
        15, 49, 3, 28, 1, 2, 0.341, 0.337, 0.109, 3.1, -0.1, -6.5, -0.2),
    ('LAL', 2024, 72, 11, 1527, 460, 92, 20, 72, 98, 51, 13, 41, 152,
        168, 420, 109, 309, 15, 21, 0.536, 0.530, 0.135, 7.4, 1.3, -4.0, -0.8),
    ('TOT', 2025, 53, 7, 879, 231, 54, 17, 37, 76, 27, 3, 27, 79,
        76, 216, 59, 173, 20, 23, 0.511, 0.488, 0.123, 6.5, 0.6, -4.3, -0.5),
    ('LAL', 2025, 29, 7, 559, 138, 27, 7, 20, 37, 14, 1, 12, 53,
        45, 130, 38, 103, 10, 11, 0.512, 0.492, 0.115, 5.5, 0.3, -4.8, -0.4),
    ('ATL', 2025, 24, 0, 320, 93, 27, 10, 17, 39, 13, 2, 15, 26,
        31, 86, 21, 70, 10, 12, 0.509, 0.483, 0.138, 8.2, 0.3, -3.4, -0.1);
