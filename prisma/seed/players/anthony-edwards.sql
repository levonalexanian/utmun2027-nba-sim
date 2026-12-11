-- https://www.nba.com/stats/player/1630162
-- https://www.basketball-reference.com/players/e/edwaran01.html
-- https://www.salaryswish.com/players/anthony-edwards

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'anthony-edwards', 1630162, 'Anthony Edwards', 'SG', NULL,
    76, 225, '2001-08-05', 'USA', 'Georgia', 'Georgia',
    2020, 1, 6, '5', 45550512
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2021, 72, 72, 2466, 1533, 343, 62, 281, 275, 105, 46, 190, 164,
        549, 1245, 215, 602, 220, 280, 0.560, 0.527, 0.264, 16.5, 4.3, 1.2, 2),
    ('MIN', 2022, 79, 79, 2842, 1946, 458, 47, 411, 350, 125, 58, 259, 186,
        707, 1541, 213, 578, 319, 422, 0.564, 0.528, 0.299, 17.4, 3.8, 1, 2.1),
    ('MIN', 2023, 79, 78, 2770, 2049, 430, 52, 378, 405, 101, 42, 241, 141,
        718, 1558, 190, 532, 423, 506, 0.575, 0.522, 0.323, 19.7, 7.5, 3.3, 3.7),
    ('MIN', 2024, 79, 79, 2871, 2177, 450, 61, 389, 359, 91, 51, 249, 150,
        721, 1612, 320, 811, 415, 496, 0.595, 0.547, 0.314, 20.1, 8.4, 4.3, 4.6),
    ('MIN', 2025, 61, 60, 2137, 1757, 302, 36, 266, 226, 83, 49, 174, 118,
        602, 1231, 205, 514, 348, 437, 0.617, 0.572, 0.315, 21.8, 6.5, 4.5, 3.5);
