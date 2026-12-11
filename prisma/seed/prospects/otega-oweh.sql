INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'otega-oweh', 1642923, 'Otega Oweh', 'SG', NULL,
    77, 216, '2003-06-21', 'USA',
    'Kentucky', 'Kentucky', 2026,
    'Entered the 2026 draft from Kentucky with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/otega-oweh'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 49,
    '2022–23 Oklahoma (28 games, 4.8 PPG, 2.1 RPG, 0.2 APG). 2023–24 Oklahoma (32 games, 11.4 PPG, 3.8 RPG, 1.0 APG). 2024–25 Kentucky (36 games, 16.2 PPG, 4.7 RPG, 1.7 APG). 2025–26 Kentucky (36 games, 18.6 PPG, 4.8 RPG, 2.7 APG).'
);
