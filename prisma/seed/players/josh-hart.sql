-- https://www.basketball-reference.com/players/h/hartjo01.html
-- https://www.nba.com/stats/player/1628404
-- https://www.salaryswish.com/players/josh-hart

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'josh-hart', 1628404, 'Josh Hart', 'SF', 'SG',
    77, 215, '1995-03-06', 'USA', 'Villanova', 'Villanova',
    2017, 30, 9, '3', 19472240
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOT', 2021, 54, 53, 1791, 807, 388, 62, 326, 224, 61, 13, 114, 150,
        287, 569, 73, 213, 160, 211, 0.610, 0.569, 0.186, 16.1, 4.4, 0.9, 1.3),
    ('NOP', 2021, 41, 40, 1374, 548, 318, 53, 265, 168, 45, 11, 81, 118,
        195, 386, 42, 130, 116, 154, 0.604, 0.560, 0.167, 15.2, 3.4, 0.7, 0.9),
    ('POR', 2021, 13, 13, 417, 259, 70, 9, 61, 56, 16, 2, 33, 32,
        92, 183, 31, 83, 44, 57, 0.622, 0.587, 0.250, 19.4, 1.0, 1.8, 0.4),
    ('TOT', 2022, 76, 52, 2454, 743, 593, 142, 451, 290, 88, 21, 117, 195,
        275, 520, 61, 164, 132, 176, 0.622, 0.588, 0.126, 14.1, 6.0, 0.9, 1.8),
    ('POR', 2022, 51, 51, 1704, 487, 417, 95, 322, 200, 54, 9, 79, 133,
        183, 363, 34, 112, 87, 119, 0.586, 0.551, 0.126, 12.7, 3.2, -0.2, 0.8),
    ('NYK', 2022, 25, 1, 750, 256, 176, 47, 129, 90, 34, 12, 38, 62,
        92, 157, 27, 52, 45, 57, 0.703, 0.672, 0.126, 17.1, 2.8, 3.4, 1.0),
    ('NYK', 2023, 81, 42, 2707, 761, 675, 128, 547, 331, 75, 23, 118, 171,
        295, 679, 80, 258, 91, 115, 0.522, 0.493, 0.135, 11.8, 5.7, 0.0, 1.4),
    ('NYK', 2024, 77, 77, 2897, 1051, 737, 161, 576, 453, 119, 27, 158, 201,
        404, 770, 84, 252, 159, 205, 0.611, 0.579, 0.153, 16.5, 9.2, 2.8, 3.6),
    ('NYK', 2025, 66, 52, 1994, 792, 486, 93, 393, 317, 75, 17, 128, 165,
        301, 592, 100, 242, 90, 125, 0.612, 0.593, 0.167, 15.7, 6.1, 3.0, 2.5);
