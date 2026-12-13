-- https://www.nba.com/stats/player/1628392
-- https://www.basketball-reference.com/players/h/harteis01.html
-- https://www.salaryswish.com/players/isaiah-hartenstein

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'isaiah-hartenstein', 1628392, 'Isaiah Hartenstein', 'C', 'PF',
    84, 250, '1998-05-05', 'Germany', 'Rio Grande Valley Vipers',
    2017, 43, 8, '55', 28500000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('LAC', 2021, 68, 0, 1216, 563, 332, 117, 215, 160, 50, 77, 84, 167,
        229, 366, 14, 30, 91, 132, 0.664, 0.645, 0.184, 22.0, 5.5, 4.5, 2.0),
    ('NYK', 2022, 82, 8, 1628, 406, 536, 209, 327, 102, 53, 64, 66, 213,
        175, 327, 8, 37, 48, 71, 0.567, 0.547, 0.112, 14.2, 4.6, -0.3, 0.7),
    ('NYK', 2023, 75, 49, 1896, 582, 626, 244, 382, 188, 87, 85, 93, 210,
        235, 365, 1, 3, 111, 157, 0.670, 0.645, 0.120, 18.9, 8.1, 3.5, 2.6),
    ('OKC', 2024, 57, 53, 1590, 637, 611, 163, 448, 219, 47, 62, 96, 171,
        279, 480, 0, 19, 79, 117, 0.599, 0.581, 0.167, 18.9, 6.8, 3.2, 2.1),
    ('OKC', 2025, 47, 46, 1137, 432, 443, 149, 294, 166, 48, 36, 82, 118,
        184, 296, 0, 7, 64, 105, 0.631, 0.622, 0.161, 19.8, 5.3, 4.2, 1.8);
