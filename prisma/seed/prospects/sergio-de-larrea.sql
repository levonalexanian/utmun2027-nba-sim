INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'sergio-de-larrea', 1643547, 'Sergio de Larrea', 'PG', 'SG',
    78, 205, '2005-12-04', 'Spain',
    NULL, 'Valencia Basket', 2026,
    'Entered the 2026 draft from Valencia Basket with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/sergio-de-larrea'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 29,
    'Played for Valencia’s academy, CB L’Horta Godella and Valencia Basket. Won the 2023 FIBA U19 World Cup with Spain. In 2025–26 he averaged 4.2 points and 2.2 assists in 31 EuroLeague games for Valencia.'
);
