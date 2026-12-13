INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'baba-miller', 1642394, 'Baba Miller', 'SF', NULL,
    83, 208, '2004-02-07', 'Spain',
    'Cincinnati', 'Cincinnati', 2026,
    'Entered the 2026 draft from Cincinnati with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/baba-miller'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 34,
    'Played for Real Madrid in the EuroLeague and averaged 11.3 points for its B team in 2021–22. Won gold with Spain at the 2023 FIBA U19 World Cup. 2022–23 Florida State (15 games, 4.3 PPG, 3.7 RPG, 0.8 APG). 2023–24 Florida State (33 games, 7.6 PPG, 4.9 RPG, 1.4 APG). 2024–25 Florida Atlantic (34 games, 11.3 PPG, 7.0 RPG, 2.7 APG). 2025–26 Cincinnati (31 games, 13.0 PPG, 10.3 RPG, 3.7 APG).'
);
