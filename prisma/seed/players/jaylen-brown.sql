-- https://www.basketball-reference.com/players/b/brownja02.html
-- https://www.nba.com/stats/player/1627759
-- https://www.salaryswish.com/players/jaylen-brown

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'jaylen-brown', 1627759, 'Jaylen Brown', 'SF', 'SG',
    78, 223, '1996-10-24', 'USA', 'California', 'California',
    2016, 3, 10, '7', 53142264
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('BOS', 2021, 66, 66, 2220, 1559, 404, 53, 351, 231, 70, 18, 178, 163,
        576, 1217, 166, 464, 241, 318, 0.574, 0.541, 0.305, 18.9, 5.8, 2.1, 2.2),
    ('BOS', 2022, 67, 67, 2405, 1784, 459, 78, 381, 232, 75, 26, 197, 172,
        679, 1383, 163, 487, 263, 344, 0.581, 0.550, 0.314, 19.1, 5.0, 1.3, 2.0),
    ('BOS', 2023, 70, 70, 2343, 1610, 387, 84, 303, 249, 83, 37, 166, 185,
        627, 1256, 145, 410, 211, 300, 0.580, 0.557, 0.289, 18.6, 5.9, 0.7, 1.6),
    ('BOS', 2024, 63, 63, 2158, 1398, 368, 82, 286, 286, 73, 19, 162, 154,
        518, 1118, 116, 358, 246, 322, 0.555, 0.515, 0.289, 17.8, 5.2, 0.0, 1.1),
    ('BOS', 2025, 71, 71, 2443, 2038, 492, 81, 411, 364, 72, 27, 259, 191,
        736, 1543, 140, 404, 426, 536, 0.573, 0.522, 0.362, 22.0, 6.9, 3.3, 3.3);
