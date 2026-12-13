INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'tyler-nickel', 1643589, 'Tyler Nickel', 'SG', NULL,
    80, 217, '2003-09-05', 'USA',
    'Vanderbilt', 'Vanderbilt', 2026,
    'Entered the 2026 draft from Vanderbilt with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/tyler-nickel'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 46,
    '2022–23 North Carolina (25 games, 2.1 PPG, 0.6 RPG, 0.3 APG). 2023–24 Virginia Tech (33 games, 8.8 PPG, 2.2 RPG, 1.3 APG). 2024–25 Vanderbilt (33 games, 10.4 PPG, 2.4 RPG, 0.9 APG). 2025–26 Vanderbilt (36 games, 13.5 PPG, 3.3 RPG, 1.2 APG).'
);
