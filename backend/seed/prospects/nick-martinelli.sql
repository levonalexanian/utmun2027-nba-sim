INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'nick-martinelli', 1643568, 'Nick Martinelli', 'SF', NULL,
    79, 224, '2004-04-20', 'USA',
    'Northwestern', 'Northwestern', 2026,
    'Entered the 2026 draft from Northwestern with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/nick-martinelli'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 52,
    '2022–23 Northwestern (20 games, 2.6 PPG, 1.5 RPG, 0.3 APG). 2023–24 Northwestern (34 games, 8.8 PPG, 4.3 RPG, 1.1 APG). 2024–25 Northwestern (33 games, 20.5 PPG, 6.2 RPG, 1.7 APG). 2025–26 Northwestern (33 games, 23.0 PPG, 6.2 RPG, 2.0 APG).'
);
