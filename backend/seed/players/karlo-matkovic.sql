-- https://www.nba.com/stats/player/1631255
-- https://www.basketball-reference.com/players/m/matkoka01.html
-- https://www.salaryswish.com/players/karlo-matkovic
-- https://www.nba.com/pelicans/news/two-years-after-being-drafted-karlo-matkovic-joins-pelicans-on-standard-nba-contract

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'karlo-matkovic', 1631255, 'Karlo Matković', 'PF', NULL,
    82, 231, '2001-03-30', 'Bosnia and Herzegovina', 'Birmingham Squadron',
    2022, 52, 2, '17', 1830377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2024, 42, 7, 791, 325, 209, 64, 145, 46, 22, 41, 43, 106,
        135, 235, 21, 66, 34, 44, 0.639, 0.619, 0.159, 15.6, 1.6, -2, 0),
    ('NOP', 2025, 62, 2, 912, 352, 229, 72, 157, 50, 25, 54, 34, 105,
        142, 235, 38, 90, 30, 41, 0.696, 0.685, 0.131, 16.5, 2.7, 0.7, 0.6);
