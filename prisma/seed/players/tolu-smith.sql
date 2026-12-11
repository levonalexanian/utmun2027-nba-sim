-- https://www.nba.com/stats/player/1642449
-- https://www.basketball-reference.com/players/s/smithto05.html
-- https://www.salaryswish.com/players/tolu-smith-iii
-- https://cdn.nba.com/manage/2026/10/2026-27-NBA-Guide_v2.pdf#page=12
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/tolu-smith/1138674/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tolu-smith', 1642449, 'Tolu Smith III', 'PF', NULL,
    83, 254, '2000-07-26', 'USA', 'Mississippi State', 'Motor City Cruise',
    2024, NULL, 2, '35', 336782
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('DET', 2024, 1, 0, 22, 14, 8, 4, 4, 0, 0, 0, 2, 3,
        6, 9, 0, 0, 2, 3, 0.678, 0.667, 0.236, 19.5, 0.1, -8.9, 0),
    ('DET', 2025, 15, 0, 137, 56, 49, 22, 27, 13, 2, 6, 7, 23,
        18, 36, 0, 0, 20, 30, 0.569, 0.500, 0.171, 16.9, 0.5, 0, 0.1);
