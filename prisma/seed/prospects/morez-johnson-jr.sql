INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'morez-johnson-jr', 1643516, 'Morez Johnson Jr.', 'PF', 'C',
    81, 250, '2006-01-25', 'USA',
    'Michigan', 'Michigan', 2026,
    'Entered the 2026 draft from Michigan with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/morez-johnson-jr'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 13,
    'Won gold with the United States at the 2024 FIBA U18 AmeriCup and 2025 U19 World Cup. 2024–25 Illinois (30 games, 7.0 PPG, 6.7 RPG, 0.3 APG). 2025–26 Michigan (40 games, 13.1 PPG, 7.3 RPG, 1.2 APG).'
);
