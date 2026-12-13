-- https://www.nba.com/stats/player/1629680
-- https://www.basketball-reference.com/players/t/thybuma01.html
-- https://www.salaryswish.com/players/matisse-thybulle

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'matisse-thybulle', 1629680, 'Matisse Thybulle', 'SG', NULL,
    77, 202, '1997-03-04', 'USA', 'Washington', 'Washington',
    2019, 20, 7, '4', 11550000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2021, 66, 50, 1685, 379, 151, 42, 109, 75, 115, 71, 39, 158,
        150, 300, 45, 144, 34, 43, 0.594, 0.575, 0.095, 11.2, 3.7, 1.1, 1.3),
    ('TOT', 2022, 71, 28, 1200, 293, 140, 40, 100, 53, 83, 32, 24, 113,
        110, 253, 54, 148, 19, 28, 0.552, 0.542, 0.106, 10.5, 2.1, -0.5, 0.4),
    ('PHI', 2022, 49, 6, 591, 130, 63, 20, 43, 23, 45, 14, 8, 65,
        50, 116, 21, 63, 9, 12, 0.536, 0.522, 0.098, 10.0, 1.3, 0.1, 0.3),
    ('POR', 2022, 22, 22, 609, 163, 77, 20, 57, 30, 38, 18, 16, 48,
        60, 137, 33, 85, 10, 16, 0.566, 0.558, 0.114, 11.0, 0.9, -1.2, 0.1),
    ('POR', 2023, 65, 19, 1487, 354, 136, 30, 106, 90, 113, 49, 40, 93,
        126, 317, 80, 231, 22, 29, 0.537, 0.524, 0.106, 10.4, 2.2, 0.6, 0.9),
    ('POR', 2024, 15, 5, 312, 112, 52, 14, 38, 28, 33, 9, 13, 14,
        42, 88, 21, 48, 7, 15, 0.592, 0.597, 0.144, 17.0, 0.9, 5.0, 0.6),
    ('POR', 2025, 30, 0, 480, 174, 59, 17, 42, 27, 60, 16, 28, 43,
        58, 134, 37, 93, 21, 25, 0.600, 0.571, 0.147, 14.5, 1.3, 4.4, 0.8);
