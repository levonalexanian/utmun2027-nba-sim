-- https://www.nba.com/stats/player/1629312
-- https://www.basketball-reference.com/players/h/highsha01.html
-- https://www.salaryswish.com/players/haywood-highsmith
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/haywood-highsmith/1083019/
-- https://statsdmz.nba.com/pdfs/20260412/20260412_PHXOKC_book.pdf#page=1

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'haywood-highsmith', 1629312, 'Haywood Highsmith', 'SF', NULL,
    77, 220, '1996-12-09', 'USA', 'Wheeling Jesuit', 'Delaware Blue Coats',
    NULL, NULL, 6, '19', 6443984
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2021, 19, 1, 163, 43, 26, 10, 16, 6, 2, 3, 3, 13,
        16, 46, 9, 28, 2, 5, 0.446, 0.446, 0.140, 7, 0.1, -4.6, -0.1),
    ('MIA', 2022, 54, 11, 969, 236, 188, 57, 131, 43, 36, 17, 45, 82,
        93, 216, 37, 109, 13, 28, 0.517, 0.516, 0.125, 8.5, 0.9, -3.1, -0.3),
    ('MIA', 2023, 66, 26, 1366, 405, 210, 65, 145, 70, 53, 30, 34, 117,
        153, 329, 76, 192, 23, 36, 0.587, 0.581, 0.124, 11.1, 3.1, -0.7, 0.5),
    ('MIA', 2024, 74, 42, 1818, 478, 252, 72, 180, 112, 68, 37, 54, 164,
        179, 391, 89, 233, 31, 43, 0.583, 0.572, 0.113, 9.9, 3.3, -1.9, 0.1),
    ('PHX', 2025, 7, 0, 91, 38, 13, 6, 7, 7, 4, 0, 0, 9,
        12, 23, 8, 14, 6, 7, 0.729, 0.696, 0.122, 17.6, 0.5, 3.8, 0.1);
