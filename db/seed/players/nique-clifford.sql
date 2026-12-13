-- https://www.nba.com/stats/player/1642363
-- https://www.basketball-reference.com/players/c/cliffni01.html
-- https://www.salaryswish.com/players/nique-clifford

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'nique-clifford', 1642363, 'Nique Clifford', 'SG', 'SF',
    77, 175, '2002-02-09', 'USA', 'Colorado State', 'Colorado State',
    2025, 24, 1, '5', 3008120
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAC', 2025, 75, 28, 1882, 645, 282, 65, 217, 179, 68, 24, 116, 156,
        249, 596, 77, 231, 70, 97, 0.505, 0.482, 0.170, 9, -0.6, -4.9, -1.4);
