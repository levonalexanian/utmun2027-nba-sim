INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'trevon-brazile', 1642350, 'Trevon Brazile', 'PF', NULL,
    82, 226, '2003-01-07', 'USA',
    'Arkansas', 'Arkansas', 2026,
    'Entered the 2026 draft from Arkansas with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/trevon-brazile'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 38,
    '2021–22 Missouri (25 games, 6.6 PPG, 5.1 RPG, 0.8 APG). 2022–23 Arkansas (9 games, 11.8 PPG, 6.0 RPG, 1.0 APG). 2023–24 Arkansas (26 games, 8.6 PPG, 5.9 RPG, 0.5 APG). 2024–25 Arkansas (34 games, 6.8 PPG, 5.4 RPG, 0.7 APG). 2025–26 Arkansas (36 games, 13.0 PPG, 7.3 RPG, 1.6 APG).'
);
