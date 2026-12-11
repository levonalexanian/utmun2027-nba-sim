-- https://www.nba.com/stats/player/1642876
-- https://www.basketball-reference.com/players/t/thierad01.html
-- https://www.salaryswish.com/players/adou-thiero

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'adou-thiero', 1642876, 'Adou Thiero', 'SF', 'PF',
    79, 220, '2004-05-08', 'USA', 'Arkansas', 'Arkansas',
    2025, 36, 1, '1', 1272870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAL', 2025, 25, 0, 149, 47, 28, 9, 19, 10, 7, 2, 9, 19,
        16, 31, 1, 3, 14, 22, 0.578, 0.532, 0.146, 10.7, 0.2, -4.4, -0.1);
