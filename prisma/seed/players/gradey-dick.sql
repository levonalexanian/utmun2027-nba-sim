-- https://www.basketball-reference.com/players/d/dickgr01.html
-- https://www.nba.com/stats/player/1641711
-- https://www.salaryswish.com/players/gradey-dick

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'gradey-dick', 1641711, 'Gradey Dick', 'SG', 'SF',
    79, 200, '2003-11-20', 'USA', 'Kansas', 'Kansas',
    2023, 13, 3, '1', 4990560
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2023, 60, 17, 1268, 510, 132, 27, 105, 68, 34, 2, 50, 87,
        189, 445, 88, 241, 44, 51, 0.546, 0.524, 0.174, 8.9, 0.3, -5.4, -1.1),
    ('TOR', 2024, 54, 54, 1587, 777, 193, 44, 149, 98, 48, 10, 83, 120,
        265, 647, 114, 326, 133, 155, 0.543, 0.498, 0.210, 10.9, 1.4, -3.2, -0.5),
    ('TOR', 2025, 76, 1, 1067, 455, 147, 42, 105, 51, 45, 7, 43, 101,
        161, 384, 56, 186, 77, 88, 0.538, 0.492, 0.187, 10.7, 1.4, -3.6, -0.4);
