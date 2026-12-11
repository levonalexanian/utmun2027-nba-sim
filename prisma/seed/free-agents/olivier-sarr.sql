-- https://www.nba.com/stats/player/1630846
-- https://www.basketball-reference.com/players/s/sarrol01.html
-- https://www.salaryswish.com/players/olivier-sarr
-- https://www.nba.com/news/2026-free-agency-options-and-qualifying-offers

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'olivier-sarr', 1630846, 'Olivier Sarr', 'C', NULL,
    82, 240, '1999-02-20', 'France', 'Wake Forest, Kentucky', NULL,
    NULL, NULL, 4, 149964
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('OKC', 2021, 22, 2, 421, 153, 93, 34, 59, 19, 6, 15, 22, 52,
        58, 101, 13, 29, 24, 29, 0.6725, 0.6386, 0.139, 14, 1, -4, -0.2),
    ('OKC', 2022, 9, 1, 114, 36, 31, 12, 19, 4, 1, 5, 4, 17,
        15, 30, 1, 8, 5, 7, 0.5441, 0.5167, 0.136, 11.5, 0.2, -4.9, -0.1),
    ('OKC', 2023, 15, 0, 98, 34, 36, 10, 26, 2, 0, 7, 3, 18,
        11, 19, 2, 6, 10, 15, 0.6641, 0.6316, 0.127, 14.8, 0.4, -2.6, 0),
    ('CLE', 2025, 4, 0, 39, 14, 11, 2, 9, 5, 2, 3, 2, 9,
        5, 7, 2, 3, 2, 5, 0.7609, 0.8571, 0.121, 17.5, 0.2, 2.6, 0);
