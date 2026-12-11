-- https://www.nba.com/stats/player/1641739
-- https://www.basketball-reference.com/players/c/camarto01.html
-- https://www.salaryswish.com/players/toumani-camara

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'toumani-camara', 1641739, 'Toumani Camara', 'PF', NULL,
    79, 230, '2000-05-08', 'Belgium', 'Dayton', 'Dayton',
    2023, 52, 3, '33', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('POR', 2023, 70, 49, 1739, 527, 343, 139, 204, 87, 66, 33, 84, 174,
        197, 438, 58, 172, 75, 99, 0.547, 0.516, 0.138, 10.6, 2.0, -3.1, -0.5),
    ('POR', 2024, 78, 78, 2548, 882, 450, 173, 277, 175, 116, 50, 109, 230,
        328, 716, 135, 360, 91, 126, 0.572, 0.552, 0.144, 12.5, 5.2, -0.1, 1.2),
    ('POR', 2025, 82, 82, 2731, 1100, 421, 129, 292, 201, 94, 35, 144, 237,
        392, 891, 219, 592, 97, 137, 0.578, 0.563, 0.163, 11.3, 4.8, -1.0, 0.7);
