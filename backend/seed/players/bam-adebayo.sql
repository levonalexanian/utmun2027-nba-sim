-- https://www.nba.com/stats/player/1628389?PerMode=Totals
-- https://www.basketball-reference.com/players/a/adebaba01.html
-- https://www.salaryswish.com/players/bam-adebayo

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'bam-adebayo', 1628389, 'Bam Adebayo', 'C', 'PF',
    81, 255, '1997-07-18', 'USA', 'Kentucky', 'Kentucky',
    2017, 14, 9, '13', 37096620
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('MIA', 2021, 56, 56, 1825, 1068, 564, 137, 427, 190, 80, 44, 148, 171,
        406, 729, 0, 6, 256, 340, 0.608, 0.557, 0.250, 21.8, 7.2, 3.8, 2.7),
    ('MIA', 2022, 75, 75, 2598, 1529, 688, 184, 504, 240, 88, 61, 187, 208,
        602, 1114, 1, 12, 324, 402, 0.592, 0.541, 0.252, 20.1, 7.4, 1.5, 2.3),
    ('MIA', 2023, 71, 71, 2416, 1367, 737, 159, 578, 278, 81, 66, 162, 159,
        530, 1017, 15, 42, 292, 387, 0.576, 0.529, 0.249, 19.8, 7.2, 2.4, 2.7),
    ('MIA', 2024, 78, 78, 2674, 1410, 749, 185, 564, 337, 98, 53, 161, 162,
        540, 1113, 79, 221, 251, 328, 0.561, 0.521, 0.235, 18.9, 7.5, 2.0, 2.7),
    ('MIA', 2025, 73, 73, 2365, 1468, 732, 149, 583, 232, 86, 49, 120, 122,
        506, 1145, 127, 400, 329, 423, 0.551, 0.497, 0.250, 18.7, 6.4, 2.0, 2.4);
