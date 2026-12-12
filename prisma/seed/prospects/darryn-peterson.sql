INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "jerseyNumber", "draftYear", "noHistoryReason"
)
VALUES (
    'darryn-peterson', 1643408, 'Darryn Peterson', 'SG', 'PG',
    77, 199, '2007-01-17', 'USA',
    'Kansas', 'Kansas', '22', 2026,
    'Entered the 2026 draft from Kansas with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/darryn-peterson'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 2,
    'Won gold with the United States at the 2023 FIBA U16 Americas Championship. 2025–26 Kansas (24 games, 20.2 PPG, 4.2 RPG, 1.6 APG).'
);
