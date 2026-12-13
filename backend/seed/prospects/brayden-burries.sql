INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'brayden-burries', 1643415, 'Brayden Burries', 'SG', 'PG',
    76, 215, '2005-09-18', 'USA',
    'Arizona', 'Arizona', 2026,
    'Entered the 2026 draft from Arizona with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/brayden-burries'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 10,
    '2025–26 Arizona (39 games, 16.1 PPG, 4.9 RPG, 2.4 APG).'
);
