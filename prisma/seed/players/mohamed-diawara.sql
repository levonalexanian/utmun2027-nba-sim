-- https://www.basketball-reference.com/players/d/diawamo01.html
-- https://www.nba.com/stats/player/1642885
-- https://www.salaryswish.com/players/mohamed-diawara
-- https://www.nba.com/knicks/news/new-york-knicks-re-sign-mohamed-diawara

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'mohamed-diawara', 1642885, 'Mohamed Diawara', 'SF', 'PF',
    81, 225, '2005-04-29', 'France', 'Cholet Basket',
    2025, 51, 1, '51', 1272870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2025, 69, 7, 634, 246, 94, 15, 79, 53, 17, 6, 30, 50,
        90, 213, 48, 130, 18, 24, 0.550, 0.535, 0.171, 10.3, 0.9, -1.7, 0.0);
