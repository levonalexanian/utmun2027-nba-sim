-- https://www.nba.com/stats/player/1642345
-- https://www.basketball-reference.com/players/i/ighodos01.html
-- https://www.salaryswish.com/players/oso-ighodaro

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'oso-ighodaro', 1642345, 'Oso Ighodaro', 'PF', NULL,
    83, 235, '2002-07-14', 'USA', 'Marquette', 'Marquette',
    2024, 40, 2, '11', 1955377
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHX', 2024, 61, 6, 1045, 255, 222, 66, 156, 71, 28, 29, 39, 102,
        113, 187, 0, 2, 29, 50, 0.610, 0.604, 0.105, 11.1, 1.6, -2.6, -0.2),
    ('PHX', 2025, 82, 24, 1808, 531, 418, 138, 280, 185, 73, 57, 101, 218,
        239, 366, 0, 1, 53, 117, 0.636, 0.653, 0.122, 13.8, 4.7, 0.1, 0.9);
