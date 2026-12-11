-- https://www.nba.com/stats/player/1642269
-- https://www.basketball-reference.com/players/c/cartede02.html
-- https://www.salaryswish.com/players/devin-carter

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'devin-carter', 1642269, 'Devin Carter', 'PG', 'SG',
    74, 195, '2002-03-18', 'USA', 'Providence', 'Providence',
    2024, 13, 2, '22', 4823720
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAC', 2024, 36, 0, 396, 138, 76, 19, 57, 41, 21, 4, 18, 39,
        47, 127, 18, 61, 26, 44, 0.471, 0.441, 0.179, 10.8, 0.4, -3.2, -0.1),
    ('SAC', 2025, 38, 12, 700, 339, 125, 36, 89, 101, 34, 9, 54, 50,
        121, 292, 30, 114, 67, 94, 0.508, 0.466, 0.235, 13.8, 0.2, -2.6, -0.1);
