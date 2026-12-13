-- https://www.nba.com/stats/player/1627750
-- https://www.basketball-reference.com/players/m/murraja01.html
-- https://www.salaryswish.com/players/jamal-murray

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jamal-murray', 1627750, 'Jamal Murray', 'PG', 'SG',
    76, 215, '1997-02-23', 'Canada', 'Kentucky', 'Kentucky',
    2016, 7, 9, '27', 46394100
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2022, 65, 65, 2133, 1298, 257, 48, 209, 400, 66, 16, 145, 103,
        473, 1041, 172, 432, 180, 216, 0.571, 0.537, 0.261, 18.0, 5.1, 1.3, 1.8),
    ('DEN', 2023, 59, 59, 1861, 1250, 242, 42, 200, 384, 57, 39, 125, 104,
        474, 986, 145, 341, 157, 184, 0.586, 0.554, 0.279, 20.7, 5.9, 4.1, 2.9),
    ('DEN', 2024, 67, 67, 2418, 1436, 261, 45, 216, 403, 91, 33, 138, 128,
        531, 1121, 156, 397, 218, 246, 0.584, 0.543, 0.240, 17.8, 6.2, 0.8, 1.7),
    ('DEN', 2025, 75, 75, 2652, 1905, 330, 32, 298, 535, 66, 29, 171, 131,
        657, 1360, 245, 563, 346, 390, 0.622, 0.573, 0.279, 21.8, 9.5, 4.1, 4.1);
