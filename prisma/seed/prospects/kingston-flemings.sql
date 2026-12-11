INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'kingston-flemings', 1643412, 'Kingston Flemings', 'PG', NULL,
    75, 183, '2007-01-03', 'USA',
    'Houston', 'Houston', 2026,
    'Entered the 2026 draft from Houston with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/kingston-flemings'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 9,
    '2025–26 Houston (37 games, 16.1 PPG, 4.1 RPG, 5.2 APG).'
);
