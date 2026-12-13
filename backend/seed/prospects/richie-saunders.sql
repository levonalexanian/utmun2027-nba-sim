INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "jerseyNumber", "draftYear", "noHistoryReason"
)
VALUES (
    'richie-saunders', 1643563, 'Richie Saunders', 'SG', NULL,
    77, 205, '2001-09-19', 'USA',
    'BYU', 'BYU', '15', 2026,
    'Entered the 2026 draft from BYU with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/richie-saunders'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 37,
    '2022–23 BYU (34 games, 5.5 PPG, 2.4 RPG, 0.8 APG). 2023–24 BYU (34 games, 9.6 PPG, 4.1 RPG, 1.1 APG). 2024–25 BYU (35 games, 16.5 PPG, 4.5 RPG, 1.6 APG). 2025–26 BYU (25 games, 18.0 PPG, 5.8 RPG, 2.1 APG).'
);
