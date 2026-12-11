-- https://www.basketball-reference.com/players/b/broomjo01.html
-- https://www.nba.com/stats/player/1641780
-- https://www.salaryswish.com/players/johni-broome

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'johni-broome', 1641780, 'Johni Broome', 'C', 'PF',
    81, 244, '2002-07-19', 'USA', 'Auburn', 'Auburn',
    2025, 35, 1, '22', 1272870
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2025, 11, 0, 55, 10, 16, 7, 9, 4, 3, 2, 3, 7,
        4, 24, 0, 5, 2, 6, 0.188, 0.167, 0.228, 0.4, -0.2, -16.2, -0.2);
