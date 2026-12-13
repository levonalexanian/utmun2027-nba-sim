INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'christian-anderson', 1643515, 'Christian Anderson', 'PG', NULL,
    73, 180, '2006-04-02', 'USA',
    'Texas Tech', 'Texas Tech', 2026,
    'Entered the 2026 draft from Texas Tech with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/christian-anderson'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 18,
    'Won gold with Germany at U18 EuroBasket in 2024 and silver at the 2025 FIBA U19 World Cup. 2024–25 Texas Tech (35 games, 10.6 PPG, 3.0 RPG, 2.2 APG). 2025–26 Texas Tech (33 games, 18.5 PPG, 3.6 RPG, 7.4 APG).'
);
