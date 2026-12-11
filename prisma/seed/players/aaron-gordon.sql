-- https://www.nba.com/stats/player/203932
-- https://www.basketball-reference.com/players/g/gordoaa01.html
-- https://www.salaryswish.com/players/aaron-gordon

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'aaron-gordon', 203932, 'Aaron Gordon', 'PF', 'SF',
    80, 235, '1995-09-16', 'USA', 'Arizona', 'Arizona',
    2014, 4, 12, '32', 22841455
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DEN', 2021, 75, 75, 2375, 1126, 439, 125, 314, 188, 44, 44, 133, 148,
        434, 834, 87, 260, 171, 230, 0.602, 0.573, 0.197, 15.3, 5.2, -0.6, 0.9),
    ('DEN', 2022, 68, 68, 2055, 1109, 446, 164, 282, 203, 54, 51, 98, 129,
        429, 761, 60, 173, 191, 314, 0.617, 0.603, 0.211, 19.5, 6.8, 2.1, 2.1),
    ('DEN', 2023, 73, 73, 2297, 1013, 471, 174, 297, 259, 56, 45, 105, 142,
        398, 716, 40, 138, 177, 269, 0.607, 0.584, 0.178, 16.8, 7.1, 1.3, 1.9),
    ('DEN', 2024, 51, 42, 1447, 748, 247, 80, 167, 164, 23, 14, 73, 82,
        264, 497, 75, 172, 145, 179, 0.650, 0.607, 0.190, 17.0, 4.3, 1.2, 1.2),
    ('DEN', 2025, 36, 33, 1005, 582, 209, 51, 158, 96, 21, 10, 38, 62,
        198, 398, 61, 157, 125, 163, 0.620, 0.574, 0.219, 18.5, 3.2, 1.7, 0.9);
