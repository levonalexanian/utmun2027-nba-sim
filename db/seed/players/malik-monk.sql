-- https://www.nba.com/stats/player/1628370
-- https://www.basketball-reference.com/players/m/monkma01.html
-- https://www.salaryswish.com/players/malik-monk

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'malik-monk', 1628370, 'Malik Monk', 'SG', NULL,
    75, 200, '1998-02-04', 'USA', 'Kentucky', 'Kentucky',
    2017, 11, 9, '0', 18797619
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAL', 2021, 76, 37, 2139, 1048, 256, 37, 219, 218, 61, 29, 122, 138,
        391, 826, 173, 442, 93, 117, 0.597, 0.578, 0.201, 14.4, 3.6, -0.5, 0.8),
    ('SAC', 2022, 77, 0, 1719, 1041, 203, 32, 171, 298, 49, 20, 146, 125,
        357, 796, 143, 398, 184, 207, 0.587, 0.538, 0.258, 16.6, 3.2, 0.3, 1),
    ('SAC', 2023, 72, 0, 1872, 1110, 212, 28, 184, 370, 45, 39, 150, 156,
        396, 893, 148, 423, 170, 205, 0.564, 0.526, 0.259, 16, 3.5, 0.6, 1.2),
    ('SAC', 2024, 65, 45, 2054, 1117, 245, 30, 215, 362, 61, 38, 159, 158,
        412, 939, 139, 428, 154, 178, 0.549, 0.513, 0.246, 15, 2.8, -0.8, 0.6),
    ('SAC', 2025, 62, 3, 1364, 772, 117, 15, 102, 185, 37, 24, 91, 99,
        277, 632, 124, 314, 94, 107, 0.568, 0.536, 0.240, 14.2, 1, -1.3, 0.2);
