INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'caleb-wilson', 1643410, 'Caleb Wilson', 'SF', 'PF',
    81, 211, '2006-07-18', 'USA',
    'North Carolina', 'North Carolina', 2026,
    'Entered the 2026 draft from North Carolina with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/caleb-wilson'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 4,
    '2025–26 North Carolina (24 games, 19.8 PPG, 9.4 RPG, 2.7 APG).'
);
