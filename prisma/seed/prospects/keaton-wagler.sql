INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "jerseyNumber", "draftYear", "noHistoryReason"
)
VALUES (
    'keaton-wagler', 1643413, 'Keaton Wagler', 'SG', 'PG',
    77, 188, '2007-02-03', 'USA',
    'Illinois', 'Illinois', '23', 2026,
    'Entered the 2026 draft from Illinois with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/keaton-wagler'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 5,
    '2025–26 Illinois (37 games, 17.9 PPG, 5.1 RPG, 4.2 APG).'
);
