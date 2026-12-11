INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'darius-acuff-jr', 1643411, 'Darius Acuff Jr.', 'PG', NULL,
    74, 186, '2006-11-16', 'USA',
    'Arkansas', 'Arkansas', 2026,
    'Entered the 2026 draft from Arkansas with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/darius-acuff'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 7,
    'Named MVP of the 2024 FIBA U18 AmeriCup. 2025–26 Arkansas (36 games, 23.5 PPG, 3.1 RPG, 6.4 APG).'
);
