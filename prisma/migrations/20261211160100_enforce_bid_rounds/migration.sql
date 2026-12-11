PRAGMA foreign_keys=OFF;

SAVEPOINT bid_rounds;

CREATE TEMP TABLE "bid_round_preflight" (
    "valid" INTEGER CONSTRAINT "bid round migration requires disabled foreign keys" CHECK ("valid" = 1)
);

INSERT INTO "bid_round_preflight" SELECT "foreign_keys" = 0 FROM pragma_foreign_keys;

DROP TABLE "bid_round_preflight";

CREATE TEMP TABLE "bid_round_sequences" AS
SELECT "name", "seq" FROM "sqlite_sequence" WHERE "name" IN ('FreeAgent', 'FreeAgentBid');

CREATE TABLE "new_FreeAgent" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "seasonId" INTEGER NOT NULL,
    "playerId" INTEGER NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'AVAILABLE',
    "notes" TEXT,
    "bidRound" INTEGER NOT NULL DEFAULT 1,
    CONSTRAINT "FreeAgent_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "FreeAgent_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK ("status" IN ('AVAILABLE', 'SIGNED', 'WITHDRAWN')),
    CHECK (typeof("bidRound") = 'integer' AND "bidRound" >= 1)
);

INSERT INTO "new_FreeAgent" ("id", "seasonId", "playerId", "status", "notes", "bidRound")
SELECT "id", "seasonId", "playerId", "status", "notes", "bidRound"
FROM "FreeAgent";

DROP TABLE "FreeAgent";

ALTER TABLE "new_FreeAgent" RENAME TO "FreeAgent";

CREATE INDEX "FreeAgent_seasonId_status_idx" ON "FreeAgent"("seasonId", "status");

CREATE INDEX "FreeAgent_playerId_seasonId_idx" ON "FreeAgent"("playerId", "seasonId");

CREATE UNIQUE INDEX "FreeAgent_seasonId_playerId_key" ON "FreeAgent"("seasonId", "playerId");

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
    CHECK ("status" IN ('PENDING', 'APPROVED', 'REJECTED', 'WITHDRAWN')),
    CHECK (typeof("bidRound") = 'integer' AND "bidRound" >= 1)
);

INSERT INTO "new_FreeAgentBid" ("id", "freeAgentId", "teamId", "attempt", "salaryCost", "status", "notes", "createdAt", "decidedAt", "bidRound")
SELECT "id", "freeAgentId", "teamId", "attempt", "salaryCost", "status", "notes", "createdAt", "decidedAt", "bidRound"
FROM "FreeAgentBid";

DROP TABLE "FreeAgentBid";

ALTER TABLE "new_FreeAgentBid" RENAME TO "FreeAgentBid";

CREATE INDEX "FreeAgentBid_freeAgentId_status_idx" ON "FreeAgentBid"("freeAgentId", "status");

CREATE INDEX "FreeAgentBid_teamId_status_idx" ON "FreeAgentBid"("teamId", "status");

CREATE UNIQUE INDEX "FreeAgentBid_freeAgentId_bidRound_teamId_attempt_key" ON "FreeAgentBid"("freeAgentId", "bidRound", "teamId", "attempt");

CREATE UNIQUE INDEX "FreeAgentBid_one_approved_per_listing_round" ON "FreeAgentBid"("freeAgentId", "bidRound") WHERE "status" = 'APPROVED';

UPDATE "sqlite_sequence"
SET "seq" = max("seq", (SELECT s."seq" FROM "bid_round_sequences" s WHERE s."name" = "sqlite_sequence"."name"))
WHERE "name" IN (SELECT "name" FROM "bid_round_sequences");

INSERT INTO "sqlite_sequence" ("name", "seq")
SELECT s."name", s."seq" FROM "bid_round_sequences" s
WHERE NOT EXISTS (SELECT 1 FROM "sqlite_sequence" q WHERE q."name" = s."name");

DROP TABLE "bid_round_sequences";

CREATE TEMP TABLE "bid_round_foreign_keys" (
    "valid" INTEGER CONSTRAINT "bid round migration must preserve foreign keys" CHECK ("valid" = 1)
);

INSERT INTO "bid_round_foreign_keys" SELECT NOT EXISTS (SELECT 1 FROM pragma_foreign_key_check);

DROP TABLE "bid_round_foreign_keys";

RELEASE bid_rounds;

PRAGMA foreign_keys=ON;
