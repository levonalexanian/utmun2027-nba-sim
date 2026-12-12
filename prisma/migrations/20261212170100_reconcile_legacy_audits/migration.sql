SAVEPOINT reconcile_legacy_audits;

UPDATE "LeagueTransaction" SET "kind" = 'FREE_AGENT_BID', "isPublic" = 0
WHERE "kind" = 'FREE_AGENT_LISTED' AND "freeAgentBidId" IS NULL
    AND json_extract("after", '$.status') = 'PENDING'
    AND json_type("after", '$.attempt') = 'integer'
    AND json_type("after", '$.team') = 'text';

WITH historical AS (
    SELECT max(json_extract("after", '$.id')) AS last_id FROM "LeagueTransaction"
    WHERE "kind" = 'FREE_AGENT_BID' AND json_type("after", '$.id') = 'integer'
)
UPDATE "sqlite_sequence" SET "seq" = (SELECT last_id FROM historical)
WHERE "name" = 'FreeAgentBid' AND "seq" < (SELECT last_id FROM historical);

CREATE TEMP TABLE "legacy_listing_events" AS
WITH events AS (
    SELECT f."id" AS listing, x."id" AS event, x."freeAgentBidId" AS bid,
        x."kind" IN ('FREE_AGENT_LISTED', 'PLAYER_RELEASED') AS opened
    FROM "LeagueTransaction" x JOIN "FreeAgent" f
        ON f."seasonId" = x."seasonId" AND f."playerId" = x."playerId"
    WHERE x."kind" IN ('FREE_AGENT_LISTED', 'PLAYER_RELEASED', 'FREE_AGENT_BID', 'FREE_AGENT_CLOSED', 'FREE_AGENT_SIGNED')
        AND x."rolledBackById" IS NULL AND x."revertsId" IS NULL
        AND NOT EXISTS (SELECT 1 FROM "LeagueTransaction" r WHERE r."revertsId" = x."id" AND r."rolledBackById" IS NULL)
), ordered AS (
    SELECT *, row_number() OVER (PARTITION BY listing ORDER BY event) AS ordinal FROM events
)
SELECT listing, bid, 1 + sum(opened AND ordinal > 1) OVER (PARTITION BY listing ORDER BY event) AS round
FROM ordered;

UPDATE "FreeAgentBid" AS b SET "bidRound" = e.round
FROM "legacy_listing_events" e
WHERE b."freeAgentId" = e.listing AND b."id" = e.bid AND b."bidRound" < e.round;

UPDATE "FreeAgent" AS f SET "bidRound" = e.round
FROM (SELECT listing, max(round) AS round FROM "legacy_listing_events" GROUP BY listing) e
WHERE f."id" = e.listing AND f."bidRound" < e.round;

DROP TABLE "legacy_listing_events";

CREATE TEMP TABLE "legacy_resets" AS
SELECT "id", "seasonId", "before", "rolledBackById" FROM "LeagueTransaction"
WHERE "kind" = 'DRAFT_SELECTION' AND "draftPickId" IS NULL AND "revertsId" IS NULL
    AND json_type("before") = 'array' AND json_array_length("before") > 0
    AND NOT EXISTS (SELECT 1 FROM json_each("before") WHERE type <> 'integer')
    AND json_type("after") = 'array' AND json_array_length("after") = 0;

UPDATE "LeagueTransaction" SET "kind" = 'DRAFT_RESET' WHERE "id" IN (SELECT "id" FROM "legacy_resets");

WITH selections AS (
    SELECT reset."id" AS reset_id, max(x."id") AS selection_id
    FROM "legacy_resets" reset JOIN json_each(reset."before") pick
    JOIN "LeagueTransaction" x ON x."draftPickId" = pick.value AND x."seasonId" = reset."seasonId"
    WHERE reset."rolledBackById" IS NULL AND x."id" < reset."id"
        AND x."kind" = 'DRAFT_SELECTION' AND x."rolledBackById" IS NULL AND x."revertsId" IS NULL
        AND NOT EXISTS (SELECT 1 FROM "LeagueTransaction" r
            WHERE r."revertsId" IN (x."id", reset."id") AND r."rolledBackById" IS NULL)
    GROUP BY reset."id", pick.value
)
UPDATE "LeagueTransaction" AS x SET "rolledBackById" = s.reset_id
FROM (SELECT selection_id, min(reset_id) AS reset_id FROM selections GROUP BY selection_id) s
WHERE x."id" = s.selection_id;

DROP TABLE "legacy_resets";

RELEASE reconcile_legacy_audits;
