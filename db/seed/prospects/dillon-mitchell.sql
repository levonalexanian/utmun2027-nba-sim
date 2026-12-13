INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "jerseyNumber", "draftYear", "noHistoryReason"
)
VALUES (
    'dillon-mitchell', 1641759, 'Dillon Mitchell', 'SF', NULL,
    80, 210, '2003-10-03', 'USA',
    'St. John''s', 'St. John''s', '1', 2026,
    'Entered the 2026 draft from St. John''s with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/dillon-mitchell'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 41,
    '2022–23 Texas (38 games, 4.3 PPG, 3.9 RPG, 0.4 APG). 2023–24 Texas (34 games, 9.6 PPG, 7.5 RPG, 1.4 APG). 2024–25 Cincinnati (35 games, 9.9 PPG, 6.9 RPG, 1.7 APG). 2025–26 St. John''s (37 games, 8.3 PPG, 7.0 RPG, 3.0 APG).'
);
