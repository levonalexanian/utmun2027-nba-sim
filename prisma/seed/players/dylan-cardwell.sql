-- https://www.nba.com/stats/player/1642928
-- https://www.basketball-reference.com/players/c/cardwdy01.html
-- https://www.salaryswish.com/players/dylan-cardwell
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/dylan-cardwell/1251665/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dylan-cardwell', 1642928, 'Dylan Cardwell', 'C', 'PF',
    82, 255, '2001-12-16', 'USA', 'Auburn', 'Auburn',
    NULL, NULL, 1, '32', 1218461
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAC', 2025, 44, 1, 907, 238, 332, 147, 185, 62, 30, 67, 39, 161,
        105, 179, 2, 4, 26, 51, 0.591, 0.592, 0.113, 15.8, 2.3, -1.9, 0);
