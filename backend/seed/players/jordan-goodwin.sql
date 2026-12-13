-- https://www.nba.com/stats/player/1630692
-- https://www.basketball-reference.com/players/g/goodwjo01.html
-- https://www.salaryswish.com/players/jordan-goodwin

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jordan-goodwin', 1630692, 'Jordan Goodwin', 'PG', 'SG',
    75, 215, '1998-10-23', 'USA', 'St. Louis', 'Capital City Go-Go',
    NULL, NULL, 5, '23', 2349578
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2021, 2, 0, 6, 0, 1, 0, 1, 0, 0, 0, 0, 1,
        0, 3, 0, 1, 0, 0, 0.000, 0.000, 0.222, -20.4, -0.1, -34.1, 0),
    ('WAS', 2022, 62, 7, 1105, 407, 205, 57, 148, 168, 58, 26, 57, 95,
        158, 353, 38, 118, 53, 69, 0.531, 0.501, 0.173, 14.8, 2.2, 0.7, 0.8),
    ('TOT', 2023, 57, 12, 1056, 368, 253, 88, 165, 155, 48, 18, 56, 76,
        141, 382, 42, 141, 44, 59, 0.451, 0.424, 0.190, 12.6, 1.2, -1, 0.3),
    ('MEM', 2023, 17, 12, 497, 170, 136, 48, 88, 77, 25, 9, 27, 33,
        66, 189, 19, 61, 19, 30, 0.420, 0.399, 0.198, 12.7, 0.4, -1.2, 0.1),
    ('PHX', 2023, 40, 0, 558, 198, 117, 40, 77, 78, 23, 9, 29, 43,
        75, 193, 23, 80, 25, 29, 0.481, 0.448, 0.182, 12.5, 0.8, -0.9, 0.2),
    ('LAL', 2024, 29, 5, 543, 161, 112, 38, 74, 42, 30, 11, 26, 43,
        63, 144, 26, 68, 9, 11, 0.541, 0.528, 0.141, 12.1, 1, -0.8, 0.2),
    ('PHX', 2025, 70, 10, 1572, 609, 341, 138, 203, 151, 106, 14, 68, 133,
        229, 555, 112, 302, 39, 56, 0.525, 0.514, 0.175, 14.7, 3.9, 1.8, 1.5);
