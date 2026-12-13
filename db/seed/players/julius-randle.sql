-- https://www.nba.com/stats/player/203944
-- https://www.basketball-reference.com/players/r/randlju01.html
-- https://www.salaryswish.com/players/julius-randle

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'julius-randle', 203944, 'Julius Randle', 'PF', NULL,
    81, 250, '1994-11-29', 'USA', 'Kentucky', 'Kentucky',
    2014, 7, 12, '30', 30864198
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2021, 72, 72, 2544, 1447, 716, 125, 591, 370, 53, 39, 245, 205,
        512, 1246, 120, 390, 303, 401, 0.509, 0.459, 0.287, 15.7, 3.1, 0.5, 1.6),
    ('NYK', 2022, 77, 77, 2737, 1936, 767, 141, 626, 316, 49, 21, 216, 233,
        658, 1432, 218, 636, 402, 531, 0.581, 0.536, 0.295, 20.3, 8.1, 3.7, 3.9),
    ('NYK', 2023, 46, 46, 1630, 1102, 423, 99, 324, 229, 25, 12, 159, 125,
        395, 836, 76, 244, 236, 302, 0.569, 0.518, 0.299, 18.9, 3.8, 1.9, 1.6),
    ('MIN', 2024, 69, 69, 2226, 1288, 487, 144, 343, 323, 47, 16, 196, 175,
        455, 939, 108, 314, 270, 335, 0.593, 0.542, 0.250, 17.5, 6.2, 1.3, 1.8),
    ('MIN', 2025, 79, 79, 2610, 1667, 532, 132, 400, 398, 86, 18, 217, 223,
        580, 1207, 109, 346, 398, 496, 0.585, 0.526, 0.265, 18.4, 7.4, 1.5, 2.3);
