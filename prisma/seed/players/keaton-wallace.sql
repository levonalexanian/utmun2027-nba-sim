-- https://www.nba.com/stats/player/1630811?PerMode=Totals
-- https://www.basketball-reference.com/players/w/wallake01.html
-- https://www.salaryswish.com/players/keaton-wallace
-- https://basketball.realgm.com/nba/draft/past_drafts/2021

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'keaton-wallace', 1630811, 'Keaton Wallace', 'PG', 'SG',
    75, 185, '1999-02-26', 'USA', 'Texas-San Antonio', 'College Park Skyhawks',
    2021, NULL, 2, '2', 2296274
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('ATL', 2024, 31, 5, 501, 168, 50, 7, 43, 81, 28, 9, 33, 39,
        65, 162, 27, 82, 11, 11, 0.503, 0.485, 0.164, 10.1, 0.4, -2.3, 0.0),
    ('ATL', 2025, 53, 3, 536, 186, 56, 3, 53, 94, 24, 5, 28, 48,
        68, 171, 38, 102, 12, 18, 0.520, 0.509, 0.161, 10.4, 0.7, -2.7, -0.1);
