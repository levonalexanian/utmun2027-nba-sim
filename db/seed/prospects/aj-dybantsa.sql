INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'aj-dybantsa', 1643407, 'AJ Dybantsa', 'SF', NULL,
    81, 217, '2007-01-29', 'USA',
    'BYU', 'BYU', 2026,
    'Entered the 2026 draft from BYU with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/aj-dybantsa'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 1,
    'Won MVP for the United States at the 2025 FIBA U19 World Cup. 2025–26 BYU (35 games, 25.5 PPG, 6.8 RPG, 3.7 APG).'
);
