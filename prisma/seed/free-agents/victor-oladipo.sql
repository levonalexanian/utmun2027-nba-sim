-- https://www.nba.com/stats/player/203506
-- https://www.basketball-reference.com/players/o/oladivi01.html
-- https://www.salaryswish.com/players/victor-oladipo
-- https://sports.yahoo.com/nba/article/veteran-guard-victor-oladipo-to-hold-pro-day-in-hopes-of-nba-return-190539110.html

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'victor-oladipo', 203506, 'Victor Oladipo', 'SG', NULL,
    75, 213, '1992-05-04', 'USA', 'Indiana', NULL,
    2013, 2, 11, NULL
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2021, 8, 1, 173, 99, 23, 3, 20, 28, 5, 1, 16, 13,
        35, 73, 15, 36, 14, 19, 0.6084, 0.5822, 0.251, 16.8, 0.4, 1.3, 0.1),
    ('MIA', 2022, 42, 2, 1106, 449, 128, 16, 112, 146, 57, 12, 87, 99,
        160, 403, 70, 212, 59, 79, 0.5128, 0.4839, 0.211, 10.6, 0.6, -2.1, 0);
