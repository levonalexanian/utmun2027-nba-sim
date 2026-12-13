INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'tobi-lawal', 1643588, 'Tobi Lawal', 'PF', NULL,
    80, 215, '2003-05-01', 'England',
    'Virginia Tech', 'Virginia Tech', 2026,
    'Entered the 2026 draft from Virginia Tech with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/tobi-lawal'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 51,
    '2022–23 VCU (25 games, 1.3 PPG, 1.1 RPG, 0.1 APG). 2023–24 VCU (38 games, 7.7 PPG, 6.0 RPG, 0.3 APG). 2024–25 Virginia Tech (30 games, 12.4 PPG, 7.0 RPG, 0.9 APG). 2025–26 Virginia Tech (23 games, 12.3 PPG, 8.5 RPG, 0.6 APG).'
);
