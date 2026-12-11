-- https://www.nba.com/stats/player/203648
-- https://www.basketball-reference.com/players/a/antetth01.html
-- https://www.salaryswish.com/players/thanasis-antetokounmpo
-- https://www.nba.com/news/milwaukee-bucks-sign-thanasis-antetokounmpo-official-release

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'thanasis-antetokounmpo', 203648, 'Thanasis Antetokounmpo', 'SF', 'PF',
    79, 219, '1992-07-18', 'Greece', NULL, 'Westchester Knicks',
    2014, 51, 7, '43', 2874436
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIL', 2021, 48, 6, 473, 171, 101, 40, 61, 22, 16, 12, 26, 68,
        70, 128, 2, 14, 29, 46, 0.577, 0.555, 0.157, 12.5, 0.9, -3.5, -0.2),
    ('MIL', 2022, 37, 0, 206, 51, 44, 15, 29, 15, 3, 3, 12, 22,
        20, 46, 0, 8, 11, 22, 0.458, 0.435, 0.138, 6.7, 0.1, -7.6, -0.3),
    ('MIL', 2023, 34, 0, 155, 32, 13, 7, 6, 17, 7, 4, 14, 24,
        16, 30, 0, 1, 0, 2, 0.518, 0.533, 0.125, 5.5, 0, -6.4, -0.2),
    ('MIL', 2025, 34, 0, 148, 47, 30, 12, 18, 15, 13, 6, 10, 18,
        15, 32, 0, 4, 17, 30, 0.520, 0.469, 0.165, 14, 0.2, -1.7, 0);
