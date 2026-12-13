-- https://www.nba.com/stats/player/1627824
-- https://www.basketball-reference.com/players/y/yabusgu01.html
-- https://www.salaryswish.com/players/guerschon-yabusele
-- https://www.nba.com/celtics/news/pressrelease/boston-celtics-sign-guerschon-yabusele

INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam",
    "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd"
)
VALUES (
    'guerschon-yabusele', 1627824, 'Guerschon Yabusele', 'C', NULL,
    79, 265, '1995-12-17', 'France', NULL, 'Maine Red Claws',
    2016, 16, 4, '28', 5500000
);

INSERT INTO "HistoricalSeasonStat" (
    "teamCode",
    "seasonYear", "games", "starts", "minutes", "points", "rebounds",
    "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls",
    "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted",
    "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct",
    "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
) VALUES
    ('PHI', 2024, 70, 43, 1895, 768, 395, 134, 261, 148, 58, 24, 87, 164,
        282, 563, 104, 274, 100, 138, 0.616, 0.593, 0.163, 14.7, 3.9, -1, 0.5),
    ('TOT', 2025, 67, 19, 1007, 373, 234, 56, 178, 63, 26, 16, 41, 81,
        125, 312, 69, 196, 54, 72, 0.543, 0.511, 0.161, 11.1, 1.4, -2.2, -0.1),
    ('NYK', 2025, 41, 0, 366, 112, 87, 24, 63, 18, 6, 5, 15, 36,
        42, 107, 20, 68, 8, 12, 0.499, 0.486, 0.149, 8.6, 0.4, -3.7, -0.2),
    ('CHI', 2025, 26, 19, 641, 261, 147, 32, 115, 45, 20, 11, 26, 45,
        83, 205, 49, 128, 46, 60, 0.564, 0.524, 0.167, 12.5, 1, -1.3, 0.1);
