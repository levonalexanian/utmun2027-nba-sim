-- https://www.nba.com/stats/player/1631170?PerMode=Totals
-- https://www.basketball-reference.com/players/j/jaqueja01.html
-- https://www.salaryswish.com/players/jaime-jaquez-jr

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jaime-jaquez-jr', 1631170, 'Jaime Jaquez Jr.', 'SF', 'SG',
    78, 225, '2001-02-18', 'USA', 'UCLA', 'UCLA',
    2023, 18, 3, '11', 3856600
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2023, 75, 20, 2113, 889, 285, 82, 203, 195, 77, 20, 110, 167,
        341, 697, 65, 202, 142, 175, 0.574, 0.536, 0.187, 12.9, 4.0, -1.9, 0.1),
    ('MIA', 2024, 66, 17, 1368, 570, 290, 84, 206, 166, 61, 14, 98, 81,
        213, 462, 37, 119, 107, 142, 0.543, 0.501, 0.202, 14.3, 2.3, -0.9, 0.4),
    ('MIA', 2025, 75, 1, 2121, 1152, 375, 96, 279, 352, 51, 21, 152, 137,
        464, 915, 58, 183, 166, 216, 0.570, 0.539, 0.223, 15.7, 4.2, 0.1, 1.1);
