INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'keyshawn-hall', 1643545, 'Keyshawn Hall', 'SF', NULL,
    78, 227, '2003-04-09', 'USA',
    'Auburn', 'Auburn', 2026,
    'Entered the 2026 draft from Auburn with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/keyshawn-hall'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 62,
    '2022–23 UNLV (18 games, 5.4 PPG, 1.6 RPG, 0.4 APG). 2023–24 George Mason (29 games, 16.6 PPG, 8.1 RPG, 1.4 APG). 2024–25 UCF (33 games, 18.8 PPG, 7.1 RPG, 2.4 APG). 2025–26 Auburn (36 games, 19.3 PPG, 7.1 RPG, 2.6 APG).'
);
