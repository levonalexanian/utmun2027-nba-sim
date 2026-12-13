-- https://www.nba.com/stats/player/1642260
-- https://www.basketball-reference.com/players/t/topicni01.html
-- https://www.salaryswish.com/players/nikola-topic

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'nikola-topic', 1642260, 'Nikola Topić', 'PG', NULL,
    78, 200, '2005-08-10', 'Serbia', 'Crvena zvezda',
    2024, 12, 1, '44', 3839933
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2025, 10, 2, 160, 52, 19, 7, 12, 44, 5, 0, 25, 13,
        22, 51, 6, 15, 2, 5, 0.489, 0.490, 0.212, 8.1, 0.0, -8.4, -0.3);
