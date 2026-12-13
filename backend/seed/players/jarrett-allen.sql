-- https://www.nba.com/stats/player/1628386
-- https://www.basketball-reference.com/players/a/allenja01.html
-- https://www.salaryswish.com/players/jarrett-allen

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jarrett-allen', 1628386, 'Jarrett Allen', 'C', NULL,
    81, 243, '1998-04-21', 'USA', 'Texas', 'Texas',
    2017, 22, 9, '31', 20000000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('CLE', 2021, 56, 56, 1809, 904, 602, 192, 410, 92, 44, 75, 94, 97,
        369, 545, 1, 10, 165, 233, 0.698, 0.678, 0.181, 23, 8.5, 3.9, 2.7),
    ('CLE', 2022, 68, 68, 2220, 969, 666, 221, 445, 113, 54, 84, 93, 153,
        403, 626, 1, 10, 162, 221, 0.670, 0.645, 0.164, 19.9, 9.5, 2.4, 2.4),
    ('CLE', 2023, 77, 77, 2442, 1271, 811, 243, 568, 210, 53, 81, 121, 147,
        519, 819, 0, 6, 233, 314, 0.664, 0.634, 0.194, 21.8, 10.7, 3, 3.1),
    ('CLE', 2024, 82, 82, 2296, 1103, 798, 216, 582, 158, 77, 73, 97, 127,
        452, 640, 0, 5, 199, 277, 0.724, 0.706, 0.159, 22.1, 11.6, 4.2, 3.6),
    ('CLE', 2025, 56, 56, 1519, 860, 476, 144, 332, 100, 55, 47, 75, 95,
        337, 528, 1, 10, 185, 261, 0.669, 0.639, 0.199, 22.1, 6.4, 2.6, 1.8);
