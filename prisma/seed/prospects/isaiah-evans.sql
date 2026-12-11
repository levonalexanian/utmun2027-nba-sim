INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'isaiah-evans', 1642912, 'Isaiah Evans', 'SF', NULL,
    78, 186, '2005-12-06', 'USA',
    'Duke', 'Duke', 2026,
    'Entered the 2026 draft from Duke with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/isaiah-evans'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 28,
    '2024–25 Duke (36 games, 6.8 PPG, 1.1 RPG, 0.5 APG). 2025–26 Duke (38 games, 15.0 PPG, 3.2 RPG, 1.3 APG).'
);
