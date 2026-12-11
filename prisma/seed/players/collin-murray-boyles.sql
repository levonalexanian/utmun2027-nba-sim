-- https://www.basketball-reference.com/players/m/murraco01.html
-- https://www.nba.com/stats/player/1642867
-- https://www.salaryswish.com/players/collin-murray-boyles

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'collin-murray-boyles', 1642867, 'Collin Murray-Boyles', 'PF', NULL,
    79, 245, '2005-06-10', 'USA', 'South Carolina', 'South Carolina',
    2025, 9, 1, '12', 6232520
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2025, 57, 22, 1246, 484, 285, 133, 152, 106, 52, 53, 59, 147,
        198, 342, 17, 50, 71, 108, 0.621, 0.604, 0.155, 16.4, 4.0, 1.0, 1.0);
