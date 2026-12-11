-- https://www.nba.com/stats/player/1631102
-- https://www.basketball-reference.com/players/w/washity02.html
-- https://www.salaryswish.com/players/tyty-washington-jr
-- https://www.nba.com/news/2026-free-agency-options-and-qualifying-offers

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "salary2025Usd"
) VALUES (
    'tyty-washington-jr', 1631102, 'TyTy Washington Jr.', 'PG', NULL,
    75, 195, '2001-11-15', 'USA', 'Kentucky', NULL,
    2022, 29, 4, 391370
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('HOU', 2022, 31, 2, 433, 145, 45, 2, 43, 47, 15, 2, 14, 29,
        58, 160, 19, 80, 10, 18, 0.4318, 0.4219, 0.174, 7.5, -0.1, -6.3, -0.5),
    ('MIL', 2023, 11, 0, 56, 14, 5, 1, 4, 5, 3, 0, 2, 1,
        6, 20, 2, 6, 0, 0, 0.3500, 0.3500, 0.17, 4.6, -0.1, -8.2, -0.1),
    ('PHX', 2024, 16, 0, 118, 35, 13, 4, 9, 16, 3, 0, 3, 4,
        14, 45, 4, 21, 3, 6, 0.3673, 0.3556, 0.19, 6.5, -0.2, -8, -0.2),
    ('LAC', 2025, 16, 0, 88, 21, 6, 1, 5, 17, 6, 3, 3, 7,
        9, 19, 3, 8, 0, 0, 0.5526, 0.5526, 0.111, 13.4, 0.2, 1.9, 0.1);
