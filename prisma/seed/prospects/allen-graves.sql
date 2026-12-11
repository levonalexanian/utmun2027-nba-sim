INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'allen-graves', 1643512, 'Allen Graves', 'PF', NULL,
    80, 226, '2006-07-28', 'USA',
    'Santa Clara', 'Santa Clara', 2026,
    'Entered the 2026 draft from Santa Clara with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/allen-graves'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 19,
    '2025–26 Santa Clara (35 games, 11.8 PPG, 6.5 RPG, 1.8 APG).'
);
