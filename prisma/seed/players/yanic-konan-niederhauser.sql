-- https://www.nba.com/stats/player/1642949
-- https://www.basketball-reference.com/players/k/konanya01.html
-- https://www.salaryswish.com/players/yanic-niederhauser

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'yanic-konan-niederhauser', 1642949, 'Yanic Konan Niederhäuser', 'C', NULL,
    83, 242, '2003-03-14', 'Switzerland', 'Penn State', 'Penn State',
    2025, 30, 1, '14', 2643800
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2025, 41, 0, 424, 176, 117, 37, 80, 12, 5, 30, 23, 66,
        64, 100, 1, 5, 47, 62, 0.691, 0.645, 0.157, 16.4, 1.3, -2.2, 0);
