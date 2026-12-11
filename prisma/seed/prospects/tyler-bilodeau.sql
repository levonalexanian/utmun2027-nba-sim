INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'tyler-bilodeau', 1643548, 'Tyler Bilodeau', 'PF', NULL,
    80, 228, '2004-04-17', 'USA',
    'UCLA', 'UCLA', 2026,
    'Entered the 2026 draft from UCLA with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/tyler-bilodeau'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 53,
    '2022–23 Oregon State (32 games, 7.0 PPG, 3.9 RPG, 0.6 APG). 2023–24 Oregon State (32 games, 14.3 PPG, 5.7 RPG, 1.2 APG). 2024–25 UCLA (33 games, 13.5 PPG, 4.6 RPG, 1.5 APG). 2025–26 UCLA (31 games, 17.6 PPG, 5.6 RPG, 1.1 APG).'
);
