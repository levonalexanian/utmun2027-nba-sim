-- https://www.basketball-reference.com/players/s/smithma02.html
-- https://www.nba.com/stats/player/1641869
-- https://www.salaryswish.com/players/malachi-smith
-- https://longisland.gleague.nba.com/news/malachi-smith-signs-10-day-contract-with-brooklyn-nets

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'malachi-smith', 1641869, 'Malachi Smith', 'SG', NULL,
    76, 205, '1999-12-06', 'USA', 'Gonzaga', 'Long Island Nets',
    NULL, NULL, 1, '18', 254794
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2025, 15, 4, 359, 124, 51, 12, 39, 49, 12, 4, 14, 13,
        48, 99, 20, 46, 8, 8, 0.605, 0.586, 0.142, 13.7, 0.7, -0.8, 0.1);
