-- https://www.nba.com/stats/player/1641733
-- https://www.basketball-reference.com/players/s/smithni01.html
-- https://www.salaryswish.com/players/nick-smith-jr
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/nick-smith-jr/1401374/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'nick-smith-jr', 1641733, 'Nick Smith Jr.', 'SG', 'PG',
    74, 185, '2004-04-18', 'USA', 'Arkansas', 'Arkansas',
    2023, 27, 3, '20', 3360312
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2023, 51, 0, 729, 302, 72, 18, 54, 59, 10, 7, 39, 55,
        113, 289, 63, 146, 13, 15, 0.511, 0.500, 0.203, 8.1, -0.5, -5.9, -0.7),
    ('CHA', 2024, 60, 27, 1369, 591, 128, 13, 115, 145, 17, 6, 82, 79,
        222, 568, 104, 306, 43, 46, 0.502, 0.482, 0.208, 8.3, -0.5, -5.7, -1.3),
    ('LAL', 2025, 30, 1, 375, 185, 23, 3, 20, 31, 9, 2, 21, 28,
        70, 161, 34, 86, 11, 15, 0.552, 0.540, 0.220, 10.2, 0.1, -4.7, -0.3);
