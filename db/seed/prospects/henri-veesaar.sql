INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'henri-veesaar', 1643539, 'Henri Veesaar', 'C', NULL,
    83, 227, '2004-03-28', 'Estonia',
    'North Carolina', 'North Carolina', 2026,
    'Entered the 2026 draft from North Carolina with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/henri-veesaar'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 31,
    'Developed at Real Madrid and made his senior debut for Estonia in 2021. 2022–23 Arizona (29 games, 2.4 PPG, 1.5 RPG, 0.5 APG). 2024–25 Arizona (37 games, 9.4 PPG, 5.0 RPG, 1.3 APG). 2025–26 North Carolina (31 games, 17.0 PPG, 8.7 RPG, 2.1 APG).'
);
