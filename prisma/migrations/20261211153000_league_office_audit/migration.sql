PRAGMA foreign_keys=OFF;

ALTER TABLE "FreeAgent" ADD COLUMN "bidRound" INTEGER NOT NULL DEFAULT 1;

CREATE TABLE "new_FreeAgentBid" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "freeAgentId" INTEGER NOT NULL,
    "teamId" INTEGER NOT NULL,
    "attempt" INTEGER NOT NULL,
    "salaryCost" INTEGER NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'PENDING',
    "notes" TEXT,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "decidedAt" DATETIME,
    "bidRound" INTEGER NOT NULL DEFAULT 1,
    CONSTRAINT "FreeAgentBid_freeAgentId_fkey" FOREIGN KEY ("freeAgentId") REFERENCES "FreeAgent" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "FreeAgentBid_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("attempt") = 'integer' AND "attempt" BETWEEN 1 AND 2),
    CHECK (typeof("salaryCost") = 'integer' AND "salaryCost" >= 1),
    CHECK ("status" IN ('PENDING', 'APPROVED', 'REJECTED', 'WITHDRAWN'))
);

INSERT INTO "new_FreeAgentBid" ("id", "freeAgentId", "teamId", "attempt", "salaryCost", "status", "notes", "createdAt", "decidedAt")
SELECT "id", "freeAgentId", "teamId", "attempt", "salaryCost", "status", "notes", "createdAt", "decidedAt" FROM "FreeAgentBid";

DROP TABLE "FreeAgentBid";

ALTER TABLE "new_FreeAgentBid" RENAME TO "FreeAgentBid";

CREATE INDEX "FreeAgentBid_freeAgentId_status_idx" ON "FreeAgentBid"("freeAgentId", "status");

CREATE INDEX "FreeAgentBid_teamId_status_idx" ON "FreeAgentBid"("teamId", "status");

CREATE UNIQUE INDEX "FreeAgentBid_freeAgentId_bidRound_teamId_attempt_key" ON "FreeAgentBid"("freeAgentId", "bidRound", "teamId", "attempt");

CREATE UNIQUE INDEX "FreeAgentBid_one_approved_per_listing" ON "FreeAgentBid"("freeAgentId", "bidRound") WHERE "status" = 'APPROVED';

CREATE TABLE "new_LeagueTransaction" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "seasonId" INTEGER NOT NULL,
    "kind" TEXT NOT NULL,
    "notes" TEXT NOT NULL,
    "before" JSONB,
    "after" JSONB,
    "actorNote" TEXT,
    "simDay" INTEGER NOT NULL,
    "isPublic" BOOLEAN NOT NULL DEFAULT false,
    "snapshotFile" TEXT,
    "playerId" INTEGER,
    "tradeId" INTEGER,
    "draftPickId" INTEGER,
    "freeAgentBidId" INTEGER,
    "expansionPickId" INTEGER,
    "revertsId" INTEGER,
    "rolledBackById" INTEGER,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "LeagueTransaction_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "LeagueTransaction_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "LeagueTransaction_tradeId_fkey" FOREIGN KEY ("tradeId") REFERENCES "Trade" ("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "LeagueTransaction_draftPickId_fkey" FOREIGN KEY ("draftPickId") REFERENCES "DraftPick" ("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "LeagueTransaction_freeAgentBidId_fkey" FOREIGN KEY ("freeAgentBidId") REFERENCES "FreeAgentBid" ("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "LeagueTransaction_expansionPickId_fkey" FOREIGN KEY ("expansionPickId") REFERENCES "ExpansionPick" ("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "LeagueTransaction_revertsId_fkey" FOREIGN KEY ("revertsId") REFERENCES "LeagueTransaction" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "LeagueTransaction_rolledBackById_fkey" FOREIGN KEY ("rolledBackById") REFERENCES "LeagueTransaction" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("simDay") = 'integer' AND "simDay" >= 0),
    CHECK ("isPublic" IN (0, 1)),
    CHECK ("kind" NOT IN ('TACTICS_EDIT', 'STAFF_EDIT', 'ROLLBACK', 'TRADE_PENDING', 'TRADE_REJECTED', 'FREE_AGENT_BID', 'FREE_AGENT_CLOSED', 'POSTSEASON_REVEAL', 'SNAPSHOT_CREATED') OR "isPublic" = 0),
    CHECK ("snapshotFile" IS NULL OR length(trim("snapshotFile")) > 0),
    CHECK ("kind" <> 'ROLLBACK' OR "revertsId" IS NOT NULL),
    CHECK ("kind" IN ('TRADE_APPROVED', 'TRADE_PENDING', 'TRADE_REJECTED', 'TRADE_REVERTED', 'FREE_AGENT_SIGNED', 'FREE_AGENT_LISTED', 'FREE_AGENT_BID', 'FREE_AGENT_CLOSED', 'PLAYER_RELEASED', 'DRAFT_SELECTION', 'DRAFT_PICK_RESOLVED', 'DRAFT_PICK_PASSED', 'DRAFT_RESET', 'EXPANSION_SELECTION', 'ROSTER_EDIT', 'CONTRACT_EDIT', 'TACTICS_EDIT', 'STAFF_EDIT', 'SETTINGS_EDIT', 'PHASE_CHANGE', 'POSTSEASON_REVEAL', 'SNAPSHOT_CREATED', 'SIM_RUN', 'INJURY_EDIT', 'POPULARITY_EDIT', 'DRAFT_LOTTERY', 'ROLLBACK')),
    CHECK ("before" IS NULL OR json_valid("before")),
    CHECK ("after" IS NULL OR json_valid("after")),
    CHECK ("revertsId" IS NULL OR "revertsId" < "id"),
    CHECK ("rolledBackById" IS NULL OR "rolledBackById" > "id")
);

INSERT INTO "new_LeagueTransaction" ("id", "seasonId", "kind", "notes", "before", "after", "actorNote", "simDay", "isPublic", "snapshotFile", "playerId", "tradeId", "draftPickId", "freeAgentBidId", "expansionPickId", "revertsId", "rolledBackById", "createdAt")
SELECT "id", "seasonId", "kind", "notes", "before", "after", "actorNote", "simDay", "isPublic", "snapshotFile", "playerId", "tradeId", "draftPickId", "freeAgentBidId", "expansionPickId", "revertsId", "rolledBackById", "createdAt" FROM "LeagueTransaction";

DROP TABLE "LeagueTransaction";

ALTER TABLE "new_LeagueTransaction" RENAME TO "LeagueTransaction";

CREATE UNIQUE INDEX "LeagueTransaction_snapshotFile_key" ON "LeagueTransaction"("snapshotFile");

CREATE INDEX "LeagueTransaction_revertsId_idx" ON "LeagueTransaction"("revertsId");

CREATE INDEX "LeagueTransaction_rolledBackById_idx" ON "LeagueTransaction"("rolledBackById");

CREATE INDEX "LeagueTransaction_seasonId_createdAt_id_idx" ON "LeagueTransaction"("seasonId", "createdAt", "id");

CREATE INDEX "LeagueTransaction_seasonId_isPublic_simDay_id_idx" ON "LeagueTransaction"("seasonId", "isPublic", "simDay", "id");

CREATE INDEX "LeagueTransaction_playerId_createdAt_id_idx" ON "LeagueTransaction"("playerId", "createdAt", "id");

CREATE INDEX "LeagueTransaction_tradeId_idx" ON "LeagueTransaction"("tradeId");

CREATE INDEX "LeagueTransaction_draftPickId_idx" ON "LeagueTransaction"("draftPickId");

CREATE INDEX "LeagueTransaction_freeAgentBidId_idx" ON "LeagueTransaction"("freeAgentBidId");

CREATE INDEX "LeagueTransaction_expansionPickId_idx" ON "LeagueTransaction"("expansionPickId");

UPDATE "LeagueTransaction" SET "kind" = CASE
  WHEN "kind" = 'TRADE_APPROVED' AND json_extract("after", '$.status') = 'PENDING' THEN 'TRADE_PENDING'
  WHEN "kind" = 'TRADE_APPROVED' AND json_extract("after", '$.status') = 'REJECTED' THEN 'TRADE_REJECTED'
  WHEN "kind" = 'FREE_AGENT_LISTED' AND "freeAgentBidId" IS NOT NULL THEN 'FREE_AGENT_BID'
  WHEN "kind" = 'FREE_AGENT_LISTED' AND json_extract("after", '$.status') = 'WITHDRAWN' THEN 'FREE_AGENT_CLOSED'
  WHEN "kind" = 'PHASE_CHANGE' AND json_type("after", '$.revealedGameIds') = 'array' THEN 'POSTSEASON_REVEAL'
  WHEN "kind" = 'SETTINGS_EDIT' AND json_extract("after", '$.action') = 'SNAPSHOT' THEN 'SNAPSHOT_CREATED'
  ELSE "kind"
END;

PRAGMA foreign_keys=ON;
