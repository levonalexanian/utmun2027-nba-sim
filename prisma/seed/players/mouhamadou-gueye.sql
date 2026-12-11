-- https://www.nba.com/stats/player/1631338
-- https://www.basketball-reference.com/players/g/gueyemo01.html
-- https://www.salaryswish.com/players/mouhamadou-gueye

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'mouhamadou-gueye', 1631338, 'Mouhamadou Gueye', 'PF', NULL,
    81, 210, '1998-07-06', 'USA', 'Pittsburgh', 'Raptors 905',
    NULL, NULL, 2, '16', 47092
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2023, 11, 0, 120, 26, 23, 12, 11, 5, 3, 18, 12, 15,
        11, 38, 0, 3, 4, 9, 0.310, 0.289, 0.192, 4.6, -0.4, -11.9, -0.3),
    ('CHI', 2025, 2, 0, 45, 16, 6, 2, 4, 6, 2, 1, 3, 4,
        6, 11, 1, 5, 3, 4, 0.627, 0.591, 0.146, 12.8, 0.1, -3.9, 0);
