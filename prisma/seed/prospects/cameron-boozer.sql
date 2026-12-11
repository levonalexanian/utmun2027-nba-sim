INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'cameron-boozer', 1643409, 'Cameron Boozer', 'PF', NULL,
    80, 253, '2007-07-18', 'USA',
    'Duke', 'Duke', 2026,
    'Entered the 2026 draft from Duke with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/cameron-boozer'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 3,
    'Won MVP at the 2023 FIBA U16 Americas Championship and the 2024 U17 World Cup. 2025–26 Duke (38 games, 22.5 PPG, 10.2 RPG, 4.1 APG).'
);
