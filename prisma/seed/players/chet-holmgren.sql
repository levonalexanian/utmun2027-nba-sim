-- https://www.nba.com/stats/player/1631096
-- https://www.basketball-reference.com/players/h/holmgch01.html
-- https://www.salaryswish.com/players/chet-holmgren

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'chet-holmgren', 1631096, 'Chet Holmgren', 'PF', 'C',
    85, 208, '2002-05-01', 'USA', 'Gonzaga', 'Gonzaga',
    2022, 2, 3, '7', 13731368
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2023, 82, 82, 2413, 1357, 648, 129, 519, 200, 53, 190, 131, 197,
        505, 953, 129, 349, 218, 275, 0.632, 0.598, 0.216, 20.4, 8.9, 3.4, 3.3),
    ('OKC', 2024, 32, 32, 877, 479, 257, 48, 209, 63, 23, 71, 56, 72,
        167, 341, 44, 116, 101, 134, 0.599, 0.554, 0.220, 19.2, 3.2, 2.4, 1.0),
    ('OKC', 2025, 69, 69, 1997, 1181, 615, 130, 485, 115, 43, 131, 107, 158,
        434, 779, 88, 243, 225, 284, 0.653, 0.614, 0.219, 21.6, 9.1, 4.2, 3.1);
