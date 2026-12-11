-- https://www.nba.com/stats/player/1629632?PerMode=Totals
-- https://www.basketball-reference.com/players/w/whiteco01.html
-- https://www.salaryswish.com/players/coby-white

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'coby-white', 1629632, 'Coby White', 'SG', 'PG',
    76, 210, '2000-02-16', 'USA', 'North Carolina', 'North Carolina',
    2019, 7, 7, '3', 12888889
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHI', 2021, 61, 17, 1675, 772, 182, 17, 165, 176, 29, 11, 70, 137,
        279, 644, 136, 353, 78, 91, 0.564, 0.539, 0.198, 12.6, 2.4, -2.1, 0.0),
    ('CHI', 2022, 74, 2, 1730, 715, 212, 16, 196, 204, 54, 6, 74, 122,
        263, 594, 128, 344, 61, 70, 0.572, 0.551, 0.179, 12.5, 3.1, -0.8, 0.5),
    ('CHI', 2023, 79, 78, 2881, 1509, 358, 44, 314, 405, 53, 18, 166, 186,
        541, 1209, 209, 556, 218, 260, 0.570, 0.534, 0.227, 14.5, 4.7, -0.7, 0.9),
    ('CHI', 2024, 74, 73, 2450, 1509, 273, 25, 248, 330, 69, 16, 177, 154,
        508, 1121, 216, 584, 277, 307, 0.601, 0.550, 0.244, 15.5, 4.5, -0.9, 0.7),
    ('TOT', 2025, 50, 26, 1250, 868, 170, 17, 153, 200, 25, 5, 128, 111,
        278, 623, 115, 318, 197, 241, 0.595, 0.539, 0.288, 16.1, 2.0, -1.3, 0.2),
    ('CHI', 2025, 29, 26, 843, 540, 108, 7, 101, 136, 20, 2, 88, 71,
        172, 393, 72, 208, 124, 154, 0.586, 0.529, 0.271, 14.2, 0.7, -3.3, -0.3),
    ('CHA', 2025, 21, 0, 406, 328, 62, 10, 52, 64, 5, 3, 40, 40,
        106, 230, 43, 110, 73, 87, 0.611, 0.554, 0.321, 20.1, 1.3, 2.9, 0.5);
