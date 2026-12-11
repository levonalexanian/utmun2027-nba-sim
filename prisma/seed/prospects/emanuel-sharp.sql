INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'emanuel-sharp', 1643567, 'Emanuel Sharp', 'SG', NULL,
    75, 208, '2004-03-07', 'USA',
    'Houston', 'Houston', 2026,
    'Entered the 2026 draft from Houston with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/emanuel-sharp'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 40,
    'Represented Israel at the FIBA U16 European Championship. 2022–23 Houston (33 games, 5.9 PPG, 2.2 RPG, 0.5 APG). 2023–24 Houston (37 games, 12.6 PPG, 3.5 RPG, 0.9 APG). 2024–25 Houston (37 games, 12.6 PPG, 3.0 RPG, 0.8 APG). 2025–26 Houston (37 games, 15.5 PPG, 3.0 RPG, 1.7 APG).'
);
