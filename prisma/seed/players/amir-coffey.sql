-- https://www.nba.com/stats/player/1629599
-- https://www.basketball-reference.com/players/c/coffeam01.html
-- https://www.salaryswish.com/players/amir-coffey

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'amir-coffey', 1629599, 'Amir Coffey', 'SG', NULL,
    79, 210, '1997-06-17', 'USA', 'Minnesota', 'Minnesota',
    NULL, NULL, 7, '2', 2874436
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2021, 69, 30, 1567, 619, 197, 26, 171, 124, 38, 15, 45, 87,
        211, 466, 96, 254, 101, 117, 0.598, 0.556, 0.158, 13, 3.8, -0.3, 0.7),
    ('LAC', 2022, 50, 9, 625, 172, 53, 17, 36, 53, 7, 5, 21, 50,
        56, 145, 11, 40, 49, 63, 0.498, 0.424, 0.135, 7, 0.4, -5, -0.5),
    ('LAC', 2023, 70, 13, 1460, 463, 148, 29, 119, 76, 41, 14, 33, 102,
        166, 352, 70, 184, 61, 71, 0.604, 0.571, 0.125, 10, 2.6, -2.2, -0.1),
    ('LAC', 2024, 72, 13, 1748, 696, 161, 32, 129, 77, 40, 7, 45, 120,
        240, 510, 101, 247, 115, 129, 0.614, 0.570, 0.153, 11.2, 4, -1.7, 0.1),
    ('TOT', 2025, 46, 3, 490, 149, 57, 19, 38, 27, 9, 5, 9, 30,
        55, 113, 17, 49, 22, 28, 0.594, 0.562, 0.119, 10.2, 0.8, -3.1, -0.1),
    ('MIL', 2025, 30, 2, 265, 72, 26, 6, 20, 11, 3, 3, 4, 14,
        26, 55, 7, 25, 13, 15, 0.584, 0.536, 0.109, 8.4, 0.3, -5.2, -0.2),
    ('PHX', 2025, 16, 1, 225, 77, 31, 13, 18, 16, 6, 2, 5, 16,
        29, 58, 10, 24, 9, 13, 0.604, 0.586, 0.130, 12.4, 0.6, -0.5, 0.1);
