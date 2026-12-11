INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'milos-uzan', 1642870, 'Milos Uzan', 'PG', NULL,
    75, 185, '2002-12-26', 'USA',
    'Houston', 'Houston', 2026,
    'Entered the 2026 draft from Houston with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/milos-uzan'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 54,
    '2022–23 Oklahoma (32 games, 7.6 PPG, 2.7 RPG, 3.0 APG). 2023–24 Oklahoma (32 games, 9.0 PPG, 3.4 RPG, 4.4 APG). 2024–25 Houston (40 games, 11.4 PPG, 3.1 RPG, 4.3 APG). 2025–26 Houston (37 games, 11.1 PPG, 2.7 RPG, 4.0 APG).'
);
