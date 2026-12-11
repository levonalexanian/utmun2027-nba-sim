-- https://www.nba.com/stats/player/1628415
-- https://www.basketball-reference.com/players/b/brookdi01.html
-- https://www.salaryswish.com/players/dillon-brooks

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dillon-brooks', 1628415, 'Dillon Brooks', 'SF', 'SG',
    79, 225, '1996-01-22', 'Canada', 'Oregon', 'Oregon',
    2017, 45, 9, '3', 21124110
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 32, 31, 885, 590, 102, 29, 73, 88, 36, 8, 50, 105,
        227, 526, 46, 149, 90, 106, 0.515, 0.475, 0.288, 15.5, 1.6, -1.8, 0),
    ('MEM', 2022, 73, 73, 2214, 1047, 244, 45, 199, 189, 65, 16, 104, 240,
        392, 991, 143, 439, 120, 154, 0.494, 0.468, 0.218, 9.4, 1.6, -3.9, -1.1),
    ('HOU', 2023, 72, 72, 2227, 915, 246, 53, 193, 119, 64, 10, 88, 241,
        329, 768, 133, 370, 124, 147, 0.549, 0.515, 0.176, 9.4, 2.7, -3.6, -0.9),
    ('HOU', 2024, 75, 75, 2388, 1053, 275, 75, 200, 128, 60, 16, 76, 242,
        384, 895, 186, 469, 99, 121, 0.555, 0.533, 0.177, 11, 5.1, -1.4, 0.4),
    ('PHX', 2025, 56, 56, 1702, 1131, 203, 43, 160, 99, 57, 9, 98, 183,
        417, 959, 127, 369, 170, 202, 0.540, 0.501, 0.286, 14.1, 2.1, -2.3, -0.1);
