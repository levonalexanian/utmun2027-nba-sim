INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'jaden-bradley', 1643558, 'Jaden Bradley', 'PG', NULL,
    75, 205, '2003-09-14', 'USA',
    'Arizona', 'Arizona', 2026,
    'Entered the 2026 draft from Arizona with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/jaden-bradley'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 42,
    '2022–23 Alabama (37 games, 6.4 PPG, 2.6 RPG, 3.1 APG). 2023–24 Arizona (36 games, 7.0 PPG, 2.4 RPG, 2.0 APG). 2024–25 Arizona (37 games, 12.1 PPG, 3.4 RPG, 3.7 APG). 2025–26 Arizona (39 games, 13.3 PPG, 3.4 RPG, 4.4 APG).'
);
