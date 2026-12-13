INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'trey-kaufman-renn', 1643626, 'Trey Kaufman-Renn', 'PF', NULL,
    81, 240, '2002-08-19', 'USA',
    'Purdue', 'Purdue', 2026,
    'Entered the 2026 draft from Purdue with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/trey-kaufman-renn'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 60,
    '2022–23 Purdue (35 games, 4.5 PPG, 1.8 RPG, 0.7 APG). 2023–24 Purdue (39 games, 6.4 PPG, 4.0 RPG, 0.9 APG). 2024–25 Purdue (36 games, 20.1 PPG, 6.5 RPG, 2.2 APG). 2025–26 Purdue (37 games, 14.2 PPG, 8.3 RPG, 2.5 APG).'
);
