-- https://www.nba.com/stats/player/1629014
-- https://www.basketball-reference.com/players/s/simonan01.html
-- https://www.salaryswish.com/players/anfernee-simons
-- https://www.nba.com/sixers/news/philadelphia-76ers-sign-anfernee-simons

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'anfernee-simons', 1629014, 'Anfernee Simons', 'SG', NULL,
    75, 200, '1999-06-08', 'USA', NULL, 'IMG Academy',
    2018, 24, 8, '22', 27678571
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2021, 57, 30, 1681, 988, 151, 26, 125, 221, 30, 6, 115, 110,
        353, 797, 179, 442, 103, 116, 0.583, 0.555, 0.248, 15.3, 1.9, -0.7, 0.5),
    ('POR', 2022, 62, 62, 2171, 1306, 161, 18, 143, 253, 42, 14, 128, 142,
        467, 1045, 212, 562, 160, 179, 0.581, 0.548, 0.251, 14.8, 2.5, -1.1, 0.5),
    ('POR', 2023, 46, 46, 1582, 1039, 167, 22, 145, 255, 23, 5, 126, 98,
        360, 837, 156, 405, 163, 178, 0.568, 0.523, 0.280, 15.9, 2.2, 0.2, 0.8),
    ('POR', 2024, 70, 70, 2292, 1348, 189, 25, 164, 337, 60, 5, 143, 117,
        479, 1125, 215, 593, 175, 194, 0.557, 0.521, 0.246, 14.9, 4.2, -0.1, 1.1),
    ('TOT', 2025, 55, 5, 1372, 785, 135, 31, 104, 134, 27, 8, 68, 94,
        285, 648, 146, 379, 69, 77, 0.576, 0.552, 0.236, 14.4, 2.9, -0.1, 0.7),
    ('BOS', 2025, 49, 0, 1202, 694, 118, 26, 92, 116, 27, 6, 55, 82,
        250, 568, 130, 329, 64, 72, 0.579, 0.555, 0.237, 15, 2.9, 0.6, 0.8),
    ('CHI', 2025, 6, 5, 170, 91, 17, 5, 12, 18, 0, 2, 13, 12,
        35, 80, 16, 50, 5, 5, 0.554, 0.538, 0.233, 10.2, -0.1, -5, -0.1);
