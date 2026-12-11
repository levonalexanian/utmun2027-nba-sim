-- https://www.nba.com/stats/player/203937
-- https://www.basketball-reference.com/players/a/anderky01.html
-- https://www.salaryswish.com/players/kyle-anderson
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/kyle-anderson/697720/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kyle-anderson', 203937, 'Kyle Anderson', 'SF', 'PF',
    80, 230, '1993-09-20', 'USA', 'UCLA', 'UCLA',
    2014, 30, 12, '12', 9198626
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MEM', 2021, 69, 11, 1484, 521, 368, 69, 299, 183, 77, 45, 71, 108,
        209, 469, 36, 109, 67, 105, 0.506, 0.484, 0.162, 14.4, 3.5, 1.2, 1.2),
    ('MIN', 2022, 69, 46, 1957, 647, 368, 66, 302, 335, 78, 63, 103, 146,
        252, 495, 43, 105, 100, 136, 0.583, 0.553, 0.144, 14.8, 5.1, 2.5, 2.2),
    ('MIN', 2023, 79, 10, 1782, 506, 273, 60, 213, 331, 71, 47, 91, 128,
        199, 433, 11, 48, 97, 137, 0.513, 0.472, 0.145, 12.7, 4.5, 1.1, 1.4),
    ('TOT', 2024, 61, 4, 1002, 357, 206, 53, 153, 145, 40, 33, 37, 81,
        142, 303, 25, 70, 48, 65, 0.538, 0.510, 0.159, 15.1, 2.8, 1.5, 0.9),
    ('GSW', 2024, 36, 3, 541, 189, 110, 27, 83, 81, 26, 20, 20, 40,
        76, 169, 19, 52, 18, 27, 0.522, 0.506, 0.157, 14.8, 1.5, 2.3, 0.6),
    ('MIA', 2024, 25, 1, 461, 168, 96, 26, 70, 64, 14, 13, 17, 41,
        66, 134, 6, 18, 30, 38, 0.557, 0.515, 0.161, 15.3, 1.3, 0.6, 0.3),
    ('TOT', 2025, 43, 5, 853, 266, 150, 42, 108, 126, 45, 26, 39, 96,
        107, 202, 4, 11, 48, 68, 0.573, 0.540, 0.132, 13.7, 1.9, 0.4, 0.5),
    ('UTA', 2025, 20, 0, 401, 142, 66, 19, 47, 61, 23, 10, 17, 46,
        57, 109, 3, 5, 25, 38, 0.565, 0.537, 0.146, 14.2, 0.7, -0.3, 0.2),
    ('MEM', 2025, 4, 3, 89, 37, 14, 3, 11, 3, 6, 4, 7, 12,
        15, 19, 1, 1, 6, 8, 0.821, 0.816, 0.138, 15.1, 0.2, -1.1, 0),
    ('MIN', 2025, 19, 2, 363, 87, 70, 20, 50, 62, 16, 12, 15, 38,
        35, 74, 0, 5, 17, 22, 0.520, 0.473, 0.115, 12.7, 1, 1.6, 0.3);
