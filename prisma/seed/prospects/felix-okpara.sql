INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'felix-okpara', 1643590, 'Felix Okpara', 'C', NULL,
    82, 237, '2004-04-20', 'Nigeria',
    'Tennessee', 'Tennessee', 2026,
    'Entered the 2026 draft from Tennessee with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/felix-okpara'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 47,
    '2022–23 Ohio State (35 games, 4.0 PPG, 3.6 RPG, 0.3 APG). 2023–24 Ohio State (35 games, 6.6 PPG, 6.4 RPG, 0.5 APG). 2024–25 Tennessee (38 games, 7.1 PPG, 6.4 RPG, 0.3 APG). 2025–26 Tennessee (35 games, 8.0 PPG, 6.3 RPG, 0.5 APG).'
);
