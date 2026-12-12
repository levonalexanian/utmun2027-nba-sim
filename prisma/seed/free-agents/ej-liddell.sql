INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'ej-liddell', 1630604, 'E.J. Liddell', 'PF', NULL,
    78, 240, '2000-12-18', 'USA', 'Ohio State', 'Ohio State',
    2022, 41, 3, 1343332
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2023, 8, 0, 23, 4, 5, 0, 5, 1, 2, 2, 2, 2,
        1, 6, 0, 5, 2, 2, 0.2907, 0.1667, 0.168, 4.3, 0, -4.7, 0),
    ('CHI', 2024, 12, 0, 53, 21, 9, 3, 6, 3, 1, 1, 2, 11,
        8, 15, 3, 10, 2, 2, 0.6612, 0.6333, 0.141, 11.1, 0.1, -4.1, 0),
    ('BKN', 2025, 26, 5, 349, 147, 69, 14, 55, 24, 6, 10, 15, 45,
        54, 111, 18, 52, 21, 26, 0.6003, 0.5676, 0.172, 12.6, 0.5, -3.3, -0.1);
