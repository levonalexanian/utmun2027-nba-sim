-- https://www.basketball-reference.com/players/w/william01.html
-- https://www.nba.com/stats/player/1642873
-- https://www.salaryswish.com/players/amari-williams
-- https://maine.gleague.nba.com/news/boston-celtics-sign-amari-williams-02052026

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'amari-williams', 1642873, 'Amari Williams', 'PF', 'C',
    83, 250, '2002-01-28', 'United Kingdom', 'Kentucky', 'Kentucky',
    2025, 46, 1, '77', 881499
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2025, 22, 2, 146, 30, 40, 9, 31, 10, 3, 10, 11, 19,
        10, 20, 0, 0, 10, 14, 0.573, 0.500, 0.111, 9.7, 0.2, -2.1, 0.0);
