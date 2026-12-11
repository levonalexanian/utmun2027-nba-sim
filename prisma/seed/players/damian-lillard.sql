-- https://www.nba.com/stats/player/203081
-- https://www.basketball-reference.com/players/l/lillada01.html
-- https://www.salaryswish.com/players/damian-lillard

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'damian-lillard', 203081, 'Damian Lillard', 'PG', NULL,
    74, 200, '1990-07-15', 'USA', 'Weber State', 'Weber State',
    2012, 6, 13, '0', 35415053
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2021, 29, 29, 1056, 695, 120, 13, 107, 212, 17, 11, 83, 37,
        222, 552, 92, 284, 159, 181, 0.550, 0.486, 0.293, 18.5, 1.7, 1.3, 0.9),
    ('POR', 2022, 58, 58, 2107, 1866, 277, 44, 233, 425, 50, 18, 191, 109,
        556, 1202, 244, 658, 510, 558, 0.645, 0.564, 0.338, 26.7, 9.0, 7.1, 4.9),
    ('MIL', 2023, 73, 73, 2578, 1775, 320, 36, 284, 508, 72, 18, 193, 134,
        541, 1277, 220, 622, 473, 514, 0.590, 0.510, 0.284, 19.6, 7.7, 2.1, 2.7),
    ('MIL', 2024, 58, 58, 2093, 1447, 272, 29, 243, 410, 70, 10, 162, 97,
        444, 992, 197, 524, 362, 393, 0.621, 0.547, 0.278, 21.3, 7.6, 4.0, 3.2);
