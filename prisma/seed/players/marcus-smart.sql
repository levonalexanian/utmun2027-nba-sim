-- https://www.nba.com/stats/player/203935
-- https://www.basketball-reference.com/players/s/smartma01.html
-- https://www.salaryswish.com/players/marcus-smart
-- https://hoops-hype-us-west1-664912083968.us-west1.run.app/salaries/players/marcus-smart/697132/

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'marcus-smart', 203935, 'Marcus Smart', 'SG', 'PG',
    75, 220, '1994-03-06', 'USA', 'Oklahoma State', 'Oklahoma State',
    2014, 6, 12, '36', 19920855
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2021, 71, 71, 2296, 861, 270, 42, 228, 417, 119, 18, 159, 160,
        300, 718, 119, 360, 142, 179, 0.540, 0.501, 0.183, 13.6, 5.6, 0.5, 1.5),
    ('BOS', 2022, 61, 61, 1957, 703, 191, 46, 145, 382, 93, 23, 143, 172,
        250, 602, 115, 342, 88, 118, 0.538, 0.511, 0.178, 12.1, 3.7, -1, 0.5),
    ('MEM', 2023, 20, 20, 605, 289, 53, 6, 47, 86, 41, 5, 62, 53,
        102, 237, 42, 134, 43, 56, 0.552, 0.519, 0.229, 11.8, 0.2, -2.4, 0),
    ('TOT', 2024, 34, 7, 680, 305, 72, 18, 54, 109, 39, 9, 54, 53,
        101, 257, 49, 141, 54, 71, 0.529, 0.488, 0.206, 12.4, 0.7, -1.5, 0.1),
    ('MEM', 2024, 19, 6, 400, 165, 43, 14, 29, 71, 23, 6, 35, 31,
        53, 148, 29, 90, 30, 36, 0.504, 0.456, 0.200, 11.3, 0.4, -1.2, 0.1),
    ('WAS', 2024, 15, 1, 280, 140, 29, 4, 25, 38, 16, 3, 19, 22,
        48, 109, 20, 51, 24, 35, 0.563, 0.532, 0.215, 14, 0.3, -1.9, 0),
    ('LAL', 2025, 62, 54, 1769, 579, 172, 36, 136, 185, 87, 23, 92, 162,
        188, 476, 97, 293, 106, 129, 0.543, 0.497, 0.154, 9.9, 2, -2.2, -0.1);
