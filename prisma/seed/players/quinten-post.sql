-- https://www.nba.com/stats/player/1642366
-- https://www.basketball-reference.com/players/p/postqu01.html
-- https://www.salaryswish.com/players/quinten-post

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'quinten-post', 1642366, 'Quinten Post', 'C', 'PF',
    84, 238, '2000-03-21', 'Netherlands', 'Boston College', 'Boston College',
    2024, 52, 2, '21', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('GSW', 2024, 42, 14, 686, 340, 148, 35, 113, 56, 16, 18, 33, 83,
        123, 274, 73, 179, 21, 27, 0.595, 0.582, 0.196, 14.2, 1.7, 0.1, 0.4),
    ('GSW', 2025, 67, 35, 1159, 513, 269, 68, 201, 94, 26, 35, 56, 125,
        193, 439, 93, 277, 34, 43, 0.560, 0.546, 0.188, 13, 1.9, -1.1, 0.3);
