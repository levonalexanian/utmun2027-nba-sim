-- https://www.basketball-reference.com/players/e/embiijo01.html
-- https://www.nba.com/stats/player/203954
-- https://www.salaryswish.com/players/joel-embiid

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'joel-embiid', 203954, 'Joel Embiid', 'C', NULL,
    84, 270, '1994-03-16', 'Cameroon', 'Kansas', 'Kansas',
    2014, 3, 10, '21', 55224526
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2021, 68, 68, 2297, 2079, 796, 146, 650, 284, 77, 99, 214, 181,
        666, 1334, 93, 251, 654, 803, 0.616, 0.534, 0.372, 31.2, 12.0, 9.2, 6.5),
    ('PHI', 2022, 66, 66, 2284, 2183, 670, 113, 557, 274, 66, 112, 226, 205,
        728, 1328, 66, 200, 661, 771, 0.655, 0.573, 0.370, 31.4, 12.3, 9.2, 6.4),
    ('PHI', 2023, 39, 39, 1309, 1353, 430, 95, 335, 219, 46, 66, 150, 112,
        450, 851, 54, 139, 399, 452, 0.644, 0.561, 0.396, 34.1, 7.5, 11.6, 4.5),
    ('PHI', 2024, 19, 19, 574, 452, 155, 36, 119, 85, 14, 18, 62, 42,
        140, 315, 23, 77, 149, 169, 0.580, 0.481, 0.342, 23.4, 1.4, 3.5, 0.8),
    ('PHI', 2025, 38, 38, 1201, 1021, 293, 75, 218, 150, 21, 46, 109, 82,
        341, 697, 53, 159, 286, 335, 0.605, 0.527, 0.335, 24.7, 4.1, 4.9, 2.1);
