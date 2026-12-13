-- https://www.nba.com/stats/player/1642847
-- https://www.basketball-reference.com/players/f/fearsje01.html
-- https://www.salaryswish.com/players/jeremiah-fears

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jeremiah-fears', 1642847, 'Jeremiah Fears', 'PG', NULL,
    75, 190, '2006-10-14', 'USA', 'Oklahoma', 'Oklahoma',
    2025, 7, 1, '0', 7420040
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('NOP', 2025, 82, 49, 2112, 1169, 300, 60, 240, 279, 97, 30, 178, 151,
        437, 1006, 101, 306, 194, 246, 0.525, 0.485, 0.255, 13.8, 0.6, -2.7, -0.4);
