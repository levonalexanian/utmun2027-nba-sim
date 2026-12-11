-- https://www.nba.com/stats/player/1641705
-- https://www.basketball-reference.com/players/w/wembavi01.html
-- https://www.salaryswish.com/players/victor-wembanyama

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'victor-wembanyama', 1641705, 'Victor Wembanyama', 'C', NULL,
    88, 235, '2004-01-04', 'France', 'Metropolitans 92',
    2023, 1, 3, '1', 13376880
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('SAS', 2023, 71, 71, 2106, 1522, 755, 161, 594, 274, 88, 254, 260, 153,
        551, 1186, 128, 394, 292, 367, 0.565, 0.519, 0.322, 23.1, 3.7, 5.2, 3.8),
    ('SAS', 2024, 46, 46, 1527, 1116, 506, 82, 424, 168, 52, 176, 149, 105,
        408, 857, 142, 403, 158, 189, 0.594, 0.559, 0.304, 24.2, 3.8, 6.5, 3.3),
    ('SAS', 2025, 64, 55, 1866, 1600, 736, 130, 606, 199, 66, 197, 155, 156,
        553, 1080, 122, 350, 372, 450, 0.626, 0.569, 0.324, 29.9, 10, 10.7, 6);
