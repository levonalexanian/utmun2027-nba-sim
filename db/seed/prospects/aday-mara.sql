INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'aday-mara', 1643530, 'Aday Mara', 'C', NULL,
    87, 260, '2005-04-07', 'Spain',
    'Michigan', 'Michigan', 2026,
    'Entered the 2026 draft from Michigan with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/aday-mara'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 11,
    'Played for Huesca and Zaragoza in Spain. In 2022–23 he averaged 5.3 points and 3.2 rebounds in 22 ACB games for Zaragoza. 2023–24 UCLA (28 games, 3.5 PPG, 1.9 RPG, 0.5 APG). 2024–25 UCLA (33 games, 6.4 PPG, 4.0 RPG, 1.0 APG). 2025–26 Michigan (40 games, 12.1 PPG, 6.8 RPG, 2.4 APG).'
);
