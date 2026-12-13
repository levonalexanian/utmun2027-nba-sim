-- https://www.nba.com/stats/player/1631117
-- https://www.basketball-reference.com/players/k/kesslwa01.html
-- https://www.salaryswish.com/players/walker-kessler

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'walker-kessler', 1631117, 'Walker Kessler', 'C', 'PF',
    86, 245, '2001-07-26', 'USA', 'Auburn', 'Auburn',
    2022, 22, 4, '24', 4878938
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('UTA', 2022, 74, 40, 1703, 679, 620, 231, 389, 69, 26, 173, 58, 169,
        298, 414, 1, 3, 82, 159, 0.702, 0.721, 0.133, 21.5, 7.1, 2.9, 2.1),
    ('UTA', 2023, 64, 22, 1493, 518, 481, 165, 316, 60, 30, 154, 66, 132,
        229, 350, 4, 19, 56, 93, 0.663, 0.660, 0.128, 18.0, 4.1, 0.9, 1.1),
    ('UTA', 2024, 58, 58, 1740, 641, 707, 266, 441, 97, 36, 138, 86, 130,
        278, 419, 6, 34, 79, 152, 0.660, 0.671, 0.137, 20.0, 5.4, 1.8, 1.7),
    ('UTA', 2025, 5, 5, 154, 72, 54, 23, 31, 15, 7, 9, 16, 22,
        26, 37, 6, 8, 14, 20, 0.786, 0.784, 0.165, 20.6, 0.5, 3.3, 0.2);
