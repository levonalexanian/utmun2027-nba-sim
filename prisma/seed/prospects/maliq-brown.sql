INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'maliq-brown', 1643576, 'Maliq Brown', 'PF', NULL,
    80, 217, '2003-11-15', 'USA',
    'Duke', 'Duke', 2026,
    'Entered the 2026 draft from Duke with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/maliq-brown'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 50,
    '2022–23 Syracuse (29 games, 5.7 PPG, 4.6 RPG, 0.9 APG). 2023–24 Syracuse (32 games, 9.5 PPG, 7.2 RPG, 1.8 APG). 2024–25 Duke (26 games, 2.5 PPG, 3.7 RPG, 1.5 APG). 2025–26 Duke (38 games, 4.9 PPG, 5.2 RPG, 1.6 APG).'
);
