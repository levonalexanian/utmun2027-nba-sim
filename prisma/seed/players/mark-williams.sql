-- https://www.nba.com/stats/player/1631109
-- https://www.basketball-reference.com/players/w/willima07.html
-- https://www.salaryswish.com/players/mark-williams

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'mark-williams', 1631109, 'Mark Williams', 'C', 'PF',
    85, 240, '2001-12-16', 'USA', 'Duke', 'Duke',
    2022, 15, 4, '15', 6276531
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2022, 43, 17, 828, 387, 304, 93, 211, 18, 28, 45, 40, 94,
        160, 251, 0, 0, 67, 97, 0.659, 0.637, 0.170, 19.8, 2.8, 0.1, 0.4),
    ('CHA', 2023, 19, 19, 508, 242, 184, 76, 108, 22, 16, 20, 17, 50,
        98, 151, 0, 0, 46, 64, 0.675, 0.649, 0.171, 22.5, 2.1, 0.8, 0.3),
    ('CHA', 2024, 44, 41, 1171, 671, 447, 132, 315, 109, 32, 54, 71, 105,
        270, 447, 0, 4, 131, 163, 0.647, 0.604, 0.214, 23.9, 4.7, 3.5, 1.6),
    ('PHX', 2025, 60, 55, 1416, 700, 477, 185, 292, 58, 55, 55, 65, 132,
        282, 438, 1, 1, 135, 175, 0.680, 0.645, 0.174, 21.8, 6.3, 2, 1.4);
