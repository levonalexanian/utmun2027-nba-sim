INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'bennett-stirtz', 1642892, 'Bennett Stirtz', 'PG', NULL,
    75, 186, '2003-10-03', 'USA',
    'Iowa', 'Iowa', 2026,
    'Entered the 2026 draft from Iowa with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/bennett-stirtz'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 17,
    'Played 34 games in each of his two seasons at Northwest Missouri State, averaging 12.6 points in 2022–23 and 15.2 in 2023–24. 2024–25 Drake (35 games, 19.2 PPG, 4.3 RPG, 5.7 APG). 2025–26 Iowa (37 games, 19.8 PPG, 2.6 RPG, 4.4 APG).'
);
