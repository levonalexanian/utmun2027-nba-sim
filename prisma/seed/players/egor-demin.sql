-- https://www.basketball-reference.com/players/d/demineg01.html
-- https://www.nba.com/stats/player/1642856
-- https://www.salaryswish.com/players/egor-demin

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'egor-demin', 1642856, 'Egor Dëmin', 'PG', 'SF',
    80, 200, '2006-03-03', 'Russia', 'BYU', 'BYU',
    2025, 8, 1, '8', 6889200
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2025, 52, 45, 1308, 536, 165, 21, 144, 173, 42, 17, 86, 93,
        179, 449, 124, 322, 54, 65, 0.561, 0.537, 0.188, 11.3, 0.9, -1.6, 0.1);
