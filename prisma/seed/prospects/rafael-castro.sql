INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "jerseyNumber", "draftYear", "noHistoryReason"
)
VALUES (
    'rafael-castro', 1643572, 'Rafael Castro', 'C', NULL,
    81, 224, '2003-03-30', 'USA',
    'George Washington', 'George Washington', '30', 2026,
    'Entered the 2026 draft from George Washington with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/rafael-castro'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 63,
    'Represented the Dominican Republic at the 2019 Centrobasket U17 Championship. 2022–23 Providence (26 games, 1.8 PPG, 2.1 RPG, 0.3 APG). 2023–24 Providence (34 games, 2.9 PPG, 2.4 RPG, 0.2 APG). 2024–25 George Washington (34 games, 14.0 PPG, 8.9 RPG, 1.8 APG). 2025–26 George Washington (29 games, 15.3 PPG, 9.1 RPG, 1.7 APG).'
);
