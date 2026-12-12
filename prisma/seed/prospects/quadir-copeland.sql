INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "jerseyNumber", "draftYear", "noHistoryReason"
)
VALUES (
    'quadir-copeland', 1643595, 'Quadir Copeland', 'PG', 'SG',
    78, 200, '2003-09-04', 'USA',
    'NC State', 'NC State', '11', 2026,
    'Entered the 2026 draft from NC State with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/quadir-copeland'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 61,
    '2022–23 Syracuse (20 games, 2.1 PPG, 1.6 RPG, 0.5 APG). 2023–24 Syracuse (32 games, 9.6 PPG, 4.6 RPG, 2.8 APG). 2024–25 McNeese (35 games, 9.2 PPG, 3.3 RPG, 4.5 APG). 2025–26 NC State (34 games, 13.9 PPG, 3.6 RPG, 6.5 APG).'
);
