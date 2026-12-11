INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'zuby-ejiofor', 1643544, 'Zuby Ejiofor', 'PF', NULL,
    80, 245, '2004-04-20', 'USA',
    'St. John''s', 'St. John''s', 2026,
    'Entered the 2026 draft from St. John''s with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/zuby-ejiofor'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 26,
    '2022–23 Kansas (25 games, 1.2 PPG, 1.7 RPG, 0.2 APG). 2023–24 St. John''s (33 games, 4.3 PPG, 3.1 RPG, 0.7 APG). 2024–25 St. John''s (36 games, 14.7 PPG, 8.1 RPG, 1.6 APG). 2025–26 St. John''s (37 games, 16.3 PPG, 7.3 RPG, 3.5 APG).'
);
