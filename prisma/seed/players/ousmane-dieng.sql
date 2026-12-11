-- https://www.nba.com/stats/player/1631172
-- https://www.basketball-reference.com/players/d/diengou01.html
-- https://www.salaryswish.com/players/ousmane-dieng

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ousmane-dieng', 1631172, 'Ousmane Dieng', 'PF', 'C',
    81, 185, '2003-05-21', 'France', NULL, 'New Zealand Breakers',
    2022, 11, 4, '21', 6670882
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2022, 39, 1, 569, 193, 105, 19, 86, 46, 14, 7, 26, 42,
        76, 181, 26, 98, 15, 23, 0.505, 0.492, 0.159, 9.3, 0.4, -3.6, -0.2),
    ('OKC', 2023, 33, 0, 365, 133, 51, 10, 41, 37, 8, 5, 19, 22,
        49, 116, 21, 70, 14, 16, 0.540, 0.513, 0.169, 10.1, 0.4, -3, -0.1),
    ('OKC', 2024, 37, 1, 405, 142, 81, 18, 63, 31, 17, 7, 18, 33,
        54, 125, 23, 71, 11, 16, 0.538, 0.524, 0.157, 11.5, 0.9, -0.9, 0.1),
    ('TOT', 2025, 57, 20, 1099, 431, 180, 29, 151, 136, 25, 17, 75, 78,
        168, 398, 63, 185, 32, 45, 0.516, 0.501, 0.197, 10.2, 0.3, -3.8, -0.5),
    ('OKC', 2025, 27, 0, 295, 100, 42, 8, 34, 28, 2, 7, 8, 22,
        38, 91, 18, 49, 6, 6, 0.534, 0.516, 0.149, 10, 0.6, -1.4, 0.1),
    ('MIL', 2025, 30, 20, 804, 331, 138, 21, 117, 108, 23, 10, 67, 56,
        130, 307, 45, 136, 26, 39, 0.511, 0.497, 0.215, 10.3, -0.3, -4.6, -0.5);
