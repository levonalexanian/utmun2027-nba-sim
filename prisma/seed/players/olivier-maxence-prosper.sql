-- https://www.nba.com/stats/player/1641765
-- https://www.basketball-reference.com/players/p/prospol01.html
-- https://www.salaryswish.com/players/olivier-maxence-prosper

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'olivier-maxence-prosper', 1641765, 'Olivier-Maxence Prosper', 'PF', NULL,
    79, 230, '2002-07-03', 'Canada', 'Marquette', 'Marquette',
    2023, 24, 3, '18', 4171393
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DAL', 2023, 40, 1, 336, 121, 79, 25, 54, 22, 7, 4, 8, 20,
        40, 104, 13, 45, 28, 41, 0.496, 0.447, 0.166, 11.6, 0.5, -2.9, -0.1),
    ('DAL', 2024, 52, 4, 584, 201, 126, 44, 82, 40, 26, 6, 14, 28,
        70, 174, 12, 51, 49, 76, 0.484, 0.437, 0.163, 12.6, 0.9, -2.1, 0),
    ('MEM', 2025, 53, 24, 984, 530, 187, 59, 128, 51, 40, 13, 47, 83,
        192, 350, 60, 148, 86, 114, 0.662, 0.634, 0.189, 16.9, 2.4, -0.1, 0.5);
