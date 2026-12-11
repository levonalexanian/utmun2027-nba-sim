-- https://www.nba.com/stats/player/1630643
-- https://www.basketball-reference.com/players/h/huffja01.html
-- https://www.salaryswish.com/players/jay-huff

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jay-huff', 1630643, 'Jay Huff', 'C', NULL,
    85, 240, '1997-08-25', 'USA', 'Virginia', 'Virginia',
    NULL, NULL, 5, '32', 2349578
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAL', 2021, 4, 0, 20, 0, 4, 1, 3, 1, 1, 1, 1, 1,
        0, 3, 0, 2, 0, 0, 0.000, 0.000, 0.086, 0.6, 0, -7.4, 0),
    ('WAS', 2022, 7, 0, 95, 51, 21, 6, 15, 10, 3, 4, 5, 15,
        15, 25, 6, 12, 15, 16, 0.796, 0.720, 0.169, 22.3, 0.5, 4, 0.1),
    ('DEN', 2023, 20, 0, 49, 23, 11, 2, 9, 2, 2, 3, 1, 9,
        9, 15, 3, 9, 2, 2, 0.724, 0.700, 0.150, 18.5, 0.2, 1.3, 0),
    ('MEM', 2024, 64, 2, 748, 439, 129, 30, 99, 38, 16, 56, 34, 78,
        157, 305, 81, 200, 44, 56, 0.666, 0.648, 0.196, 18.2, 2.5, 3.5, 1.1),
    ('IND', 2025, 82, 47, 1719, 783, 324, 73, 251, 121, 41, 153, 76, 196,
        291, 611, 119, 373, 82, 99, 0.598, 0.574, 0.180, 15.2, 3.2, 0.4, 1.1);
