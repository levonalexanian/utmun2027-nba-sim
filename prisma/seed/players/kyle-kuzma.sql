-- https://www.nba.com/stats/player/1628398
-- https://www.basketball-reference.com/players/k/kuzmaky01.html
-- https://www.salaryswish.com/players/kyle-kuzma

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kyle-kuzma', 1628398, 'Kyle Kuzma', 'PF', NULL,
    80, 221, '1995-07-24', 'USA', 'Utah', 'Utah',
    2017, 27, 9, '18', 21477272
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2021, 66, 66, 2204, 1130, 561, 70, 491, 233, 42, 57, 169, 128,
        423, 936, 128, 375, 156, 219, 0.547, 0.520, 0.242, 15.2, 2, -0.2, 1),
    ('WAS', 2022, 64, 64, 2239, 1357, 463, 55, 408, 239, 36, 29, 190, 145,
        512, 1142, 160, 481, 173, 237, 0.544, 0.518, 0.279, 14.3, 0.9, -1.7, 0.2),
    ('WAS', 2023, 70, 70, 2281, 1553, 464, 62, 402, 296, 37, 49, 192, 153,
        608, 1313, 151, 450, 186, 240, 0.547, 0.521, 0.297, 15.7, 0.2, -1.1, 0.5),
    ('TOT', 2024, 65, 62, 1936, 964, 370, 54, 316, 152, 36, 19, 146, 119,
        370, 848, 96, 313, 128, 202, 0.514, 0.493, 0.240, 10.6, -0.9, -4.9, -1.4),
    ('WAS', 2024, 32, 30, 887, 486, 185, 27, 158, 79, 20, 7, 73, 52,
        191, 455, 45, 160, 59, 98, 0.488, 0.469, 0.271, 10.6, -1.3, -5.2, -0.7),
    ('MIL', 2024, 33, 32, 1049, 478, 185, 27, 158, 73, 16, 12, 73, 67,
        179, 393, 51, 153, 69, 104, 0.545, 0.520, 0.214, 10.5, 0.3, -4.7, -0.7),
    ('MIL', 2025, 69, 43, 1806, 896, 313, 57, 256, 184, 46, 28, 119, 134,
        339, 689, 83, 239, 135, 186, 0.581, 0.552, 0.218, 14.1, 1.9, -2.3, -0.1);
