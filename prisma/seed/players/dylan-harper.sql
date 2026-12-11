-- https://www.nba.com/stats/player/1642844
-- https://www.basketball-reference.com/players/h/harpedy01.html
-- https://www.salaryswish.com/players/dylan-harper

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'dylan-harper', 1642844, 'Dylan Harper', 'SG', NULL,
    77, 215, '2006-03-02', 'USA', 'Rutgers', 'Rutgers',
    2025, 2, 1, '2', 12370320
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2025, 69, 4, 1558, 813, 234, 54, 180, 266, 54, 24, 99, 139,
        331, 656, 61, 178, 90, 119, 0.574, 0.551, 0.218, 16.2, 4.2, 1.4, 1.3);
