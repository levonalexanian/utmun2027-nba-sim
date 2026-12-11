INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'ebuka-okorie', 1643536, 'Ebuka Okorie', 'PG', NULL,
    73, 186, '2007-04-10', 'USA',
    'Stanford', 'Stanford', 2026,
    'Entered the 2026 draft from Stanford with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/ebuka-okorie'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 23,
    '2025–26 Stanford (31 games, 23.2 PPG, 3.6 RPG, 3.6 APG).'
);
