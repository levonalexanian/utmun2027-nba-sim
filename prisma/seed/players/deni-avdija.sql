-- https://www.nba.com/stats/player/1630166
-- https://www.basketball-reference.com/players/a/avdijde01.html
-- https://www.salaryswish.com/players/deni-avdija

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'deni-avdija', 1630166, 'Deni Avdija', 'SF', 'SG',
    80, 228, '2001-01-03', 'Israel', 'Maccabi Tel Aviv',
    2020, 9, 6, '8', 14375000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2021, 82, 8, 1984, 685, 425, 52, 373, 167, 59, 44, 87, 190,
        250, 579, 82, 259, 103, 136, 0.536, 0.503, 0.163, 11.6, 2.4, -1.7, 0.1),
    ('WAS', 2022, 76, 40, 2020, 697, 487, 74, 413, 211, 65, 29, 123, 209,
        253, 579, 69, 232, 122, 165, 0.535, 0.497, 0.167, 11.2, 2.3, -2.3, -0.1),
    ('WAS', 2023, 75, 75, 2257, 1102, 540, 84, 456, 286, 60, 36, 160, 185,
        406, 803, 88, 235, 202, 273, 0.597, 0.560, 0.202, 14.9, 3.2, -0.9, 0.6),
    ('POR', 2024, 72, 54, 2161, 1219, 522, 110, 412, 281, 71, 35, 196, 171,
        402, 844, 125, 342, 290, 372, 0.605, 0.550, 0.232, 17.7, 5.6, 2.1, 2.2),
    ('POR', 2025, 66, 66, 2199, 1598, 454, 74, 380, 442, 51, 41, 253, 168,
        492, 1064, 125, 393, 489, 610, 0.600, 0.521, 0.293, 20.3, 7.0, 4.3, 3.5);
