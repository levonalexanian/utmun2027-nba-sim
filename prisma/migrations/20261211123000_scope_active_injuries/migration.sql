DROP INDEX "Injury_one_active_per_player";
CREATE INDEX "Injury_active_by_player_season" ON "Injury"("playerId", "seasonId", "gamesRemaining" DESC, "id" DESC) WHERE "gamesRemaining" > 0;
