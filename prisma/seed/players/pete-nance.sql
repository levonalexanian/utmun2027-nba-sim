-- https://www.nba.com/stats/player/1631250
-- https://www.basketball-reference.com/players/n/nancepe01.html
-- https://www.salaryswish.com/players/pete-nance
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/pete-nance/1133861/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'pete-nance', 1631250, 'Pete Nance', 'PF', 'C',
    81, 225, '2000-02-19', 'USA', 'North Carolina', 'Cleveland Charge',
    2023, NULL, 3, '35', 1095439
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2023, 8, 0, 27, 3, 3, 0, 3, 0, 1, 0, 1, 2,
        1, 6, 1, 1, 0, 2, 0.218, 0.250, 0.129, -3.9, -0.1, -15.2, -0.1),
    ('TOT', 2024, 13, 1, 138, 38, 21, 5, 16, 10, 2, 2, 4, 17,
        14, 32, 9, 24, 1, 2, 0.578, 0.578, 0.117, 8.5, 0.2, -4.9, -0.1),
    ('PHI', 2024, 7, 0, 68, 15, 10, 2, 8, 3, 1, 0, 0, 10,
        5, 15, 4, 12, 1, 2, 0.472, 0.467, 0.102, 5.3, 0, -6.3, -0.1),
    ('MIL', 2024, 6, 1, 70, 23, 11, 3, 8, 7, 1, 2, 4, 7,
        9, 17, 5, 12, 0, 0, 0.676, 0.676, 0.132, 11.5, 0.1, -3.5, 0),
    ('MIL', 2025, 47, 6, 737, 254, 125, 27, 98, 48, 14, 14, 26, 62,
        100, 194, 50, 119, 4, 11, 0.639, 0.644, 0.135, 11.6, 1.1, -2.3, -0.1);
