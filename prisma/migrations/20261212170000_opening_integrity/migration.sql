PRAGMA foreign_keys=OFF;

SAVEPOINT opening_integrity;

CREATE TEMP TABLE "upgrade_check" (
    "valid" INTEGER CONSTRAINT "opening integrity migration requires disabled foreign keys" CHECK ("valid" = 1)
);

INSERT INTO "upgrade_check" SELECT "foreign_keys" = 0 FROM pragma_foreign_keys;

DROP TABLE "upgrade_check";

CREATE TEMP TABLE "saved_sequences" AS
SELECT "name", "seq" FROM "sqlite_sequence"
WHERE "name" IN ('Team', 'Player', 'SimSeason', 'DraftPick', 'Injury');

DROP TRIGGER "Game_injury_season_update";
DROP TRIGGER "Injury_game_season_update";

CREATE UNIQUE INDEX "Game_id_seasonId_key" ON "Game"("id", "seasonId");

CREATE TABLE "new_Team" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "name" TEXT NOT NULL,
    "abbreviation" TEXT NOT NULL,
    "conference" TEXT NOT NULL,
    "division" TEXT NOT NULL,
    "gmName" TEXT NOT NULL,
    "isExpansion" BOOLEAN NOT NULL DEFAULT false,
    CHECK (length("abbreviation") BETWEEN 2 AND 3 AND "abbreviation" NOT GLOB '*[^A-Z]*'
        AND "abbreviation" <> 'TOT'),
    CHECK (("conference" = 'EAST' AND "division" IN ('ATLANTIC', 'CENTRAL', 'SOUTHEAST'))
        OR ("conference" = 'WEST' AND "division" IN ('NORTHWEST', 'PACIFIC', 'SOUTHWEST'))),
    CHECK (typeof("name") = 'text' AND instr("name", char(0)) = 0
        AND length(trim("name", char(9,10,11,12,13,32,160,5760,8192,8193,8194,8195,8196,8197,8198,8199,8200,8201,8202,8232,8233,8239,8287,12288,65279))) > 0 AND typeof("gmName") = 'text' AND instr("gmName", char(0)) = 0
        AND length(trim("gmName", char(9,10,11,12,13,32,160,5760,8192,8193,8194,8195,8196,8197,8198,8199,8200,8201,8202,8232,8233,8239,8287,12288,65279))) > 0),
    CHECK ("isExpansion" IN (0, 1))
);

INSERT INTO "new_Team" ("id", "name", "abbreviation", "conference", "division", "gmName", "isExpansion")
SELECT "id", "name", "abbreviation", "conference", "division", "gmName", "isExpansion" FROM "Team";

DROP TABLE "Team";

ALTER TABLE "new_Team" RENAME TO "Team";

CREATE UNIQUE INDEX "Team_id_abbreviation_key" ON "Team"("id", "abbreviation");

CREATE UNIQUE INDEX "Team_name_key" ON "Team"("name");

CREATE UNIQUE INDEX "Team_abbreviation_key" ON "Team"("abbreviation");

CREATE INDEX "Team_conference_division_name_idx" ON "Team"("conference", "division", "name");

CREATE TABLE "new_Player" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "slug" TEXT NOT NULL,
    "nbaPlayerId" INTEGER,
    "name" TEXT NOT NULL,
    "position" TEXT NOT NULL,
    "secondaryPosition" TEXT,
    "heightInches" INTEGER,
    "weightLbs" INTEGER,
    "birthDate" TEXT,
    "country" TEXT,
    "college" TEXT,
    "previousTeam" TEXT,
    "draftYear" INTEGER,
    "draftPickNumber" INTEGER,
    "yearsPro" INTEGER NOT NULL DEFAULT 0,
    "jerseyNumber" TEXT,
    "salary2025Usd" INTEGER,
    "openingSalaryCost" INTEGER NOT NULL,
    "noHistoryReason" TEXT,
    CHECK (typeof("slug") = 'text' AND instr("slug", char(0)) = 0 AND length("slug") BETWEEN 1 AND 80
         AND "slug" NOT GLOB '*[^a-z0-9-]*' AND "slug" NOT LIKE '-%'
        AND "slug" NOT LIKE '%-' AND "slug" NOT LIKE '%--%'),
    CHECK (typeof("name") = 'text' AND instr("name", char(0)) = 0
        AND length(trim("name", char(9,10,11,12,13,32,160,5760,8192,8193,8194,8195,8196,8197,8198,8199,8200,8201,8202,8232,8233,8239,8287,12288,65279))) > 0),
    CHECK ("position" IN ('PG', 'SG', 'SF', 'PF', 'C')),
    CHECK ("secondaryPosition" IN ('PG', 'SG', 'SF', 'PF', 'C') AND "secondaryPosition" <> "position"),
    CHECK (typeof("yearsPro") = 'integer' AND "yearsPro" >= 0),
    CHECK ("heightInches" IS NULL OR (typeof("heightInches") = 'integer' AND "heightInches" >= 1)),
    CHECK ("weightLbs" IS NULL OR (typeof("weightLbs") = 'integer' AND "weightLbs" >= 1)),
    CHECK ("nbaPlayerId" IS NULL OR (typeof("nbaPlayerId") = 'integer' AND "nbaPlayerId" >= 1)),
    CHECK ("draftYear" IS NULL OR (typeof("draftYear") = 'integer' AND "draftYear" >= 1947)),
    CHECK ("draftPickNumber" IS NULL OR (typeof("draftPickNumber") = 'integer' AND "draftPickNumber" >= 1 AND "draftYear" IS NOT NULL)),
    CHECK ("salary2025Usd" IS NULL OR (typeof("salary2025Usd") = 'integer' AND "salary2025Usd" >= 0)),
    CHECK (typeof("openingSalaryCost") = 'integer' AND "openingSalaryCost" BETWEEN 1 AND 4)
);

INSERT INTO "new_Player" ("id", "slug", "nbaPlayerId", "name", "position", "secondaryPosition", "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam", "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd", "openingSalaryCost", "noHistoryReason")
SELECT "id", "slug", "nbaPlayerId", "name", "position", "secondaryPosition", "heightInches", "weightLbs", "birthDate", "country", "college", "previousTeam", "draftYear", "draftPickNumber", "yearsPro", "jerseyNumber", "salary2025Usd", "openingSalaryCost", "noHistoryReason" FROM "Player";

DROP TABLE "Player";

ALTER TABLE "new_Player" RENAME TO "Player";

CREATE UNIQUE INDEX "Player_slug_key" ON "Player"("slug");

CREATE UNIQUE INDEX "Player_nbaPlayerId_key" ON "Player"("nbaPlayerId");

CREATE INDEX "Player_name_idx" ON "Player"("name" COLLATE NOCASE);

CREATE TABLE "new_SimSeason" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "startYear" INTEGER NOT NULL,
    "seed" BIGINT NOT NULL,
    "lotterySeed" BIGINT,
    "lotteryRevealedCount" INTEGER NOT NULL DEFAULT 0,
    "phase" TEXT NOT NULL,
    "salaryCap" INTEGER NOT NULL,
    "maxIndividualSalary" INTEGER NOT NULL,
    "tradeDeadlinePassed" BOOLEAN NOT NULL DEFAULT false,
    "regularSeasonDay" INTEGER NOT NULL DEFAULT 0,
    CHECK (typeof("startYear") = 'integer' AND "startYear" >= 2026),
    CHECK (typeof("seed") = 'integer' AND "seed" BETWEEN 0 AND 9007199254740991),
    CHECK ("lotterySeed" IS NULL OR (typeof("lotterySeed") = 'integer' AND "lotterySeed" BETWEEN 0 AND 9007199254740991)),
    CHECK (typeof("lotteryRevealedCount") = 'integer' AND "lotteryRevealedCount" BETWEEN 0 AND 16),
    CHECK ("lotterySeed" IS NOT NULL OR "lotteryRevealedCount" = 0),
    CHECK ("phase" IN ('EXPANSION_DRAFT', 'DRAFT_LOTTERY', 'DRAFT', 'FREE_AGENCY', 'OFFSEASON', 'REGULAR_SEASON', 'PLAY_IN', 'PLAYOFFS', 'COMPLETE')),
    CHECK (typeof("salaryCap") = 'integer' AND "salaryCap" >= 1),
    CHECK (typeof("maxIndividualSalary") = 'integer' AND "maxIndividualSalary" BETWEEN 1 AND "salaryCap"),
    CHECK ("tradeDeadlinePassed" IN (0, 1)),
    CHECK (typeof("regularSeasonDay") = 'integer' AND "regularSeasonDay" >= 0)
);

INSERT INTO "new_SimSeason" ("id", "startYear", "seed", "lotterySeed", "lotteryRevealedCount", "phase", "salaryCap", "maxIndividualSalary", "tradeDeadlinePassed", "regularSeasonDay")
SELECT "id", "startYear", "seed", "lotterySeed", "lotteryRevealedCount", "phase", "salaryCap", "maxIndividualSalary", "tradeDeadlinePassed", "regularSeasonDay" FROM "SimSeason";

DROP TABLE "SimSeason";

ALTER TABLE "new_SimSeason" RENAME TO "SimSeason";

CREATE UNIQUE INDEX "SimSeason_startYear_key" ON "SimSeason"("startYear");

CREATE TABLE "new_ExpansionDraft" (
    "seasonId" INTEGER NOT NULL PRIMARY KEY,
    "firstTeamId" INTEGER,
    "protectionsLockedAt" DATETIME,
    "completedAt" DATETIME,
    CONSTRAINT "ExpansionDraft_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "ExpansionDraft_firstTeamId_fkey" FOREIGN KEY ("firstTeamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK ("protectionsLockedAt" IS NULL OR typeof("protectionsLockedAt") = 'integer'),
    CHECK ("completedAt" IS NULL OR typeof("completedAt") = 'integer'),
    CHECK ("completedAt" IS NULL OR ("protectionsLockedAt" IS NOT NULL AND "completedAt" >= "protectionsLockedAt" AND "firstTeamId" IS NOT NULL))
) WITHOUT ROWID;

INSERT INTO "new_ExpansionDraft" ("seasonId", "firstTeamId", "protectionsLockedAt", "completedAt")
SELECT "seasonId", "firstTeamId",
    CASE WHEN typeof("protectionsLockedAt") = 'text' THEN
        coalesce(CAST(round((julianday("protectionsLockedAt") - 2440587.5) * 86400000) AS INTEGER), 'invalid')
    ELSE "protectionsLockedAt" END,
    CASE WHEN typeof("completedAt") = 'text' THEN
        coalesce(CAST(round((julianday("completedAt") - 2440587.5) * 86400000) AS INTEGER), 'invalid')
    ELSE "completedAt" END FROM "ExpansionDraft";

DROP TABLE "ExpansionDraft";

ALTER TABLE "new_ExpansionDraft" RENAME TO "ExpansionDraft";

CREATE TABLE "new_DraftPick" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "draftYear" INTEGER NOT NULL,
    "round" INTEGER NOT NULL,
    "originalTeamId" INTEGER NOT NULL,
    "ownerTeamId" INTEGER,
    "originalPickNumber" INTEGER,
    "pickNumber" INTEGER,
    "status" TEXT NOT NULL DEFAULT 'AVAILABLE',
    "protectionNotes" TEXT,
    "resolutionNotes" TEXT,
    "resolvedAt" DATETIME,
    "selectedProspectId" INTEGER,
    "moraleBoost" BOOLEAN NOT NULL DEFAULT false,
    CONSTRAINT "DraftPick_originalTeamId_fkey" FOREIGN KEY ("originalTeamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "DraftPick_ownerTeamId_fkey" FOREIGN KEY ("ownerTeamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "DraftPick_selectedProspectId_draftYear_fkey" FOREIGN KEY ("selectedProspectId", "draftYear") REFERENCES "DraftProspect" ("id", "draftYear") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("draftYear") = 'integer' AND "draftYear" >= 2026),
    CHECK (typeof("round") = 'integer' AND "round" BETWEEN 1 AND 2),
    CHECK ("originalPickNumber" IS NULL OR (typeof("originalPickNumber") = 'integer' AND
        "draftYear" = 2026 AND "originalPickNumber" BETWEEN 30 * ("round" - 1) + 1 AND 30 * "round")),
    CHECK ("pickNumber" IS NULL OR (typeof("pickNumber") = 'integer' AND
        "pickNumber" BETWEEN 32 * ("round" - 1) + 1 AND 32 * "round")),
    CHECK ("status" IN ('AVAILABLE', 'UNRESOLVED', 'USED', 'FORFEITED')),
    CHECK ("status" NOT IN ('AVAILABLE', 'USED') OR "ownerTeamId" IS NOT NULL),
    CHECK (("status" = 'USED') = ("selectedProspectId" IS NOT NULL)),
    CHECK ("status" <> 'USED' OR "pickNumber" IS NOT NULL),
    CHECK ("status" <> 'UNRESOLVED' OR length(trim(coalesce("protectionNotes", ''))) > 0),
    CHECK ("moraleBoost" IN (0, 1) AND ("moraleBoost" = 0 OR "status" = 'USED'))
);

INSERT INTO "new_DraftPick" ("id", "draftYear", "round", "originalTeamId", "ownerTeamId", "originalPickNumber", "pickNumber", "status", "protectionNotes", "resolutionNotes", "resolvedAt", "selectedProspectId", "moraleBoost")
SELECT "id", "draftYear", "round", "originalTeamId", "ownerTeamId", "originalPickNumber", "pickNumber", "status", "protectionNotes", "resolutionNotes", "resolvedAt", "selectedProspectId", "moraleBoost" FROM "DraftPick";

DROP TABLE "DraftPick";

ALTER TABLE "new_DraftPick" RENAME TO "DraftPick";

CREATE UNIQUE INDEX "DraftPick_selectedProspectId_draftYear_key" ON "DraftPick"("selectedProspectId", "draftYear");

CREATE INDEX "DraftPick_ownerTeamId_draftYear_round_idx" ON "DraftPick"("ownerTeamId", "draftYear", "round");

CREATE INDEX "DraftPick_originalTeamId_draftYear_round_idx" ON "DraftPick"("originalTeamId", "draftYear", "round");

CREATE UNIQUE INDEX "DraftPick_draftYear_round_originalTeamId_key" ON "DraftPick"("draftYear", "round", "originalTeamId");

CREATE UNIQUE INDEX "DraftPick_draftYear_originalPickNumber_key" ON "DraftPick"("draftYear", "originalPickNumber");

CREATE UNIQUE INDEX "DraftPick_draftYear_pickNumber_key" ON "DraftPick"("draftYear", "pickNumber");

CREATE TABLE "new_HistoricalSeasonStat" (
    "playerId" INTEGER NOT NULL,
    "seasonYear" INTEGER NOT NULL,
    "teamCode" TEXT NOT NULL,
    "teamId" INTEGER,
    "games" INTEGER NOT NULL,
    "starts" INTEGER NOT NULL,
    "minutes" INTEGER NOT NULL,
    "points" INTEGER NOT NULL,
    "rebounds" INTEGER NOT NULL,
    "offensiveRebounds" INTEGER NOT NULL,
    "defensiveRebounds" INTEGER NOT NULL,
    "assists" INTEGER NOT NULL,
    "steals" INTEGER NOT NULL,
    "blocks" INTEGER NOT NULL,
    "turnovers" INTEGER NOT NULL,
    "fouls" INTEGER NOT NULL,
    "fieldGoalsMade" INTEGER NOT NULL,
    "fieldGoalsAttempted" INTEGER NOT NULL,
    "threesMade" INTEGER NOT NULL,
    "threesAttempted" INTEGER NOT NULL,
    "freeThrowsMade" INTEGER NOT NULL,
    "freeThrowsAttempted" INTEGER NOT NULL,
    "trueShootingPct" REAL,
    "effectiveFieldGoalPct" REAL,
    "usagePct" REAL,
    "per" REAL,
    "winShares" REAL,
    "boxPlusMinus" REAL,
    "vorp" REAL,

    PRIMARY KEY ("playerId", "seasonYear", "teamCode"),
    CONSTRAINT "HistoricalSeasonStat_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "HistoricalSeasonStat_teamId_teamCode_fkey" FOREIGN KEY ("teamId", "teamCode") REFERENCES "Team" ("id", "abbreviation") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("seasonYear") = 'integer' AND "seasonYear" >= 1946),
    CHECK (typeof("teamCode") = 'text'),
    CHECK (("teamCode" = 'TOT' AND "teamId" IS NULL) OR ("teamCode" <> 'TOT' AND "teamId" IS NOT NULL)),
    CHECK (typeof("games") = 'integer' AND "games" >= 1),
    CHECK (typeof("starts") = 'integer' AND "starts" >= 0 AND "starts" <= "games"),
    CHECK (typeof("minutes") = 'integer' AND "minutes" >= 0),
    CHECK (typeof("points") = 'integer' AND "points" >= 0 AND
        typeof("rebounds") = 'integer' AND "rebounds" >= 0 AND
        typeof("offensiveRebounds") = 'integer' AND "offensiveRebounds" >= 0 AND
        typeof("defensiveRebounds") = 'integer' AND "defensiveRebounds" >= 0 AND
        typeof("assists") = 'integer' AND "assists" >= 0 AND
        typeof("steals") = 'integer' AND "steals" >= 0 AND
        typeof("blocks") = 'integer' AND "blocks" >= 0 AND
        typeof("turnovers") = 'integer' AND "turnovers" >= 0 AND
        typeof("fouls") = 'integer' AND "fouls" >= 0 AND
        typeof("fieldGoalsMade") = 'integer' AND "fieldGoalsMade" >= 0 AND
        typeof("fieldGoalsAttempted") = 'integer' AND "fieldGoalsAttempted" >= 0 AND
        typeof("threesMade") = 'integer' AND "threesMade" >= 0 AND
        typeof("threesAttempted") = 'integer' AND "threesAttempted" >= 0 AND
        typeof("freeThrowsMade") = 'integer' AND "freeThrowsMade" >= 0 AND
        typeof("freeThrowsAttempted") = 'integer' AND "freeThrowsAttempted" >= 0),
    CHECK ("rebounds" = "offensiveRebounds" + "defensiveRebounds"),
    CHECK ("points" = 2 * "fieldGoalsMade" + "threesMade" + "freeThrowsMade"),
    CHECK ("threesMade" <= "threesAttempted" AND "threesMade" <= "fieldGoalsMade"
        AND "fieldGoalsMade" - "threesMade" <= "fieldGoalsAttempted" - "threesAttempted"
        AND "freeThrowsMade" <= "freeThrowsAttempted"),
    CHECK ("usagePct" IS NULL OR (typeof("usagePct") IN ('integer', 'real') AND abs("usagePct") < 1e999)),
    CHECK ("trueShootingPct" IS NULL OR (typeof("trueShootingPct") IN ('integer', 'real') AND abs("trueShootingPct") < 1e999)),
    CHECK ("effectiveFieldGoalPct" IS NULL OR (typeof("effectiveFieldGoalPct") IN ('integer', 'real') AND abs("effectiveFieldGoalPct") < 1e999)),
    CHECK ("per" IS NULL OR (typeof("per") IN ('integer', 'real') AND abs("per") < 1e999)),
    CHECK ("winShares" IS NULL OR (typeof("winShares") IN ('integer', 'real') AND abs("winShares") < 1e999)),
    CHECK ("boxPlusMinus" IS NULL OR (typeof("boxPlusMinus") IN ('integer', 'real') AND abs("boxPlusMinus") < 1e999)),
    CHECK ("vorp" IS NULL OR (typeof("vorp") IN ('integer', 'real') AND abs("vorp") < 1e999)),
    CHECK ("usagePct" BETWEEN 0 AND 1),
    CHECK ("trueShootingPct" >= 0),
    CHECK ("trueShootingPct" IS NULL OR (
        "fieldGoalsAttempted" + 0.44 * "freeThrowsAttempted" > 0 AND
        abs("trueShootingPct" - "points" / (2.0 * ("fieldGoalsAttempted" + 0.44 * "freeThrowsAttempted"))) <= 0.00050001)),
    CHECK ("effectiveFieldGoalPct" IS NULL OR ("fieldGoalsAttempted" > 0 AND
        abs("effectiveFieldGoalPct" - ("fieldGoalsMade" + 0.5 * "threesMade") / "fieldGoalsAttempted") <= 0.00050001)),
    CHECK ("effectiveFieldGoalPct" BETWEEN 0 AND 1.5)
);

INSERT INTO "new_HistoricalSeasonStat" ("playerId", "seasonYear", "teamCode", "teamId", "games", "starts", "minutes", "points", "rebounds", "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls", "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted", "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct", "usagePct", "per", "winShares", "boxPlusMinus", "vorp")
SELECT "playerId", "seasonYear", "teamCode", "teamId", "games", "starts", "minutes", "points", "rebounds", "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls", "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted", "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct", "usagePct", "per", "winShares", "boxPlusMinus", "vorp" FROM "HistoricalSeasonStat";

DROP TABLE "HistoricalSeasonStat";

ALTER TABLE "new_HistoricalSeasonStat" RENAME TO "HistoricalSeasonStat";

CREATE INDEX "HistoricalSeasonStat_teamId_seasonYear_idx" ON "HistoricalSeasonStat"("teamId", "seasonYear");

CREATE TABLE "new_BoxScoreLine" (
    "gameId" INTEGER NOT NULL,
    "playerId" INTEGER NOT NULL,
    "teamId" INTEGER NOT NULL,
    "isStarter" BOOLEAN NOT NULL DEFAULT false,
    "minutes" REAL NOT NULL,
    "dnpReason" TEXT,
    "points" INTEGER NOT NULL,
    "rebounds" INTEGER NOT NULL,
    "offensiveRebounds" INTEGER NOT NULL,
    "defensiveRebounds" INTEGER NOT NULL,
    "assists" INTEGER NOT NULL,
    "steals" INTEGER NOT NULL,
    "blocks" INTEGER NOT NULL,
    "turnovers" INTEGER NOT NULL,
    "fouls" INTEGER NOT NULL,
    "fieldGoalsMade" INTEGER NOT NULL,
    "fieldGoalsAttempted" INTEGER NOT NULL,
    "threesMade" INTEGER NOT NULL,
    "threesAttempted" INTEGER NOT NULL,
    "freeThrowsMade" INTEGER NOT NULL,
    "freeThrowsAttempted" INTEGER NOT NULL,
    "plusMinus" INTEGER NOT NULL,

    PRIMARY KEY ("gameId", "playerId"),
    CONSTRAINT "BoxScoreLine_gameId_fkey" FOREIGN KEY ("gameId") REFERENCES "Game" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "BoxScoreLine_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "BoxScoreLine_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK ("isStarter" IN (0, 1)),
    CHECK (typeof("minutes") IN ('integer', 'real') AND "minutes" >= 0 AND "minutes" < 1e999),
    CHECK (typeof("plusMinus") = 'integer'),
    CHECK (("minutes" > 0 AND "dnpReason" IS NULL)
        OR ("minutes" = 0 AND "dnpReason" IS NOT NULL AND typeof("dnpReason") = 'text' AND instr("dnpReason", char(0)) = 0
        AND length(trim("dnpReason", char(9,10,11,12,13,32,160,5760,8192,8193,8194,8195,8196,8197,8198,8199,8200,8201,8202,8232,8233,8239,8287,12288,65279))) > 0
            AND "isStarter" = 0 AND "plusMinus" = 0 AND "points" = 0 AND "rebounds" = 0
            AND "assists" = 0 AND "steals" = 0 AND "blocks" = 0 AND "turnovers" = 0 AND "fouls" = 0
            AND "fieldGoalsAttempted" = 0 AND "freeThrowsAttempted" = 0 AND "threesAttempted" = 0)),
    CHECK (typeof("points") = 'integer' AND "points" >= 0 AND
        typeof("rebounds") = 'integer' AND "rebounds" >= 0 AND
        typeof("offensiveRebounds") = 'integer' AND "offensiveRebounds" >= 0 AND
        typeof("defensiveRebounds") = 'integer' AND "defensiveRebounds" >= 0 AND
        typeof("assists") = 'integer' AND "assists" >= 0 AND
        typeof("steals") = 'integer' AND "steals" >= 0 AND
        typeof("blocks") = 'integer' AND "blocks" >= 0 AND
        typeof("turnovers") = 'integer' AND "turnovers" >= 0 AND
        typeof("fouls") = 'integer' AND "fouls" >= 0 AND
        typeof("fieldGoalsMade") = 'integer' AND "fieldGoalsMade" >= 0 AND
        typeof("fieldGoalsAttempted") = 'integer' AND "fieldGoalsAttempted" >= 0 AND
        typeof("threesMade") = 'integer' AND "threesMade" >= 0 AND
        typeof("threesAttempted") = 'integer' AND "threesAttempted" >= 0 AND
        typeof("freeThrowsMade") = 'integer' AND "freeThrowsMade" >= 0 AND
        typeof("freeThrowsAttempted") = 'integer' AND "freeThrowsAttempted" >= 0),
    CHECK ("rebounds" = "offensiveRebounds" + "defensiveRebounds"),
    CHECK ("points" = 2 * "fieldGoalsMade" + "threesMade" + "freeThrowsMade"),
    CHECK ("threesMade" <= "threesAttempted" AND "threesMade" <= "fieldGoalsMade"
        AND "fieldGoalsMade" - "threesMade" <= "fieldGoalsAttempted" - "threesAttempted"
        AND "freeThrowsMade" <= "freeThrowsAttempted")
);

INSERT INTO "new_BoxScoreLine" ("gameId", "playerId", "teamId", "isStarter", "minutes", "dnpReason", "points", "rebounds", "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls", "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted", "freeThrowsMade", "freeThrowsAttempted", "plusMinus")
SELECT "gameId", "playerId", "teamId", "isStarter", "minutes", "dnpReason", "points", "rebounds", "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls", "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted", "freeThrowsMade", "freeThrowsAttempted", "plusMinus" FROM "BoxScoreLine";

DROP TABLE "BoxScoreLine";

ALTER TABLE "new_BoxScoreLine" RENAME TO "BoxScoreLine";

CREATE INDEX "BoxScoreLine_playerId_gameId_idx" ON "BoxScoreLine"("playerId", "gameId");

CREATE INDEX "BoxScoreLine_gameId_teamId_idx" ON "BoxScoreLine"("gameId", "teamId");

CREATE INDEX "BoxScoreLine_teamId_gameId_idx" ON "BoxScoreLine"("teamId", "gameId");

CREATE TABLE "new_Injury" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "playerId" INTEGER NOT NULL,
    "seasonId" INTEGER NOT NULL,
    "gameId" INTEGER,
    "description" TEXT NOT NULL,
    "gamesOut" INTEGER NOT NULL,
    "gamesRemaining" INTEGER NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "Injury_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Injury_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Injury_gameId_fkey" FOREIGN KEY ("gameId") REFERENCES "Game" ("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "Injury_gameId_seasonId_fkey" FOREIGN KEY ("gameId", "seasonId") REFERENCES "Game" ("id", "seasonId")
        ON DELETE NO ACTION ON UPDATE NO ACTION DEFERRABLE INITIALLY DEFERRED,
    CHECK (typeof("gamesOut") = 'integer' AND "gamesOut" >= 1),
    CHECK (typeof("gamesRemaining") = 'integer' AND "gamesRemaining" >= 0 AND "gamesRemaining" <= "gamesOut"),
    CHECK (length(trim("description")) > 0)
);

INSERT INTO "new_Injury" ("id", "playerId", "seasonId", "gameId", "description", "gamesOut", "gamesRemaining", "createdAt")
SELECT "id", "playerId", "seasonId", "gameId", "description", "gamesOut", "gamesRemaining", "createdAt" FROM "Injury";

DROP TABLE "Injury";

ALTER TABLE "new_Injury" RENAME TO "Injury";

CREATE INDEX "Injury_seasonId_gameId_idx" ON "Injury"("seasonId", "gameId");

CREATE INDEX "Injury_gameId_idx" ON "Injury"("gameId");

CREATE INDEX "Injury_active_by_player_season" ON "Injury"("playerId", "seasonId", "gamesRemaining" DESC, "id" DESC) WHERE "gamesRemaining" > 0;

CREATE TRIGGER "Injury_game_season_insert"
BEFORE INSERT ON "Injury"
WHEN NEW."gameId" IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM "Game" WHERE "id" = NEW."gameId" AND "seasonId" = NEW."seasonId"
)
BEGIN
    SELECT RAISE(ABORT, 'injury game must belong to the same season');
END;

CREATE TRIGGER "Injury_game_season_update"
BEFORE UPDATE OF "gameId", "seasonId" ON "Injury"
WHEN NEW."gameId" IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM "Game" WHERE "id" = NEW."gameId" AND "seasonId" = NEW."seasonId"
) AND NOT (
    NEW."gameId" IS OLD."gameId" AND NEW."seasonId" <> OLD."seasonId"
    AND NOT EXISTS (SELECT 1 FROM "SimSeason" WHERE "id" = OLD."seasonId")
)
BEGIN
    SELECT RAISE(ABORT, 'injury game must belong to the same season');
END;

CREATE INDEX "Injury_playerId_seasonId_idx" ON "Injury"("playerId", "seasonId");

CREATE TRIGGER "Game_injury_season_update"
BEFORE UPDATE OF "seasonId" ON "Game"
WHEN NEW."seasonId" <> OLD."seasonId"
    AND EXISTS (SELECT 1 FROM "SimSeason" WHERE "id" = OLD."seasonId")
    AND EXISTS (SELECT 1 FROM "Injury" WHERE "gameId" = OLD."id" AND "seasonId" <> NEW."seasonId")
BEGIN
    SELECT RAISE(ABORT, 'game season must match its injuries');
END;

DROP INDEX "PlayerContract_status_endSeasonYear_idx";

CREATE INDEX "PlayerContract_endSeasonYear_idx" ON "PlayerContract"("endSeasonYear");

DROP INDEX "PopularityLog_seasonId_createdAt_id_idx";

CREATE INDEX "PopularityLog_seasonId_id_idx" ON "PopularityLog"("seasonId", "id");

DROP INDEX "Trade_seasonId_status_createdAt_idx";

CREATE INDEX "Trade_seasonId_id_idx" ON "Trade"("seasonId", "id");

CREATE INDEX "Trade_seasonId_status_id_idx" ON "Trade"("seasonId", "status", "id");

DROP INDEX "LeagueTransaction_seasonId_isPublic_simDay_id_idx";

CREATE INDEX "LeagueTransaction_seasonId_isPublic_id_idx" ON "LeagueTransaction"("seasonId", "isPublic", "id");

UPDATE "sqlite_sequence" SET "seq" = max("seq", (
    SELECT s."seq" FROM "saved_sequences" s WHERE s."name" = "sqlite_sequence"."name"
)) WHERE "name" IN (SELECT "name" FROM "saved_sequences");

INSERT INTO "sqlite_sequence" ("name", "seq")
SELECT s."name", s."seq" FROM "saved_sequences" s
WHERE NOT EXISTS (SELECT 1 FROM "sqlite_sequence" q WHERE q."name" = s."name");

DROP TABLE "saved_sequences";

CREATE TEMP TABLE "upgrade_check" (
    "valid" INTEGER CONSTRAINT "opening integrity migration must preserve foreign keys" CHECK ("valid" = 1)
);

INSERT INTO "upgrade_check" SELECT NOT EXISTS (SELECT 1 FROM pragma_foreign_key_check);

DROP TABLE "upgrade_check";

RELEASE opening_integrity;

PRAGMA foreign_keys=ON;
