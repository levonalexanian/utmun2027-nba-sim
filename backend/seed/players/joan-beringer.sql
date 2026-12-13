-- https://www.nba.com/stats/player/1642866
-- https://www.basketball-reference.com/players/b/berinjo01.html
-- https://www.salaryswish.com/players/joan-beringer
-- https://www.nba.com/draft/2025/draft-board

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'joan-beringer', 1642866, 'Joan Beringer', 'C', 'PF',
    83, 230, '2006-11-11', 'France', NULL, 'Cedevita Olimpija',
    2025, 17, 1, '19', 3788580
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2025, 40, 3, 314, 156, 92, 45, 47, 12, 7, 26, 11, 47,
        65, 98, 0, 0, 26, 37, 0.683, 0.663, 0.168, 21.3, 1.5, 0.4, 0.2);
