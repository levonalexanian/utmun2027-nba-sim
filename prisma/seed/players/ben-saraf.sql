-- https://www.basketball-reference.com/players/s/sarafbe01.html
-- https://www.nba.com/stats/player/1642879
-- https://www.salaryswish.com/players/ben-saraf
-- https://www.nba.com/draft/2025/team-profiles/2025-brooklyn-nets

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'ben-saraf', 1642879, 'Ben Saraf', 'SG', 'PG',
    78, 200, '2006-04-14', 'Israel', 'Ratiopharm Ulm',
    2025, 26, 1, '77', 2884560
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BKN', 2025, 44, 11, 916, 332, 92, 20, 72, 145, 38, 8, 99, 81,
        120, 303, 19, 90, 73, 88, 0.486, 0.427, 0.210, 7.8, -1.1, -7.3, -1.2);
