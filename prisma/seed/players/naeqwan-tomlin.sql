-- https://www.nba.com/stats/player/1641772
-- https://www.basketball-reference.com/players/t/tomlina01.html
-- https://www.salaryswish.com/players/naeqwan-tomlin
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/naeqwan-tomlin/1403628/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'naeqwan-tomlin', 1641772, 'Nae''Qwan Tomlin', 'PF', NULL,
    80, 210, '2000-12-19', 'USA', 'Memphis', 'Cleveland Charge',
    NULL, NULL, 2, '35', 1084904
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2024, 5, 1, 63, 36, 21, 9, 12, 2, 0, 1, 2, 9,
        13, 32, 2, 10, 8, 11, 0.489, 0.438, 0.261, 14.4, 0.1, -5.5, -0.1),
    ('CLE', 2025, 64, 3, 1004, 374, 186, 86, 100, 53, 41, 34, 29, 125,
        150, 314, 27, 115, 47, 61, 0.549, 0.521, 0.155, 12.9, 2.2, -2.1, 0);
