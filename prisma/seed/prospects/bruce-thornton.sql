INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'bruce-thornton', 1643570, 'Bruce Thornton', 'PG', NULL,
    72, 223, '2003-09-14', 'USA',
    'Ohio State', 'Ohio State', 2026,
    'Entered the 2026 draft from Ohio State with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/bruce-thornton'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 44,
    '2022–23 Ohio State (35 games, 10.6 PPG, 2.7 RPG, 2.6 APG). 2023–24 Ohio State (35 games, 15.7 PPG, 3.7 RPG, 4.8 APG). 2024–25 Ohio State (32 games, 17.7 PPG, 3.4 RPG, 4.6 APG). 2025–26 Ohio State (34 games, 19.9 PPG, 5.1 RPG, 3.9 APG).'
);
