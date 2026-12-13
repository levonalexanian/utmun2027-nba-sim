-- https://www.nba.com/stats/player/1629023
-- https://www.basketball-reference.com/players/w/washipj01.html
-- https://www.salaryswish.com/players/pj-washington

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'pj-washington', 1629023, 'P.J. Washington', 'PF', 'C',
    79, 230, '1998-08-23', 'USA', 'Kentucky', 'Kentucky',
    2019, 12, 7, '25', 14152174
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CHA', 2021, 65, 28, 1768, 668, 337, 82, 255, 147, 57, 61, 82, 152,
        250, 532, 110, 301, 58, 81, 0.588, 0.573, 0.156, 13.6, 3.4, -0.1, 0.9),
    ('CHA', 2022, 73, 73, 2380, 1144, 358, 73, 285, 175, 66, 79, 110, 193,
        434, 978, 149, 428, 127, 174, 0.542, 0.520, 0.206, 12.9, 2.6, -1.3, 0.4),
    ('TOT', 2023, 73, 45, 2221, 939, 411, 85, 326, 141, 72, 59, 96, 169,
        354, 811, 132, 413, 99, 145, 0.537, 0.518, 0.191, 12.2, 1.9, -2.1, -0.1),
    ('CHA', 2023, 44, 17, 1286, 600, 232, 53, 179, 97, 38, 32, 66, 112,
        227, 509, 79, 244, 67, 94, 0.545, 0.524, 0.212, 13, 0.8, -2.8, -0.3),
    ('DAL', 2023, 29, 28, 935, 339, 179, 32, 147, 44, 34, 27, 30, 57,
        127, 302, 53, 169, 32, 51, 0.522, 0.508, 0.163, 11, 1.1, -1.2, 0.2),
    ('DAL', 2024, 57, 56, 1835, 836, 442, 82, 360, 131, 63, 60, 118, 131,
        301, 665, 91, 239, 143, 198, 0.556, 0.521, 0.204, 14, 2.4, -0.9, 0.5),
    ('DAL', 2025, 56, 53, 1736, 793, 394, 84, 310, 98, 55, 60, 94, 119,
        296, 658, 76, 234, 125, 182, 0.537, 0.508, 0.201, 13.1, 1.7, -1.6, 0.2);
