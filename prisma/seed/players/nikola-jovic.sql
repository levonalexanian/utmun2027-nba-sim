-- https://www.nba.com/stats/player/1631107?PerMode=Totals
-- https://www.basketball-reference.com/players/j/jovicni01.html
-- https://www.salaryswish.com/players/nikola-jovic

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'nikola-jovic', 1631107, 'Nikola Jović', 'PF', 'SF',
    82, 205, '2003-06-09', 'Serbia', 'Mega Basket',
    2022, 27, 4, '5', 4400317
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2022, 15, 8, 204, 82, 31, 9, 22, 10, 7, 2, 10, 19,
        28, 69, 8, 35, 18, 19, 0.530, 0.464, 0.190, 10.6, 0.2, -3.4, -0.1),
    ('MIA', 2023, 46, 38, 896, 352, 192, 25, 167, 90, 25, 14, 42, 82,
        127, 281, 65, 163, 33, 47, 0.583, 0.568, 0.171, 12.8, 1.9, 0.3, 0.5),
    ('MIA', 2024, 46, 10, 1156, 494, 180, 26, 154, 131, 38, 13, 60, 82,
        172, 377, 78, 210, 72, 87, 0.595, 0.560, 0.183, 13.8, 2.5, 0.3, 0.7),
    ('MIA', 2025, 47, 1, 808, 344, 153, 25, 128, 102, 26, 17, 65, 65,
        115, 314, 45, 167, 69, 101, 0.480, 0.438, 0.214, 9.5, 0.0, -3.5, -0.3);
