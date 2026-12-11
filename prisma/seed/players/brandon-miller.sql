-- https://www.nba.com/stats/player/1641706?PerMode=Totals
-- https://www.basketball-reference.com/players/m/millebr02.html
-- https://www.salaryswish.com/players/brandon-miller

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'brandon-miller', 1641706, 'Brandon Miller', 'SF', 'SG',
    79, 200, '2002-11-22', 'USA', 'Alabama', 'Alabama',
    2023, 2, 3, '24', 11968800
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2023, 74, 68, 2383, 1279, 315, 60, 255, 175, 66, 42, 132, 184,
        476, 1083, 184, 493, 143, 173, 0.552, 0.524, 0.239, 13.0, 0.8, -2.6, -0.3),
    ('CHA', 2024, 27, 27, 924, 568, 131, 25, 106, 98, 29, 20, 76, 74,
        198, 491, 104, 293, 68, 79, 0.540, 0.509, 0.277, 14.0, 0.4, 0.0, 0.4),
    ('CHA', 2025, 65, 65, 1968, 1311, 319, 70, 249, 217, 66, 44, 163, 180,
        454, 1044, 204, 533, 199, 223, 0.574, 0.533, 0.281, 16.8, 4.5, 1.6, 1.8);
