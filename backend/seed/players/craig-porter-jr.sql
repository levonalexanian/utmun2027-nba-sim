-- https://www.nba.com/stats/player/1641854
-- https://www.basketball-reference.com/players/p/portecr01.html
-- https://www.salaryswish.com/players/craig-porter-jr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'craig-porter-jr', 1641854, 'Craig Porter Jr.', 'PG', NULL,
    73, 180, '2000-02-26', 'USA', 'Wichita State', 'Wichita State',
    NULL, NULL, 3, '9', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2023, 51, 6, 649, 285, 109, 21, 88, 118, 21, 15, 45, 40,
        116, 228, 12, 34, 41, 56, 0.564, 0.535, 0.202, 15.4, 1.5, 0.5, 0.4),
    ('CLE', 2024, 51, 1, 513, 188, 67, 19, 48, 71, 17, 15, 38, 25,
        72, 140, 21, 48, 23, 32, 0.610, 0.589, 0.159, 13.1, 1.1, 1.1, 0.4),
    ('CLE', 2025, 64, 3, 1148, 289, 220, 85, 135, 205, 57, 38, 59, 70,
        116, 258, 33, 93, 24, 40, 0.524, 0.514, 0.123, 13.7, 2.8, 2, 1.2);
