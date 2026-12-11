-- https://www.nba.com/stats/player/1643016
-- https://www.basketball-reference.com/players/m/mbengbe01.html
-- https://www.salaryswish.com/players/bez-mbeng

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bez-mbeng', 1643016, 'Bez Mbeng', 'SG', NULL,
    76, 185, '2003-05-02', 'USA', 'Yale', 'Sioux Falls Skyforce',
    NULL, NULL, 1, '21', 219459
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2025, 15, 5, 492, 122, 57, 18, 39, 62, 34, 5, 22, 46,
        50, 100, 6, 31, 16, 25, 0.550, 0.530, 0.111, 10.5, 0.5, -4.9, -0.4);
