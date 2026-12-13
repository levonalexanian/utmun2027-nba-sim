-- https://www.basketball-reference.com/players/k/kolekty01.html
-- https://www.nba.com/stats/player/1642278
-- https://www.salaryswish.com/players/tyler-kolek

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'tyler-kolek', 1642278, 'Tyler Kolek', 'PG', NULL,
    74, 195, '2001-03-27', 'USA', 'Marquette', 'Marquette',
    2024, 34, 2, '13', 2191897
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NYK', 2024, 41, 0, 296, 81, 27, 8, 19, 70, 12, 4, 18, 26,
        27, 82, 14, 47, 13, 17, 0.453, 0.415, 0.158, 10.3, 0.4, -2.8, -0.1),
    ('NYK', 2025, 62, 1, 727, 274, 98, 16, 82, 170, 22, 4, 55, 65,
        108, 248, 44, 114, 14, 20, 0.533, 0.524, 0.184, 12.5, 1.4, -0.6, 0.3);
