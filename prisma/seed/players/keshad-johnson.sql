-- https://www.nba.com/stats/player/1642352?PerMode=Totals
-- https://www.basketball-reference.com/players/j/johnske10.html
-- https://www.salaryswish.com/players/keshad-johnson
-- https://basketball.realgm.com/nba/draft/past_drafts/2024

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'keshad-johnson', 1642352, 'Keshad Johnson', 'SF', NULL,
    78, 225, '2001-06-23', 'USA', 'Arizona', 'Arizona',
    2024, NULL, 2, '16', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2024, 16, 0, 98, 43, 28, 6, 22, 4, 5, 4, 4, 11,
        18, 26, 3, 7, 4, 9, 0.718, 0.750, 0.154, 19.1, 0.4, -0.1, 0.0),
    ('MIA', 2025, 32, 0, 280, 136, 62, 26, 36, 8, 15, 8, 13, 28,
        51, 104, 13, 44, 21, 29, 0.582, 0.553, 0.189, 15.2, 0.6, -1.3, 0.1);
