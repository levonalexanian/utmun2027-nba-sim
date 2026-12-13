INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'labaron-philon-jr', 1642889, 'Labaron Philon Jr.', 'PG', NULL,
    75, 176, '2005-11-24', 'USA',
    'Alabama', 'Alabama', 2026,
    'Entered the 2026 draft from Alabama with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/labaron-philon'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 20,
    '2024–25 Alabama (37 games, 10.6 PPG, 3.3 RPG, 3.8 APG). 2025–26 Alabama (33 games, 22.0 PPG, 3.5 RPG, 5.0 APG).'
);
