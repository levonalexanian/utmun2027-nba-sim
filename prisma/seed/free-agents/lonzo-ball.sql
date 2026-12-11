-- https://www.nba.com/stats/player/1628366
-- https://www.basketball-reference.com/players/b/balllo01.html
-- https://www.salaryswish.com/players/lonzo-ball
-- https://www.hoopsrumors.com/2023/08/2025-nba-free-agents.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'lonzo-ball', 1628366, 'Lonzo Ball', 'PG', NULL,
    77, 190, '1997-10-27', 'USA', 'UCLA', NULL,
    2017, 2, 9, 10000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2021, 35, 35, 1212, 455, 190, 35, 155, 178, 64, 31, 82, 85,
        162, 383, 110, 260, 21, 28, 0.5755, 0.5666, 0.174, 14.5, 2.2, 2.5, 1.4),
    ('CHI', 2024, 35, 14, 777, 267, 118, 25, 93, 115, 47, 17, 41, 55,
        89, 243, 67, 195, 22, 27, 0.5238, 0.5041, 0.159, 12.2, 1.2, 0.2, 0.4),
    ('CLE', 2025, 35, 3, 728, 160, 140, 26, 114, 136, 45, 9, 52, 46,
        53, 176, 40, 147, 14, 21, 0.4319, 0.4148, 0.137, 9.5, 0.6, -1.1, 0.2);
