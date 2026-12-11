INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'jack-kayil', 1643583, 'Jack Kayil', 'PG', NULL,
    77, 185, '2006-01-27', 'Germany',
    NULL, 'ALBA Berlin', 2026,
    'Entered the 2026 draft from ALBA Berlin with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/jack-kayil'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 35,
    'Played in ALBA Berlin’s academy, then averaged 10.5 points for Rasta Vechta II in the German ProA in 2023–24 and 7.7 for Mega Basket in the ABA League in 2024–25. Returned to ALBA Berlin in 2025–26 and won the Bundesliga and Basketball Champions League Best Young Player awards.'
);
