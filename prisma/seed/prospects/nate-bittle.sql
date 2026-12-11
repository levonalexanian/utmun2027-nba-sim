INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'nate-bittle', 1642927, 'Nate Bittle', 'C', NULL,
    84, 210, '2003-06-03', 'USA',
    'Oregon', 'Oregon', 2026,
    'Entered the 2026 draft from Oregon with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/nate-bittle'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 59,
    '2021–22 Oregon (23 games, 1.7 PPG, 1.9 RPG, 0.2 APG). 2022–23 Oregon (28 games, 7.3 PPG, 5.1 RPG, 0.8 APG). 2023–24 Oregon (5 games, 10.0 PPG, 4.4 RPG, 0.8 APG). 2024–25 Oregon (35 games, 14.2 PPG, 7.6 RPG, 1.9 APG). 2025–26 Oregon (25 games, 16.8 PPG, 6.9 RPG, 2.6 APG).'
);
