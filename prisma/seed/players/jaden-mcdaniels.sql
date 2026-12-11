-- https://www.nba.com/stats/player/1630183
-- https://www.basketball-reference.com/players/m/mcdanja02.html
-- https://www.salaryswish.com/players/jaden-mcdaniels

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jaden-mcdaniels', 1630183, 'Jaden McDaniels', 'PF', 'SF',
    81, 185, '2000-09-29', 'USA', 'Washington', 'Washington',
    2020, 28, 6, '3', 24393104
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIN', 2021, 70, 31, 1803, 647, 293, 76, 217, 79, 52, 54, 75, 224,
        255, 554, 80, 252, 57, 71, 0.553, 0.532, 0.153, 10.3, 2.4, -2.9, -0.4),
    ('MIN', 2022, 79, 79, 2416, 953, 307, 92, 215, 148, 74, 76, 112, 272,
        370, 716, 107, 269, 106, 144, 0.611, 0.591, 0.158, 12, 4.4, -1.2, 0.5),
    ('MIN', 2023, 72, 71, 2105, 757, 224, 56, 168, 101, 63, 42, 87, 219,
        307, 628, 86, 255, 57, 79, 0.571, 0.557, 0.157, 9.4, 3.4, -2.6, -0.3),
    ('MIN', 2024, 82, 82, 2614, 1000, 470, 129, 341, 163, 110, 74, 95, 225,
        398, 834, 100, 303, 104, 128, 0.562, 0.537, 0.163, 13.3, 6.3, 0, 1.4),
    ('MIN', 2025, 73, 73, 2316, 1084, 310, 76, 234, 199, 81, 73, 131, 244,
        417, 809, 103, 250, 147, 176, 0.611, 0.579, 0.185, 14, 5.2, -0.3, 1);
