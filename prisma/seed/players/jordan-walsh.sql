-- https://www.basketball-reference.com/players/w/walshjo01.html
-- https://www.nba.com/stats/player/1641775
-- https://www.salaryswish.com/players/jordan-walsh

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jordan-walsh', 1641775, 'Jordan Walsh', 'PF', 'SF',
    78, 205, '2004-03-03', 'USA', 'Arkansas', 'Arkansas',
    2023, 38, 3, '27', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2023, 9, 1, 83, 15, 20, 5, 15, 5, 5, 1, 3, 11,
        6, 15, 2, 9, 1, 2, 0.472, 0.467, 0.099, 8.4, 0.2, -3.8, 0.0),
    ('BOS', 2024, 52, 1, 403, 82, 69, 23, 46, 19, 12, 11, 17, 30,
        30, 83, 15, 55, 7, 12, 0.464, 0.452, 0.115, 6.9, 0.4, -3.9, -0.2),
    ('BOS', 2025, 68, 25, 1212, 364, 272, 85, 187, 54, 49, 31, 35, 137,
        136, 267, 48, 125, 44, 57, 0.623, 0.599, 0.117, 13.1, 3.8, 0.2, 0.7);
