INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'hannes-steinbach', 1643419, 'Hannes Steinbach', 'PF', NULL,
    82, 248, '2006-05-01', 'Germany',
    'Washington', 'Washington', 2026,
    'Entered the 2026 draft from Washington with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/hannes-steinbach'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 14,
    'Averaged 7.2 points and 5.7 rebounds for Würzburg in 2024–25 and earned All-Star Five honors for Germany at the 2025 FIBA U19 World Cup. 2025–26 Washington (30 games, 18.5 PPG, 11.8 RPG, 1.6 APG).'
);
