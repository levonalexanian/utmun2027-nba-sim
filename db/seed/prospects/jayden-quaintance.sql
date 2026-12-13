INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'jayden-quaintance', 1643519, 'Jayden Quaintance', 'PF', 'C',
    81, 253, '2007-07-11', 'USA',
    'Kentucky', 'Kentucky', 2026,
    'Entered the 2026 draft from Kentucky with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/jayden-quaintance'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 24,
    '2024–25 Arizona State (24 games, 9.4 PPG, 7.9 RPG, 1.5 APG). 2025–26 Kentucky (4 games, 5.0 PPG, 5.0 RPG, 0.5 APG).'
);
