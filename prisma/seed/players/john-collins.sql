-- https://www.nba.com/stats/player/1628381
-- https://www.basketball-reference.com/players/c/collijo01.html
-- https://www.salaryswish.com/players/john-collins

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'john-collins', 1628381, 'John Collins', 'PF', NULL,
    81, 226, '1997-09-23', 'USA', 'Wake Forest', 'Wake Forest',
    2017, 19, 9, '20', 26580000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2021, 54, 53, 1663, 876, 422, 93, 329, 98, 33, 56, 60, 164,
        339, 644, 64, 176, 134, 169, 0.610, 0.576, 0.205, 18.7, 5.1, 1.5, 1.5),
    ('ATL', 2022, 71, 71, 2130, 931, 462, 77, 385, 85, 42, 73, 79, 220,
        359, 707, 70, 240, 143, 178, 0.593, 0.557, 0.171, 13.6, 4.2, -1.3, 0.4),
    ('UTA', 2023, 68, 66, 1901, 1027, 575, 157, 418, 77, 40, 61, 98, 191,
        397, 746, 86, 232, 147, 185, 0.621, 0.590, 0.204, 17.5, 4.4, -0.9, 0.5),
    ('UTA', 2024, 40, 31, 1220, 758, 327, 89, 238, 80, 39, 40, 103, 116,
        280, 531, 59, 148, 139, 164, 0.628, 0.583, 0.242, 19, 2.5, 1, 0.9),
    ('LAC', 2025, 69, 56, 1872, 935, 367, 110, 257, 70, 60, 51, 95, 187,
        364, 659, 89, 219, 118, 154, 0.643, 0.620, 0.195, 16.3, 4.6, -0.5, 0.7);
