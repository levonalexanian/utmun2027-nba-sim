-- https://www.nba.com/stats/player/1630611
-- https://www.basketball-reference.com/players/s/santogu01.html
-- https://www.salaryswish.com/players/gui-santos

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'gui-santos', 1630611, 'Gui Santos', 'PF', 'SF',
    79, 218, '2002-06-22', 'Brazil', 'Santa Cruz Warriors',
    2022, 55, 3, '15', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2023, 23, 0, 192, 82, 49, 17, 32, 14, 4, 2, 7, 23,
        28, 55, 10, 27, 16, 17, 0.656, 0.600, 0.152, 15.6, 0.7, -0.5, 0.1),
    ('GSW', 2024, 56, 2, 762, 227, 172, 72, 100, 80, 25, 10, 42, 91,
        82, 179, 34, 103, 29, 42, 0.575, 0.553, 0.132, 11.7, 1.7, -1.7, 0.1),
    ('GSW', 2025, 68, 30, 1395, 625, 266, 75, 191, 159, 61, 22, 102, 142,
        230, 460, 78, 222, 87, 120, 0.609, 0.585, 0.187, 14.2, 2.7, -0.6, 0.5);
