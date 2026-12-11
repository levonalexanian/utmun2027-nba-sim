-- https://www.basketball-reference.com/players/b/barnesc01.html
-- https://www.nba.com/stats/player/1630567
-- https://www.salaryswish.com/players/scottie-barnes

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'scottie-barnes', 1630567, 'Scottie Barnes', 'PF', 'SG',
    80, 237, '2001-08-01', 'USA', 'Florida State', 'Florida State',
    2021, 4, 5, '4', 38661750
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('TOR', 2021, 74, 74, 2617, 1134, 557, 195, 362, 256, 80, 55, 136, 192,
        459, 932, 58, 193, 158, 215, 0.552, 0.524, 0.190, 16.3, 6.6, 0.9, 1.9),
    ('TOR', 2022, 77, 76, 2678, 1179, 512, 179, 333, 371, 83, 61, 154, 170,
        463, 1016, 63, 224, 190, 246, 0.524, 0.487, 0.203, 15.5, 5.0, 0.4, 1.6),
    ('TOR', 2023, 60, 60, 2094, 1191, 494, 141, 353, 363, 75, 88, 165, 118,
        447, 942, 101, 296, 196, 251, 0.566, 0.528, 0.248, 19.5, 4.3, 3.7, 3.0),
    ('TOR', 2024, 65, 65, 2134, 1252, 502, 109, 393, 378, 93, 63, 184, 113,
        474, 1063, 76, 280, 228, 302, 0.523, 0.482, 0.270, 17.8, 3.5, 2.4, 2.3),
    ('TOR', 2025, 80, 80, 2681, 1448, 600, 149, 451, 474, 114, 116, 210, 211,
        569, 1123, 68, 224, 242, 297, 0.577, 0.537, 0.234, 19.2, 7.8, 4.2, 4.2);
