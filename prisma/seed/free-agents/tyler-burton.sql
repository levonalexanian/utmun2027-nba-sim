INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'tyler-burton', 1631174, 'Tyler Burton', 'SF', NULL,
    79, 215, '2000-02-11', 'USA', 'Villanova', 'Memphis Hustle',
    2024, NULL, 1, 146306
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2025, 12, 0, 307, 129, 50, 8, 42, 12, 11, 4, 11, 31,
        42, 112, 22, 66, 23, 27, 0.5207, 0.4732, 0.183, 9.5, 0.1, -5.3, -0.3);
