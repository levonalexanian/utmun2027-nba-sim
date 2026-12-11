INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'nate-ament', 1643417, 'Nate Ament', 'SF', NULL,
    82, 211, '2006-12-10', 'USA',
    'Tennessee', 'Tennessee', 2026,
    'Entered the 2026 draft from Tennessee with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/nate-ament'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 8,
    'Won gold with the United States at the 2024 FIBA U18 AmeriCup. 2025–26 Tennessee (35 games, 16.7 PPG, 6.3 RPG, 2.3 APG).'
);
