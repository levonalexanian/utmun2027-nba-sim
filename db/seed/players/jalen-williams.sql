-- https://www.nba.com/stats/player/1631114
-- https://www.basketball-reference.com/players/w/willija06.html
-- https://www.salaryswish.com/players/jalen-williams

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jalen-williams', 1631114, 'Jalen Williams', 'SG', 'SF',
    77, 211, '2001-04-14', 'USA', 'Santa Clara', 'Santa Clara',
    2022, 12, 4, '8', 6580997
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2022, 75, 62, 2276, 1056, 337, 84, 253, 248, 103, 35, 123, 191,
        414, 794, 73, 205, 155, 191, 0.601, 0.567, 0.184, 15.6, 5.6, 0.3, 1.3),
    ('OKC', 2023, 71, 71, 2224, 1355, 282, 37, 245, 322, 80, 45, 123, 175,
        536, 993, 103, 241, 180, 221, 0.621, 0.592, 0.237, 19.1, 7.3, 2.3, 2.4),
    ('OKC', 2024, 69, 69, 2237, 1490, 369, 59, 310, 354, 111, 46, 150, 158,
        565, 1168, 124, 340, 236, 299, 0.573, 0.537, 0.275, 20.3, 7.8, 4.0, 3.4),
    ('OKC', 2025, 33, 33, 936, 563, 152, 27, 125, 181, 39, 9, 63, 65,
        216, 446, 23, 77, 108, 129, 0.560, 0.510, 0.262, 19.0, 3.0, 2.1, 1.0);
