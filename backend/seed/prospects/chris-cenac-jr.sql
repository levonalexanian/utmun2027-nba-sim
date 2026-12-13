INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'chris-cenac-jr', 1643416, 'Chris Cenac Jr.', 'PF', 'C',
    83, 240, '2007-02-01', 'USA',
    'Houston', 'Houston', 2026,
    'Entered the 2026 draft from Houston with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/chris-cenac-jr'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 22,
    'Represented the United States at the 2024 FIBA U17 World Cup. 2025–26 Houston (37 games, 9.5 PPG, 7.9 RPG, 0.7 APG).'
);
