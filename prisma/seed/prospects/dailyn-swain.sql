INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'dailyn-swain', 1643517, 'Dailyn Swain', 'SG', 'SF',
    79, 211, '2005-07-15', 'USA',
    'Texas', 'Texas', 2026,
    'Entered the 2026 draft from Texas with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/dailyn-swain'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 21,
    '2023–24 Xavier (29 games, 4.6 PPG, 3.0 RPG, 1.2 APG). 2024–25 Xavier (34 games, 11.0 PPG, 5.5 RPG, 2.6 APG). 2025–26 Texas (36 games, 17.3 PPG, 7.5 RPG, 3.6 APG).'
);
