SAVEPOINT league_invariants;

CREATE TEMP TABLE "injury_season_preflight" (
    "valid" INTEGER CONSTRAINT "existing injuries must reference games in the same season" CHECK ("valid" = 1)
);

INSERT INTO "injury_season_preflight"
SELECT NOT EXISTS (
    SELECT 1 FROM "Injury" i LEFT JOIN "Game" g ON g."id" = i."gameId"
    WHERE i."gameId" IS NOT NULL AND g."seasonId" IS NOT i."seasonId"
);

DROP TABLE "injury_season_preflight";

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

CREATE TRIGGER "Game_injury_season_update"
BEFORE UPDATE OF "seasonId" ON "Game"
WHEN NEW."seasonId" <> OLD."seasonId"
    AND EXISTS (SELECT 1 FROM "SimSeason" WHERE "id" = OLD."seasonId")
    AND EXISTS (SELECT 1 FROM "Injury" WHERE "gameId" = OLD."id" AND "seasonId" <> NEW."seasonId")
BEGIN
    SELECT RAISE(ABORT, 'game season must match its injuries');
END;

DROP INDEX "Injury_playerId_gamesRemaining_idx";

CREATE INDEX "Injury_playerId_seasonId_idx" ON "Injury"("playerId", "seasonId");

DROP INDEX "Game_seasonId_stage_day_homeTeamId_awayTeamId_key";

CREATE INDEX "Game_seasonId_stage_day_idx" ON "Game"("seasonId", "stage", "day");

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
    CONSTRAINT "HistoricalSeasonStat_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("seasonYear") = 'integer' AND "seasonYear" >= 1946),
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
    CHECK ("effectiveFieldGoalPct" BETWEEN 0 AND 1.5)
);

INSERT INTO "new_HistoricalSeasonStat" ("playerId", "seasonYear", "teamCode", "teamId", "games", "starts", "minutes", "points", "rebounds", "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls", "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted", "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct", "usagePct", "per", "winShares", "boxPlusMinus", "vorp")
SELECT "playerId", "seasonYear", "teamCode", "teamId", "games", "starts", "minutes", "points", "rebounds", "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls", "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted", "freeThrowsMade", "freeThrowsAttempted", "trueShootingPct", "effectiveFieldGoalPct", "usagePct", "per", "winShares", "boxPlusMinus", "vorp"
FROM "HistoricalSeasonStat";

DROP TABLE "HistoricalSeasonStat";

ALTER TABLE "new_HistoricalSeasonStat" RENAME TO "HistoricalSeasonStat";

CREATE INDEX "HistoricalSeasonStat_teamId_seasonYear_idx" ON "HistoricalSeasonStat"("teamId", "seasonYear");

CREATE TABLE "new_PlayerContract" (
    "playerId" INTEGER NOT NULL PRIMARY KEY,
    "status" TEXT NOT NULL,
    "salaryCost" INTEGER NOT NULL,
    "startSeasonYear" INTEGER NOT NULL,
    "endSeasonYear" INTEGER,
    CONSTRAINT "PlayerContract_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CHECK ("status" IN ('ACTIVE', 'EXPIRING')),
    CONSTRAINT "PlayerContract_expiring_end_year" CHECK ("status" <> 'EXPIRING' OR "endSeasonYear" IS NOT NULL),
    CHECK (typeof("salaryCost") = 'integer' AND "salaryCost" >= 1),
    CHECK (typeof("startSeasonYear") = 'integer' AND "startSeasonYear" >= 2026),
    CHECK ("endSeasonYear" IS NULL OR (typeof("endSeasonYear") = 'integer' AND "endSeasonYear" >= 2026 AND "endSeasonYear" >= "startSeasonYear"))
) WITHOUT ROWID;

INSERT INTO "new_PlayerContract" ("playerId", "status", "salaryCost", "startSeasonYear", "endSeasonYear")
SELECT "playerId", "status", "salaryCost", "startSeasonYear", "endSeasonYear"
FROM "PlayerContract";

DROP TABLE "PlayerContract";

ALTER TABLE "new_PlayerContract" RENAME TO "PlayerContract";

CREATE INDEX "PlayerContract_status_endSeasonYear_idx" ON "PlayerContract"("status", "endSeasonYear");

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
        OR ("minutes" = 0 AND "dnpReason" IS NOT NULL AND length(trim("dnpReason")) > 0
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
SELECT "gameId", "playerId", "teamId", "isStarter", "minutes", "dnpReason", "points", "rebounds", "offensiveRebounds", "defensiveRebounds", "assists", "steals", "blocks", "turnovers", "fouls", "fieldGoalsMade", "fieldGoalsAttempted", "threesMade", "threesAttempted", "freeThrowsMade", "freeThrowsAttempted", "plusMinus"
FROM "BoxScoreLine";

DROP TABLE "BoxScoreLine";

ALTER TABLE "new_BoxScoreLine" RENAME TO "BoxScoreLine";

CREATE INDEX "BoxScoreLine_playerId_gameId_idx" ON "BoxScoreLine"("playerId", "gameId");

CREATE INDEX "BoxScoreLine_gameId_teamId_idx" ON "BoxScoreLine"("gameId", "teamId");

CREATE INDEX "BoxScoreLine_teamId_gameId_idx" ON "BoxScoreLine"("teamId", "gameId");

RELEASE league_invariants;
