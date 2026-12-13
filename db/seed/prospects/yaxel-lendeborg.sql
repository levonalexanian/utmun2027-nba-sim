INSERT INTO "Player" (
    "slug", "nbaPlayerId", "name", "position", "secondaryPosition",
    "heightInches", "weightLbs", "birthDate", "country",
    "college", "previousTeam", "draftYear", "noHistoryReason"
)
VALUES (
    'yaxel-lendeborg', 1642865, 'Yaxel Lendeborg', 'PF', NULL,
    81, 241, '2002-09-30', 'USA',
    'Michigan', 'Michigan', 2026,
    'Entered the 2026 draft from Michigan with no prior NBA regular-season appearances. https://www.nba.com/draft/2026/prospects/yaxel-lendeborg'
);

INSERT INTO "DraftProspect" ("draftYear", "scoutingRank", "scoutingNotes")
VALUES (
    2026, 12,
    'Played three seasons at Arizona Western, averaging 12.0 points and 11.0 rebounds in 2021–22 and 17.2 points and 13.0 rebounds in 2022–23. 2023–24 UAB (35 games, 13.8 PPG, 10.6 RPG, 2.1 APG). 2024–25 UAB (37 games, 17.7 PPG, 11.4 RPG, 4.2 APG). 2025–26 Michigan (40 games, 15.1 PPG, 6.8 RPG, 3.2 APG).'
);
