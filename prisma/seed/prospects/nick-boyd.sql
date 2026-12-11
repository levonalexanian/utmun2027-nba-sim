INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'nick-boyd', 1643592, 'Nick Boyd', 'PG', 'SG',
    75, 177, '2001-04-23', 'USA',
    'Wisconsin', 'Wisconsin', 2026,
    'Entered the 2026 draft from Wisconsin with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/nick-boyd'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 64,
    '2020–21 Florida Atlantic (23 games, 5.1 PPG, 2.0 RPG, 1.8 APG). 2022–23 Florida Atlantic (38 games, 8.9 PPG, 4.3 RPG, 2.4 APG). 2023–24 Florida Atlantic (27 games, 9.3 PPG, 2.7 RPG, 1.8 APG). 2024–25 San Diego State (31 games, 13.4 PPG, 3.9 RPG, 3.9 APG). 2025–26 Wisconsin (35 games, 20.7 PPG, 3.8 RPG, 4.3 APG).'
);
