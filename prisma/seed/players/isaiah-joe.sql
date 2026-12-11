-- https://www.nba.com/stats/player/1630198
-- https://www.basketball-reference.com/players/j/joeis01.html
-- https://www.salaryswish.com/players/isaiah-joe

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'isaiah-joe', 1630198, 'Isaiah Joe', 'SG', NULL,
    76, 165, '1999-07-02', 'USA', 'Arkansas', 'Arkansas',
    2020, 49, 6, '11', 12362338
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2021, 55, 1, 609, 198, 56, 6, 50, 35, 14, 3, 19, 47,
        62, 177, 45, 135, 29, 31, 0.519, 0.477, 0.155, 7.7, 0.4, -4.6, -0.4),
    ('OKC', 2022, 73, 10, 1395, 691, 175, 27, 148, 88, 48, 8, 39, 105,
        224, 508, 161, 394, 82, 100, 0.626, 0.599, 0.177, 14.5, 3.8, 0.9, 1.0),
    ('OKC', 2023, 78, 1, 1445, 636, 180, 32, 148, 99, 46, 22, 47, 87,
        222, 485, 147, 353, 45, 52, 0.626, 0.609, 0.166, 13.4, 3.5, 0.9, 1.0),
    ('OKC', 2024, 74, 16, 1604, 756, 196, 41, 155, 119, 48, 9, 38, 113,
        259, 588, 192, 466, 46, 56, 0.617, 0.604, 0.172, 14.0, 5.1, 1.3, 1.4),
    ('OKC', 2025, 71, 9, 1507, 785, 181, 33, 148, 94, 50, 11, 45, 121,
        247, 543, 181, 428, 110, 123, 0.657, 0.622, 0.184, 15.5, 5.5, 2.5, 1.7);
