INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "jerseyNumber", "draftYear", "noHistoryReason"
)
VALUES (
    'joshua-jefferson', 1643538, 'Joshua Jefferson', 'PF', 'SF',
    80, 246, '2003-11-21', 'USA',
    'Iowa State', 'Iowa State', '5', 2026,
    'Entered the 2026 draft from Iowa State with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/joshua-jefferson'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 33,
    '2022–23 Saint Mary''s (34 games, 2.2 PPG, 1.4 RPG, 0.5 APG). 2023–24 Saint Mary''s (26 games, 10.2 PPG, 6.5 RPG, 2.3 APG). 2024–25 Iowa State (35 games, 13.0 PPG, 7.4 RPG, 3.1 APG). 2025–26 Iowa State (35 games, 16.4 PPG, 7.4 RPG, 4.8 APG).'
);
