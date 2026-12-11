-- https://www.nba.com/stats/player/1631120
-- https://www.basketball-reference.com/players/d/davisjd01.html
-- https://www.salaryswish.com/players/jd-davison

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jd-davison', 1631120, 'JD Davison', 'PG', 'SG',
    73, 195, '2002-10-03', 'USA', 'Alabama', 'Alabama',
    2022, 53, 4, '4', 696519
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2022, 12, 0, 66, 19, 9, 2, 7, 11, 2, 2, 4, 5,
        8, 19, 2, 7, 1, 2, 0.478, 0.474, 0.158, 10.1, 0.1, -4.2, 0),
    ('BOS', 2023, 8, 0, 39, 16, 10, 2, 8, 10, 1, 1, 2, 4,
        5, 12, 3, 7, 3, 4, 0.581, 0.542, 0.176, 18.8, 0.2, 3.3, 0.1),
    ('BOS', 2024, 16, 0, 93, 33, 13, 2, 11, 13, 5, 1, 13, 2,
        12, 34, 4, 18, 5, 7, 0.445, 0.412, 0.236, 6.5, -0.2, -6.2, -0.1),
    ('HOU', 2025, 28, 0, 218, 69, 34, 3, 31, 35, 6, 6, 7, 17,
        24, 64, 8, 32, 13, 19, 0.477, 0.438, 0.153, 11.4, 0.5, -1.1, 0);
