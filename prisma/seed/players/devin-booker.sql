-- https://www.nba.com/stats/player/1626164
-- https://www.basketball-reference.com/players/b/bookede01.html
-- https://www.salaryswish.com/players/devin-booker

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'devin-booker', 1626164, 'Devin Booker', 'SG', NULL,
    77, 206, '1996-10-30', 'USA', 'Kentucky', 'Kentucky',
    2015, 13, 11, '1', 53142264
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHX', 2021, 68, 68, 2345, 1822, 342, 45, 297, 329, 77, 26, 162, 180,
        662, 1421, 183, 478, 315, 363, 0.576, 0.530, 0.320, 21.3, 7.6, 4.1, 3.6),
    ('PHX', 2022, 53, 53, 1835, 1471, 240, 46, 194, 293, 51, 18, 145, 159,
        527, 1067, 111, 316, 306, 358, 0.601, 0.546, 0.318, 22, 6, 4.2, 2.9),
    ('PHX', 2023, 68, 68, 2447, 1841, 308, 56, 252, 472, 61, 28, 178, 206,
        642, 1305, 152, 418, 405, 457, 0.611, 0.550, 0.298, 21.9, 9.2, 3, 3.1),
    ('PHX', 2024, 75, 75, 2795, 1923, 305, 76, 229, 529, 67, 16, 220, 198,
        654, 1420, 183, 551, 432, 483, 0.589, 0.525, 0.293, 19.3, 6.4, 0.4, 1.7),
    ('PHX', 2025, 64, 64, 2146, 1668, 248, 48, 200, 386, 51, 18, 201, 168,
        546, 1198, 122, 370, 454, 520, 0.585, 0.507, 0.322, 20.4, 6.5, 2.2, 2.3);
