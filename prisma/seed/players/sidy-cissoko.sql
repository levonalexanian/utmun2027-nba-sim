-- https://www.nba.com/stats/player/1631321
-- https://www.basketball-reference.com/players/c/cissosi01.html
-- https://www.salaryswish.com/players/sidy-cissoko

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'sidy-cissoko', 1631321, 'Sidy Cissoko', 'SF', 'PG',
    78, 220, '2004-04-02', 'France', 'NBA G League Ignite',
    2023, 44, 3, '91', 1322677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2023, 12, 0, 141, 45, 22, 8, 14, 10, 7, 3, 3, 18,
        16, 33, 1, 12, 12, 15, 0.568, 0.500, 0.127, 12.0, 0.3, -2.7, 0.0),
    ('TOT', 2024, 22, 0, 114, 32, 21, 8, 13, 15, 2, 1, 11, 10,
        13, 30, 3, 13, 3, 9, 0.471, 0.483, 0.166, 6.7, -0.1, -5.1, -0.1),
    ('SAS', 2024, 17, 0, 54, 22, 10, 3, 7, 6, 1, 0, 2, 6,
        9, 18, 3, 7, 1, 6, 0.533, 0.583, 0.179, 11.2, 0.0, -2.6, 0.0),
    ('POR', 2024, 5, 0, 60, 10, 11, 5, 6, 9, 1, 1, 9, 4,
        4, 12, 0, 6, 2, 3, 0.375, 0.333, 0.155, 2.7, -0.2, -7.3, -0.1),
    ('POR', 2025, 75, 26, 1435, 383, 166, 62, 104, 110, 52, 25, 70, 183,
        133, 334, 59, 198, 58, 88, 0.514, 0.487, 0.125, 7.1, 1.3, -4.0, -0.7);
