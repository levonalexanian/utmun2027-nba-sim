-- https://www.basketball-reference.com/players/l/lawsoaj01.html
-- https://www.nba.com/stats/player/1630639
-- https://www.salaryswish.com/players/aj-lawson
-- https://gleague.nba.com/news/timberwolves-sign-a-j-lawson-to-two-way-contract-2
-- https://gleague.nba.com/news/raptors-convert-lawson-to-standard-contract

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'aj-lawson', 1630639, 'A.J. Lawson', 'SG', NULL,
    78, 179, '2000-07-15', 'Canada', 'South Carolina', 'College Park Skyhawks',
    NULL, NULL, 4, '0', 656463
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2022, 15, 0, 108, 56, 21, 6, 15, 2, 2, 0, 3, 11,
        22, 44, 10, 25, 2, 8, 0.589, 0.614, 0.211, 13.9, 0.1, -4.4, -0.1),
    ('MIN', 2022, 1, 0, 2, 2, 1, 0, 1, 0, 0, 0, 0, 1,
        1, 1, 0, 0, 0, 0, 1.000, 1.000, 0.214, 34.4, 0.0, 5.2, 0.0),
    ('DAL', 2022, 14, 0, 106, 54, 20, 6, 14, 2, 2, 0, 3, 10,
        21, 43, 10, 25, 2, 8, 0.580, 0.605, 0.211, 13.5, 0.1, -4.6, -0.1),
    ('DAL', 2023, 42, 0, 311, 136, 50, 14, 36, 20, 10, 3, 14, 22,
        54, 121, 13, 50, 15, 23, 0.519, 0.500, 0.200, 11.2, 0.2, -4.6, -0.2),
    ('TOR', 2024, 26, 2, 486, 236, 86, 20, 66, 31, 13, 6, 15, 44,
        80, 190, 33, 101, 43, 63, 0.542, 0.508, 0.200, 12.7, 0.8, -2.5, -0.1),
    ('TOR', 2025, 24, 0, 226, 101, 43, 9, 34, 7, 12, 4, 6, 27,
        34, 78, 19, 45, 14, 18, 0.588, 0.558, 0.175, 13.4, 0.6, -1.0, 0.1);
