INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'jakobi-gillespie', 1643551, 'Ja’Kobi Gillespie', 'PG', NULL,
    72, 182, '2004-03-10', 'USA',
    'Tennessee', 'Tennessee', 2026,
    'Entered the 2026 draft from Tennessee with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/jakobi-gillespie'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 45,
    '2022–23 Belmont (32 games, 9.6 PPG, 2.1 RPG, 3.3 APG). 2023–24 Belmont (25 games, 17.2 PPG, 3.8 RPG, 4.2 APG). 2024–25 Maryland (36 games, 14.7 PPG, 2.8 RPG, 4.8 APG). 2025–26 Tennessee (37 games, 18.4 PPG, 2.8 RPG, 5.4 APG).'
);
