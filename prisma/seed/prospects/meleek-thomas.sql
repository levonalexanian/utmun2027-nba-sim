INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'meleek-thomas', 1643509, 'Meleek Thomas', 'SG', 'PG',
    75, 190, '2006-08-06', 'USA',
    'Arkansas', 'Arkansas', 2026,
    'Entered the 2026 draft from Arkansas with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/meleek-thomas'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 30,
    'Played at Overtime Elite in Atlanta before Arkansas. 2025–26 Arkansas (37 games, 15.6 PPG, 3.8 RPG, 2.5 APG).'
);
