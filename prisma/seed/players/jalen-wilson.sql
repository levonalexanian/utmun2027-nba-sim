-- https://www.basketball-reference.com/players/w/wilsoja03.html
-- https://www.nba.com/stats/player/1630592
-- https://www.salaryswish.com/players/jalen-wilson

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jalen-wilson', 1630592, 'Jalen Wilson', 'PF', 'SF',
    78, 220, '2000-11-04', 'USA', 'Kansas', 'Kansas',
    2023, 51, 3, '22', 2221677
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2023, 43, 3, 664, 214, 131, 47, 84, 45, 11, 4, 19, 48,
        76, 179, 24, 74, 38, 46, 0.537, 0.492, 0.143, 10.8, 1.1, -2.9, -0.2),
    ('BKN', 2024, 79, 22, 2031, 749, 270, 75, 195, 145, 40, 5, 79, 164,
        246, 620, 122, 362, 135, 165, 0.541, 0.495, 0.166, 9.5, 1.9, -3.9, -1.0),
    ('BKN', 2025, 54, 2, 859, 343, 114, 17, 97, 50, 22, 2, 38, 85,
        110, 278, 54, 152, 69, 96, 0.536, 0.493, 0.182, 8.7, 0.2, -5.6, -0.8);
