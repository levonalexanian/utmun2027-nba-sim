INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'bryce-hopkins', 1643624, 'Bryce Hopkins', 'SF', NULL,
    78, 218, '2001-09-07', 'USA',
    'St. John''s', 'St. John''s', 2026,
    'Entered the 2026 draft from St. John''s with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/bryce-hopkins'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 57,
    '2021–22 Kentucky (28 games, 2.1 PPG, 1.4 RPG, 0.3 APG). 2022–23 Providence (33 games, 15.8 PPG, 8.5 RPG, 2.3 APG). 2023–24 Providence (14 games, 15.5 PPG, 8.6 RPG, 1.4 APG). 2024–25 Providence (3 games, 17.0 PPG, 7.7 RPG, 3.0 APG). 2025–26 St. John''s (37 games, 13.6 PPG, 6.2 RPG, 1.9 APG).'
);
