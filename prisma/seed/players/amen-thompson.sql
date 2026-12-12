-- https://www.nba.com/stats/player/1641708
-- https://www.basketball-reference.com/players/t/thompam01.html
-- https://www.salaryswish.com/players/amen-thompson
-- https://www.nba.com/draft/2023/prospects/amen-thompson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'amen-thompson', 1641708, 'Amen Thompson', 'PG', 'SF',
    79, 200, '2003-01-30', 'USA', 'City Reapers (Overtime Elite)',
    2023, 4, 3, '1', 9690600
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2023, 62, 23, 1389, 592, 409, 148, 261, 163, 78, 38, 90, 141,
        239, 446, 8, 58, 106, 155, 0.576, 0.545, 0.185, 18.2, 4.3, 1.8, 1.3),
    ('HOU', 2024, 69, 42, 2225, 970, 564, 192, 372, 265, 97, 89, 138, 167,
        388, 697, 25, 91, 169, 247, 0.602, 0.575, 0.175, 18.7, 8, 4.1, 3.4),
    ('HOU', 2025, 79, 79, 2953, 1443, 614, 235, 379, 420, 119, 48, 190, 175,
        557, 1044, 25, 116, 304, 390, 0.594, 0.545, 0.200, 18.9, 10.3, 2.6, 3.4);
