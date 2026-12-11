-- https://www.nba.com/stats/player/1629057
-- https://www.basketball-reference.com/players/w/williro04.html
-- https://www.salaryswish.com/players/robert-williamsiii

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'robert-williams-iii', 1629057, 'Robert Williams III', 'C', NULL,
    81, 249, '1997-10-17', 'USA', 'Texas A&M', 'Texas A&M',
    2018, 27, 8, '35', 13285713
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2021, 61, 61, 1804, 607, 588, 238, 350, 121, 56, 134, 63, 137,
        271, 368, 0, 1, 65, 90, 0.745, 0.736, 0.115, 22.1, 9.9, 5.5, 3.4),
    ('BOS', 2022, 35, 20, 824, 279, 292, 104, 188, 50, 22, 48, 34, 68,
        127, 170, 0, 1, 25, 41, 0.742, 0.747, 0.118, 19.8, 3.8, 3.3, 1.1),
    ('POR', 2023, 6, 0, 119, 41, 38, 11, 27, 5, 7, 7, 7, 17,
        17, 26, 0, 0, 7, 9, 0.684, 0.654, 0.132, 17.2, 0.4, 0.7, 0.1),
    ('POR', 2024, 20, 3, 351, 116, 118, 35, 83, 21, 13, 33, 17, 31,
        50, 78, 1, 3, 15, 17, 0.679, 0.647, 0.122, 18.9, 1.3, 3.0, 0.4),
    ('POR', 2025, 59, 1, 1008, 397, 415, 141, 274, 60, 35, 87, 49, 74,
        177, 250, 9, 23, 34, 57, 0.722, 0.726, 0.131, 22.1, 4.5, 4.5, 1.7);
