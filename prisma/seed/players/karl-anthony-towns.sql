-- https://www.basketball-reference.com/players/t/townska01.html
-- https://www.nba.com/stats/player/1626157
-- https://www.salaryswish.com/players/karl-anthony-towns

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'karl-anthony-towns', 1626157, 'Karl-Anthony Towns', 'C', 'PF',
    84, 248, '1995-11-15', 'Dominican Republic', 'Kentucky', 'Kentucky',
    2015, 1, 11, '32', 53142264
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2021, 74, 74, 2476, 1818, 727, 194, 533, 269, 72, 83, 226, 267,
        642, 1214, 150, 366, 384, 467, 0.640, 0.591, 0.278, 24.1, 10.3, 5.0, 4.4),
    ('MIN', 2022, 29, 29, 957, 602, 236, 48, 188, 140, 20, 17, 86, 111,
        212, 428, 60, 164, 118, 135, 0.618, 0.565, 0.256, 18.8, 2.7, 3.0, 1.2),
    ('MIN', 2023, 62, 62, 2026, 1349, 515, 94, 421, 189, 43, 41, 177, 204,
        479, 951, 136, 327, 255, 292, 0.625, 0.575, 0.274, 18.8, 6.3, 2.5, 2.3),
    ('NYK', 2024, 72, 72, 2517, 1759, 920, 212, 708, 222, 71, 50, 192, 249,
        639, 1215, 142, 338, 339, 409, 0.630, 0.584, 0.274, 23.4, 10.1, 3.6, 3.5),
    ('NYK', 2025, 75, 75, 2322, 1504, 889, 233, 656, 226, 65, 40, 187, 255,
        517, 1032, 113, 307, 357, 416, 0.619, 0.556, 0.259, 22.0, 9.5, 3.3, 3.1);
