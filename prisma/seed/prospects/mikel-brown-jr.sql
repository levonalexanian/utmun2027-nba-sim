INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'mikel-brown-jr', 1643414, 'Mikel Brown Jr.', 'PG', NULL,
    77, 180, '2006-04-03', 'USA',
    'Louisville', 'Louisville', 2026,
    'Entered the 2026 draft from Louisville with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/mikel-brown'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 6,
    '2025–26 Louisville (21 games, 18.2 PPG, 3.3 RPG, 4.7 APG).'
);
