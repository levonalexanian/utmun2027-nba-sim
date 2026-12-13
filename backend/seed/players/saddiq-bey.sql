-- https://www.nba.com/stats/player/1630180
-- https://www.basketball-reference.com/players/b/beysa01.html
-- https://www.salaryswish.com/players/saddiq-bey

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'saddiq-bey', 1630180, 'Saddiq Bey', 'SF', NULL,
    80, 215, '1999-04-09', 'USA', 'Villanova', 'Villanova',
    2020, 19, 5, '41', 6118644
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2021, 82, 82, 2704, 1321, 441, 107, 334, 233, 73, 16, 96, 128,
        450, 1136, 211, 610, 210, 254, 0.529, 0.489, 0.213, 14, 4, -0.3, 1.2),
    ('TOT', 2022, 77, 37, 2129, 1062, 362, 98, 264, 118, 70, 13, 71, 123,
        353, 836, 151, 418, 205, 238, 0.564, 0.513, 0.202, 14.6, 3.9, -0.3, 0.9),
    ('ATL', 2022, 25, 7, 629, 291, 120, 39, 81, 34, 20, 1, 17, 37,
        108, 230, 50, 125, 25, 29, 0.599, 0.578, 0.174, 15.2, 1.6, 0.5, 0.4),
    ('DET', 2022, 52, 30, 1500, 771, 242, 59, 183, 84, 50, 12, 54, 86,
        245, 606, 101, 293, 180, 209, 0.552, 0.488, 0.213, 14.3, 2.3, -0.7, 0.5),
    ('ATL', 2023, 63, 51, 2062, 863, 411, 167, 244, 92, 51, 11, 54, 88,
        290, 697, 113, 358, 170, 203, 0.549, 0.497, 0.170, 13.1, 3.5, -1.8, 0.1),
    ('NOP', 2025, 72, 64, 2246, 1271, 400, 121, 279, 182, 68, 7, 68, 95,
        436, 967, 151, 412, 248, 295, 0.579, 0.529, 0.216, 17.1, 5.4, 0.5, 1.4);
