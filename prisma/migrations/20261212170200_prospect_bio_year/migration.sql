UPDATE "Player" AS p SET "draftYear" = d."draftYear"
FROM "DraftProspect" d WHERE p."id" = d."playerId" AND p."draftYear" IS NULL;
