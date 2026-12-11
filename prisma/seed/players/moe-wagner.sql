-- https://www.nba.com/stats/player/1629021?PerMode=Totals
-- https://www.basketball-reference.com/players/w/wagnemo01.html
-- https://www.salaryswish.com/players/moritz-wagner

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'moe-wagner', 1629021, 'Moritz Wagner', 'C', NULL,
    83, 245, '1997-04-26', 'Germany', 'Michigan', 'Michigan',
    2018, 25, 8, '21', 5000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ORL', 2021, 63, 3, 960, 564, 232, 42, 190, 87, 20, 13, 56, 123,
        197, 396, 66, 201, 104, 129, 0.623, 0.581, 0.229, 18.1, 2.8, 1.6, 0.9),
    ('ORL', 2022, 57, 18, 1109, 600, 259, 69, 190, 84, 37, 13, 68, 136,
        198, 396, 51, 163, 153, 182, 0.630, 0.564, 0.211, 17.4, 3.4, 0.6, 0.7),
    ('ORL', 2023, 80, 1, 1415, 868, 347, 117, 230, 96, 39, 21, 97, 160,
        332, 552, 38, 115, 166, 204, 0.676, 0.636, 0.228, 20.6, 5.6, 2.0, 1.4),
    ('ORL', 2024, 30, 1, 564, 386, 148, 40, 108, 42, 24, 12, 49, 55,
        140, 249, 27, 75, 79, 110, 0.649, 0.616, 0.268, 22.3, 2.0, 4.0, 0.9),
    ('ORL', 2025, 36, 0, 427, 247, 115, 27, 88, 27, 15, 2, 19, 58,
        83, 195, 22, 70, 59, 72, 0.545, 0.482, 0.243, 15.3, 0.9, -2.2, 0.0);
