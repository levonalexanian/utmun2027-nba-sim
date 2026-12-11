-- https://www.nba.com/stats/player/1626171
-- https://www.basketball-reference.com/players/p/portibo01.html
-- https://www.salaryswish.com/players/bobby-portis

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bobby-portis', 1626171, 'Bobby Portis Jr.', 'PF', 'C',
    81, 250, '1995-02-10', 'USA', 'Arkansas', 'Arkansas',
    2015, 22, 11, '9', 13445754
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2021, 72, 59, 2028, 1052, 657, 180, 477, 86, 53, 51, 90, 174,
        417, 871, 133, 338, 85, 113, 0.571, 0.555, 0.213, 17.7, 5.5, 0.2, 1.1),
    ('MIL', 2022, 70, 22, 1818, 987, 672, 154, 518, 105, 29, 16, 81, 115,
        398, 803, 95, 257, 96, 125, 0.575, 0.555, 0.217, 17.8, 5.3, 0.7, 1.2),
    ('MIL', 2023, 82, 4, 2008, 1130, 607, 142, 465, 104, 68, 34, 91, 189,
        466, 918, 100, 246, 98, 124, 0.581, 0.562, 0.229, 17.5, 4.7, -0.8, 0.6),
    ('MIL', 2024, 49, 7, 1244, 680, 411, 90, 321, 104, 35, 26, 57, 94,
        277, 595, 65, 178, 61, 73, 0.542, 0.520, 0.241, 17.7, 2.7, 0.2, 0.7),
    ('MIL', 2025, 67, 9, 1619, 915, 428, 89, 339, 105, 41, 12, 66, 110,
        366, 750, 135, 296, 48, 68, 0.587, 0.578, 0.231, 17.1, 2.8, 0, 0.8);
