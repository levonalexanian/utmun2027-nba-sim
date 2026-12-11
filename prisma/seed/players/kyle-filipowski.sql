-- https://www.nba.com/stats/player/1642271
-- https://www.basketball-reference.com/players/f/filipky01.html
-- https://www.salaryswish.com/players/kyle-filipowski

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'kyle-filipowski', 1642271, 'Kyle Filipowski', 'C', NULL,
    83, 250, '2003-11-07', 'USA', 'Duke', 'Duke',
    2024, 32, 2, '22', 3000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2024, 72, 27, 1522, 690, 440, 112, 328, 140, 48, 22, 102, 171,
        260, 518, 77, 220, 93, 143, 0.594, 0.576, 0.187, 14.9, 2.5, -1.0, 0.4),
    ('UTA', 2025, 77, 41, 1801, 879, 552, 144, 408, 198, 73, 39, 125, 232,
        323, 657, 74, 228, 159, 212, 0.586, 0.548, 0.200, 16.0, 3.1, -1.1, 0.4);
