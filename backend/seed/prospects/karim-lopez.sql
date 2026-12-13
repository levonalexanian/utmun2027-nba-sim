INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "jerseyNumber", "draftYear", "noHistoryReason"
)
VALUES (
    'karim-lopez', 1643510, 'Karim López', 'SF', NULL,
    80, 222, '2007-04-12', 'Mexico',
    NULL, 'New Zealand Breakers', '1', 2026,
    'Entered the 2026 draft from New Zealand Breakers with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/karim-lopez'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 15,
    'Played in Spain with Joventut Badalona before joining the New Zealand Breakers. In the NBL he averaged 9.6 points and 4.7 rebounds in 25 games in 2024–25, then 11.9 points and 6.1 rebounds in 30 games in 2025–26.'
);
