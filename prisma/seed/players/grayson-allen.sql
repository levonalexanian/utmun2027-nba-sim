-- https://www.nba.com/stats/player/1628960
-- https://www.basketball-reference.com/players/a/allengr01.html
-- https://www.salaryswish.com/players/grayson-allen

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'grayson-allen', 1628960, 'Grayson Allen', 'SG', NULL,
    75, 198, '1995-10-08', 'USA', 'Duke', 'Duke',
    2018, 21, 8, '8', 16875000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2021, 66, 61, 1805, 733, 222, 32, 190, 100, 46, 18, 43, 96,
        255, 569, 159, 389, 64, 74, 0.609, 0.588, 0.152, 12.7, 4.2, 0.4, 1.1),
    ('MIL', 2022, 72, 70, 1972, 750, 237, 61, 176, 163, 62, 14, 72, 117,
        245, 557, 146, 366, 114, 126, 0.612, 0.571, 0.146, 12.3, 5.1, 0.1, 1),
    ('PHX', 2023, 75, 74, 2513, 1014, 295, 48, 247, 227, 69, 45, 95, 157,
        340, 682, 205, 445, 129, 147, 0.679, 0.649, 0.145, 13.8, 6.9, 1.3, 2),
    ('PHX', 2024, 64, 7, 1544, 680, 194, 34, 160, 137, 54, 19, 75, 95,
        219, 489, 149, 350, 93, 114, 0.631, 0.600, 0.176, 13.7, 2.5, -0.3, 0.7),
    ('PHX', 2025, 51, 27, 1467, 841, 155, 37, 118, 195, 69, 13, 83, 117,
        269, 667, 159, 455, 144, 168, 0.568, 0.522, 0.238, 16.1, 3.9, 2.1, 1.5);
