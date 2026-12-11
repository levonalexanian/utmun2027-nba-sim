-- https://www.nba.com/stats/player/1627826
-- https://www.basketball-reference.com/players/z/zubaciv01.html
-- https://www.salaryswish.com/players/ivica-zubac

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ivica-zubac', 1627826, 'Ivica Zubac', 'C', NULL,
    84, 240, '1997-03-18', 'Croatia', NULL, 'Mega Basket',
    2016, 32, 10, '40', 18102000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2021, 76, 76, 1852, 785, 644, 217, 427, 120, 36, 77, 114, 203,
        310, 495, 0, 0, 165, 227, 0.660, 0.626, 0.168, 19.2, 7.2, 0.7, 1.3),
    ('LAC', 2022, 76, 76, 2170, 818, 756, 236, 520, 77, 29, 98, 117, 219,
        326, 514, 0, 2, 166, 238, 0.661, 0.634, 0.148, 16.7, 6.7, -0.9, 0.6),
    ('LAC', 2023, 68, 68, 1794, 794, 626, 196, 430, 93, 22, 83, 79, 180,
        337, 519, 0, 0, 120, 166, 0.671, 0.649, 0.164, 19.3, 6.8, 0.8, 1.3),
    ('LAC', 2024, 80, 80, 2624, 1340, 1010, 300, 710, 214, 55, 90, 127, 168,
        592, 942, 0, 0, 156, 236, 0.641, 0.628, 0.195, 22.3, 11.7, 3.1, 3.4),
    ('TOT', 2025, 48, 47, 1446, 677, 509, 162, 347, 105, 18, 40, 86, 112,
        288, 482, 0, 0, 101, 142, 0.622, 0.598, 0.192, 18.6, 4.2, -0.3, 0.6),
    ('LAC', 2025, 43, 42, 1328, 619, 473, 148, 325, 96, 16, 36, 82, 104,
        263, 429, 0, 0, 93, 132, 0.635, 0.613, 0.190, 18.8, 4, 0.1, 0.7),
    ('IND', 2025, 5, 5, 118, 58, 36, 14, 22, 9, 2, 4, 4, 8,
        25, 53, 0, 0, 8, 10, 0.505, 0.472, 0.221, 16.2, 0.2, -4.5, -0.1);
