-- https://www.nba.com/stats/player/1631217?PerMode=Totals
-- https://www.basketball-reference.com/players/d/diabamo01.html
-- https://www.salaryswish.com/players/moussa-diabate

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'moussa-diabate', 1631217, 'Moussa Diabaté', 'C', 'PF',
    82, 210, '2002-01-21', 'France', 'Michigan', 'Michigan',
    2022, 43, 4, '14', 2270735
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2022, 22, 1, 195, 59, 50, 31, 19, 4, 7, 8, 9, 15,
        24, 47, 1, 2, 10, 16, 0.546, 0.521, 0.141, 14.2, 0.4, -2.8, 0.0),
    ('LAC', 2023, 11, 0, 64, 29, 24, 15, 9, 4, 5, 1, 2, 4,
        10, 19, 0, 0, 9, 14, 0.576, 0.526, 0.186, 24.7, 0.3, 3.5, 0.1),
    ('CHA', 2024, 71, 8, 1241, 403, 438, 187, 251, 56, 46, 40, 61, 109,
        167, 280, 0, 6, 69, 116, 0.609, 0.596, 0.134, 16.5, 3.2, -1.9, 0.0),
    ('CHA', 2025, 73, 47, 1899, 575, 635, 273, 362, 141, 56, 72, 73, 176,
        229, 363, 1, 2, 116, 176, 0.653, 0.632, 0.114, 17.2, 7.4, 1.7, 1.8);
