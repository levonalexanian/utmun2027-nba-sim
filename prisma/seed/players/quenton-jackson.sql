-- https://www.nba.com/stats/player/1631245
-- https://www.basketball-reference.com/players/j/jacksqu01.html
-- https://www.salaryswish.com/players/quenton-jackson
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/quenton-jackson/1195699/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'quenton-jackson', 1631245, 'Quenton Jackson', 'PG', NULL,
    76, 173, '1998-09-15', 'USA', 'Texas A&M', 'Capital City Go-Go',
    2022, NULL, 4, '29', 1022998
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2022, 9, 0, 135, 56, 8, 2, 6, 15, 4, 1, 4, 10,
        19, 42, 1, 12, 17, 22, 0.542, 0.464, 0.179, 12.2, 0.2, -5.1, -0.1),
    ('IND', 2023, 3, 0, 11, 2, 4, 0, 4, 2, 1, 0, 0, 1,
        0, 1, 0, 0, 2, 2, 0.532, 0.000, 0.072, 16.1, 0, 3.3, 0),
    ('IND', 2024, 28, 7, 381, 162, 44, 14, 30, 53, 21, 5, 16, 43,
        58, 122, 15, 40, 31, 40, 0.580, 0.537, 0.177, 14.7, 1, -0.3, 0.2),
    ('IND', 2025, 49, 19, 897, 448, 114, 28, 86, 140, 31, 6, 62, 82,
        154, 328, 42, 118, 98, 119, 0.589, 0.534, 0.209, 14.4, 1.4, -1.8, 0);
