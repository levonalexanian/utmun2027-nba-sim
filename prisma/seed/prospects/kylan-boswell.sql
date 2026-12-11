INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'kylan-boswell', 1643573, 'Kylan Boswell', 'PG', NULL,
    73, 226, '2005-04-18', 'USA',
    'Illinois', 'Illinois', 2026,
    'Entered the 2026 draft from Illinois with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/kylan-boswell'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 58,
    'Represented the United States at the 2021 FIBA U16 Americas Championship and the 2023 U19 World Cup. 2022–23 Arizona (35 games, 4.6 PPG, 1.6 RPG, 1.6 APG). 2023–24 Arizona (36 games, 9.6 PPG, 2.3 RPG, 3.6 APG). 2024–25 Illinois (35 games, 12.3 PPG, 4.8 RPG, 3.4 APG). 2025–26 Illinois (30 games, 12.3 PPG, 4.0 RPG, 3.0 APG).'
);
