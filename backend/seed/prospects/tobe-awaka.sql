INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'tobe-awaka', 1643591, 'Tobe Awaka', 'PF', NULL,
    80, 255, '2004-01-30', 'USA',
    'Arizona', 'Arizona', 2026,
    'Entered the 2026 draft from Arizona with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/tobe-awaka'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 56,
    '2022–23 Tennessee (34 games, 3.2 PPG, 3.8 RPG, 0.3 APG). 2023–24 Tennessee (35 games, 5.1 PPG, 4.6 RPG, 0.3 APG). 2024–25 Arizona (37 games, 8.0 PPG, 7.8 RPG, 0.7 APG). 2025–26 Arizona (39 games, 9.3 PPG, 9.1 RPG, 0.8 APG).'
);
