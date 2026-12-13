-- https://www.nba.com/stats/player/203084
-- https://www.basketball-reference.com/players/b/barneha02.html
-- https://www.salaryswish.com/players/harrison-barnes

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'harrison-barnes', 203084, 'Harrison Barnes', 'PF', NULL,
    79, 225, '1992-05-30', 'USA', 'North Carolina', 'North Carolina',
    2012, 7, 14, '40', 19000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAC', 2021, 77, 77, 2587, 1265, 432, 82, 350, 186, 53, 14, 118, 94,
        391, 834, 142, 360, 341, 413, 0.623, 0.554, 0.188, 15.7, 6, 0.2, 1.4),
    ('SAC', 2022, 82, 82, 2662, 1230, 366, 87, 279, 128, 57, 10, 86, 103,
        374, 791, 132, 353, 350, 413, 0.632, 0.556, 0.171, 14.1, 6.5, -1, 0.7),
    ('SAC', 2023, 82, 82, 2381, 1000, 249, 67, 182, 99, 54, 12, 58, 98,
        347, 732, 149, 385, 157, 196, 0.611, 0.576, 0.157, 11.9, 4.7, -1.8, 0.1),
    ('SAS', 2024, 82, 82, 2230, 1011, 310, 97, 213, 136, 39, 14, 50, 75,
        347, 683, 156, 360, 161, 199, 0.656, 0.622, 0.157, 14.9, 5.6, 0, 1.2),
    ('SAS', 2025, 77, 52, 1986, 765, 213, 62, 151, 148, 50, 12, 61, 85,
        262, 575, 139, 358, 102, 123, 0.608, 0.577, 0.146, 11.8, 4.8, -0.1, 1);
