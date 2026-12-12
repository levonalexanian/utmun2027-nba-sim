UPDATE "Game"
SET "playedAt" = CAST(ROUND((julianday("playedAt") - 2440587.5) * 86400000) AS INTEGER)
WHERE typeof("playedAt") = 'text' AND julianday("playedAt") IS NOT NULL;

UPDATE "Game"
SET "revealedAt" = CAST(ROUND((julianday("revealedAt") - 2440587.5) * 86400000) AS INTEGER)
WHERE typeof("revealedAt") = 'text' AND julianday("revealedAt") IS NOT NULL;
