INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'aaron-nkrumah', 1643635, 'Aaron Nkrumah', 'SG', NULL,
    78, 175, '2001-11-26', 'USA',
    'Tennessee State', 'Tennessee State', 2026,
    'Entered the 2026 draft from Tennessee State with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/aaron-nkrumah'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 55,
    'Attended Nichols before playing at Worcester State. Averaged 16.9 points in 26 games in 2022–23 and 20.0 in 28 games in 2023–24 at Worcester State. 2024–25 Tennessee State (32 games, 10.9 PPG, 5.3 RPG, 3.0 APG). 2025–26 Tennessee State (33 games, 17.7 PPG, 5.5 RPG, 3.0 APG).'
);
