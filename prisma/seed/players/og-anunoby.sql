-- https://www.basketball-reference.com/players/a/anunoog01.html
-- https://www.nba.com/stats/player/1628384
-- https://www.salaryswish.com/players/og-anunoby

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'og-anunoby', 1628384, 'OG Anunoby', 'PF', 'SF',
    79, 240, '1997-07-17', 'United Kingdom', 'Indiana', 'Indiana',
    2017, 23, 9, '8', 39568966
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2021, 48, 48, 1728, 822, 264, 74, 190, 125, 71, 25, 80, 131,
        309, 697, 115, 317, 89, 118, 0.549, 0.526, 0.205, 14.8, 3.7, 0.5, 1.1),
    ('TOR', 2022, 67, 67, 2386, 1124, 332, 95, 237, 131, 128, 50, 132, 200,
        421, 885, 142, 367, 140, 167, 0.586, 0.556, 0.195, 14.6, 4.7, 0.4, 1.5),
    ('TOT', 2023, 50, 50, 1702, 733, 208, 47, 161, 107, 68, 36, 81, 119,
        282, 577, 102, 267, 67, 89, 0.595, 0.577, 0.176, 12.8, 2.6, -0.6, 0.6),
    ('TOR', 2023, 27, 27, 900, 408, 106, 24, 82, 72, 28, 13, 43, 62,
        157, 321, 61, 163, 33, 46, 0.598, 0.584, 0.182, 12.6, 1.0, -1.6, 0.1),
    ('NYK', 2023, 23, 23, 802, 325, 102, 23, 79, 35, 40, 23, 38, 57,
        125, 256, 41, 104, 34, 43, 0.591, 0.568, 0.168, 13.0, 1.6, 0.6, 0.5),
    ('NYK', 2024, 74, 74, 2706, 1332, 358, 97, 261, 164, 110, 65, 102, 172,
        489, 1027, 171, 460, 183, 226, 0.591, 0.559, 0.197, 15.4, 6.5, 0.7, 1.9),
    ('NYK', 2025, 67, 67, 2224, 1118, 351, 85, 266, 145, 104, 48, 123, 164,
        389, 804, 157, 407, 183, 221, 0.620, 0.581, 0.197, 15.8, 6.3, 2.0, 2.3);
