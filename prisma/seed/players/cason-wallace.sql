-- https://www.nba.com/stats/player/1641717
-- https://www.basketball-reference.com/players/w/wallaca01.html
-- https://www.salaryswish.com/players/cason-wallace

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'cason-wallace', 1641717, 'Cason Wallace', 'SG', 'PG',
    75, 195, '2003-11-07', 'USA', 'Kentucky', 'Kentucky',
    2023, 10, 3, '22', 5820240
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2023, 82, 13, 1692, 561, 187, 52, 135, 120, 76, 37, 45, 129,
        217, 442, 98, 234, 29, 37, 0.612, 0.602, 0.129, 12.0, 4.0, 0.1, 0.9),
    ('OKC', 2024, 68, 43, 1876, 568, 229, 71, 158, 173, 120, 35, 59, 145,
        232, 489, 74, 208, 30, 37, 0.562, 0.550, 0.128, 12.3, 5.2, 1.0, 1.5),
    ('OKC', 2025, 77, 58, 2046, 660, 238, 63, 175, 200, 150, 28, 73, 154,
        252, 584, 101, 288, 55, 68, 0.538, 0.518, 0.145, 12.1, 5.2, 1.2, 1.7);
