INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'cameron-carr', 1643418, 'Cameron Carr', 'SG', NULL,
    77, 184, '2004-11-21', 'USA',
    'Baylor', 'Baylor', 2026,
    'Entered the 2026 draft from Baylor with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/cameron-carr'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 16,
    '2023–24 Tennessee (14 games, 1.6 PPG, 0.6 RPG, 0.5 APG). 2024–25 Tennessee (4 games, 4.8 PPG, 1.5 RPG, 1.0 APG). 2025–26 Baylor (34 games, 18.9 PPG, 5.8 RPG, 2.6 APG).'
);
