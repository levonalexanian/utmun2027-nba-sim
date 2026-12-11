INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'braden-smith', 1643552, 'Braden Smith', 'PG', NULL,
    70, 167, '2003-07-25', 'USA',
    'Purdue', 'Purdue', 2026,
    'Entered the 2026 draft from Purdue with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/braden-smith'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 39,
    '2022–23 Purdue (35 games, 9.7 PPG, 4.2 RPG, 4.4 APG). 2023–24 Purdue (39 games, 12.0 PPG, 5.8 RPG, 7.5 APG). 2024–25 Purdue (36 games, 15.8 PPG, 4.5 RPG, 8.7 APG). 2025–26 Purdue (39 games, 14.3 PPG, 3.5 RPG, 8.8 APG).'
);
