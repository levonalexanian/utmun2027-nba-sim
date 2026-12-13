INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "jerseyNumber", "draftYear", "noHistoryReason"
)
VALUES (
    'ryan-conwell', 1643553, 'Ryan Conwell', 'SG', NULL,
    76, 215, '2004-06-15', 'USA',
    'Louisville', 'Louisville', '3', 2026,
    'Entered the 2026 draft from Louisville with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/ryan-conwell'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 36,
    '2022–23 South Florida (32 games, 5.1 PPG, 1.9 RPG, 1.9 APG). 2023–24 Indiana State (38 games, 16.6 PPG, 5.8 RPG, 2.5 APG). 2024–25 Xavier (34 games, 16.5 PPG, 2.7 RPG, 2.5 APG). 2025–26 Louisville (34 games, 18.8 PPG, 4.8 RPG, 2.7 APG).'
);
