INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'alex-karaban', 1642284, 'Alex Karaban', 'SF', 'PF',
    79, 225, '2002-11-11', 'USA',
    'Connecticut', 'Connecticut', 2026,
    'Entered the 2026 draft from Connecticut with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/alex-karaban'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 32,
    '2022–23 Connecticut (39 games, 9.3 PPG, 4.5 RPG, 1.7 APG). 2023–24 Connecticut (39 games, 13.3 PPG, 5.1 RPG, 1.5 APG). 2024–25 Connecticut (33 games, 14.3 PPG, 5.3 RPG, 2.8 APG). 2025–26 Connecticut (40 games, 13.2 PPG, 5.3 RPG, 2.4 APG).'
);
