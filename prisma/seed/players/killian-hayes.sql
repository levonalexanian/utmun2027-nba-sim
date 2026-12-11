-- https://www.nba.com/stats/player/1630165
-- https://www.basketball-reference.com/players/h/hayeski01.html
-- https://www.salaryswish.com/players/killian-hayes
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/killian-hayes/1257421/
-- https://statsdmz.nba.com/pdfs/20260412/20260412_SACPOR_book.pdf#page=1

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'killian-hayes', 1630165, 'Killian Hayes', 'PG', 'SG',
    76, 195, '2001-07-27', 'France', 'Ratiopharm Ulm',
    2020, 7, 6, '3', 751318
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2021, 66, 40, 1647, 453, 210, 36, 174, 277, 78, 35, 111, 183,
        176, 459, 44, 167, 57, 74, 0.461, 0.431, 0.157, 9.3, 0.5, -3.5, -0.6),
    ('DET', 2022, 76, 56, 2154, 786, 221, 28, 193, 470, 104, 28, 173, 219,
        307, 815, 80, 286, 92, 112, 0.455, 0.426, 0.205, 10.2, -0.5, -3.8, -1),
    ('DET', 2023, 42, 31, 1008, 289, 119, 11, 108, 205, 36, 20, 51, 75,
        117, 283, 22, 74, 33, 50, 0.474, 0.452, 0.151, 10.5, 0.7, -2.7, -0.2),
    ('BKN', 2024, 6, 5, 162, 54, 18, 5, 13, 31, 4, 4, 9, 13,
        18, 43, 8, 21, 10, 12, 0.559, 0.512, 0.155, 12.7, 0.3, -0.6, 0.1),
    ('SAC', 2025, 23, 3, 406, 127, 54, 4, 50, 81, 21, 4, 28, 36,
        42, 138, 17, 63, 26, 28, 0.422, 0.366, 0.187, 8.8, -0.3, -6, -0.4);
