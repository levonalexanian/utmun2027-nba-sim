INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'tarris-reed-jr', 1643542, 'Tarris Reed Jr.', 'C', NULL,
    82, 260, '2003-08-05', 'USA',
    'Connecticut', 'Connecticut', 2026,
    'Entered the 2026 draft from Connecticut with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/tarris-reed-jr'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 25,
    '2022–23 Michigan (34 games, 3.4 PPG, 3.9 RPG, 0.1 APG). 2023–24 Michigan (32 games, 9.0 PPG, 7.2 RPG, 0.6 APG). 2024–25 Connecticut (35 games, 9.6 PPG, 7.3 RPG, 1.0 APG). 2025–26 Connecticut (35 games, 14.7 PPG, 9.0 RPG, 2.3 APG).'
);
