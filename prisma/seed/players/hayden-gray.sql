-- https://www.nba.com/stats/player/1643060
-- https://www.basketball-reference.com/players/g/grayha01.html
-- https://www.salaryswish.com/players/hayden-gray

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'hayden-gray', 1643060, 'Hayden Gray', 'SG', 'PG',
    76, 190, '2003-05-11', 'USA', 'UC San Diego', 'Maine Celtics',
    NULL, NULL, 1, '26', 14631
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2025, 1, 0, 25, 6, 0, 0, 0, 1, 1, 1, 1, 0,
        2, 3, 0, 1, 2, 2, 0.773, 0.667, 0.080, 9.4, 0.0, -5.5, 0.0);
