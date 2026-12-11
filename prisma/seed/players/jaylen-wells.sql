-- https://www.nba.com/stats/player/1642377
-- https://www.basketball-reference.com/players/w/wellsja01.html
-- https://www.salaryswish.com/players/jaylen-wells
-- https://s3.grizzliesapp.com/assets/media_guides/25-26/MG_25-26_MediaGuide.pdf#page=54

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jaylen-wells', 1642377, 'Jaylen Wells', 'SG', NULL,
    79, 206, '2003-08-26', 'USA', 'Washington State', 'Washington State',
    2024, 39, 2, '0', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2024, 79, 74, 2043, 823, 268, 87, 181, 135, 44, 8, 69, 146,
        287, 676, 138, 392, 111, 135, 0.560, 0.527, 0.159, 10.5, 3.5, -2.2, -0.1),
    ('MEM', 2025, 69, 69, 1821, 865, 220, 61, 159, 111, 61, 9, 74, 148,
        301, 698, 129, 365, 134, 171, 0.559, 0.524, 0.193, 11.5, 1.6, -3.1, -0.5);
