-- https://www.nba.com/stats/player/1630256
-- https://www.basketball-reference.com/players/t/tateja01.html
-- https://www.salaryswish.com/players/jaesean-tate
-- https://www.houstonchronicle.com/texas-sports-nation/rockets/article/Jae-Sean-Tate-Houston-Rockets-Sydney-Kings-16727565.php
-- https://www.nba.com/player/1630256/jaesean-tate/bio

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jaesean-tate', 1630256, 'Jae’Sean Tate', 'SF', 'PF',
    76, 230, '1995-10-28', 'USA', 'Ohio State', 'Sydney Kings',
    2018, NULL, 6, '8', 2667947
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2021, 78, 77, 2056, 919, 420, 135, 285, 222, 72, 41, 139, 286,
        363, 729, 63, 202, 130, 184, 0.567, 0.541, 0.196, 14.3, 3, -1.8, 0.1),
    ('HOU', 2022, 31, 7, 677, 283, 118, 41, 77, 84, 21, 7, 47, 106,
        110, 229, 13, 46, 50, 69, 0.546, 0.509, 0.188, 12.2, 0.7, -3.5, -0.3),
    ('HOU', 2023, 65, 9, 1031, 265, 197, 61, 136, 64, 42, 15, 37, 137,
        108, 229, 23, 77, 26, 39, 0.538, 0.522, 0.117, 9.3, 1.8, -2.3, -0.1),
    ('HOU', 2024, 52, 2, 588, 188, 117, 50, 67, 47, 26, 7, 22, 82,
        70, 148, 16, 46, 32, 47, 0.557, 0.527, 0.133, 12.3, 1.6, -0.7, 0.2),
    ('HOU', 2025, 46, 1, 405, 129, 73, 33, 40, 25, 10, 3, 16, 48,
        56, 109, 10, 32, 7, 11, 0.567, 0.560, 0.135, 10.7, 0.8, -3.9, -0.2);
