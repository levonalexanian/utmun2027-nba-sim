INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'koa-peat', 1643520, 'Koa Peat', 'PF', NULL,
    79, 245, '2007-01-20', 'USA',
    'Arizona', 'Arizona', 2026,
    'Entered the 2026 draft from Arizona with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/koa-peat'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 27,
    '2025–26 Arizona (36 games, 14.1 PPG, 5.6 RPG, 2.6 APG).'
);
