-- https://www.nba.com/stats/player/1642860?PerMode=Totals
-- https://www.basketball-reference.com/players/r/rileywi01.html
-- https://www.salaryswish.com/players/will-riley
-- https://www.nba.com/gamenotes/wizards.pdf

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'will-riley', 1642860, 'Will Riley', 'SF', NULL,
    81, 180, '2006-02-10', 'Canada', 'Illinois-Urbana-Champaign', 'Illinois-Urbana-Champaign',
    2025, 21, 1, '27', 3462520
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('WAS', 2025, 74, 18, 1632, 764, 212, 56, 156, 146, 54, 9, 94, 91,
        271, 618, 78, 247, 144, 180, 0.548, 0.502, 0.202, 12.1, 0.4, -4.5, -1.0);
