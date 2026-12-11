CREATE TABLE "Player" (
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
    CHECK (length("slug") > 0 AND "slug" NOT GLOB '*[^a-z0-9-]*' AND "slug" NOT LIKE '-%'
        AND "slug" NOT LIKE '%-' AND "slug" NOT LIKE '%--%'),
    CHECK (length(trim("name")) > 0),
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

CREATE TABLE "HistoricalSeasonStat" (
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
    CHECK ("usagePct" BETWEEN 0 AND 1),
    CHECK ("trueShootingPct" >= 0 AND "effectiveFieldGoalPct" BETWEEN 0 AND 1.5)
);

CREATE TABLE "PlayerRating" (
    "playerId" INTEGER NOT NULL PRIMARY KEY,
    "basis" TEXT NOT NULL DEFAULT 'NBA_STATS',
    "offense" INTEGER NOT NULL,
    "defense" INTEGER NOT NULL,
    "shooting" INTEGER NOT NULL,
    "playmaking" INTEGER NOT NULL,
    "rebounding" INTEGER NOT NULL,
    "durability" INTEGER NOT NULL,
    "overall" INTEGER NOT NULL,
    CONSTRAINT "PlayerRating_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CHECK ("basis" IN ('NBA_STATS', 'PROJECTION')),
    CHECK (typeof("offense") = 'integer' AND "offense" BETWEEN 1 AND 99 AND
        typeof("defense") = 'integer' AND "defense" BETWEEN 1 AND 99 AND
        typeof("shooting") = 'integer' AND "shooting" BETWEEN 1 AND 99 AND
        typeof("playmaking") = 'integer' AND "playmaking" BETWEEN 1 AND 99 AND
        typeof("rebounding") = 'integer' AND "rebounding" BETWEEN 1 AND 99 AND
        typeof("durability") = 'integer' AND "durability" BETWEEN 1 AND 99 AND
        typeof("overall") = 'integer' AND "overall" BETWEEN 1 AND 99)
) WITHOUT ROWID;

CREATE TABLE "PlayerContract" (
    "playerId" INTEGER NOT NULL PRIMARY KEY,
    "status" TEXT NOT NULL,
    "salaryCost" INTEGER NOT NULL,
    "startSeasonYear" INTEGER NOT NULL,
    "endSeasonYear" INTEGER,
    CONSTRAINT "PlayerContract_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CHECK ("status" IN ('ACTIVE', 'EXPIRING')),
    CHECK (typeof("salaryCost") = 'integer' AND "salaryCost" >= 1),
    CHECK (typeof("startSeasonYear") = 'integer' AND "startSeasonYear" >= 2026),
    CHECK ("endSeasonYear" IS NULL OR (typeof("endSeasonYear") = 'integer' AND "endSeasonYear" >= 2026 AND "endSeasonYear" >= "startSeasonYear"))
) WITHOUT ROWID;

CREATE TABLE "OpeningRosterSpot" (
    "playerId" INTEGER NOT NULL PRIMARY KEY,
    "teamId" INTEGER NOT NULL,
    "rotationOrder" INTEGER NOT NULL,
    "isStarter" BOOLEAN NOT NULL,
    CONSTRAINT "OpeningRosterSpot_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "OpeningRosterSpot_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("rotationOrder") = 'integer' AND "rotationOrder" BETWEEN 1 AND 15),
    CHECK ("isStarter" = ("rotationOrder" <= 5))
) WITHOUT ROWID;

CREATE TABLE "RosterSpot" (
    "playerId" INTEGER NOT NULL PRIMARY KEY,
    "teamId" INTEGER NOT NULL,
    "rotationOrder" INTEGER,
    "isStarter" BOOLEAN NOT NULL DEFAULT false,
    "targetMinutes" INTEGER,
    CONSTRAINT "RosterSpot_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "RosterSpot_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK ("rotationOrder" IS NULL OR (typeof("rotationOrder") = 'integer' AND "rotationOrder" >= 1)),
    CHECK ("targetMinutes" IS NULL OR (typeof("targetMinutes") = 'integer' AND "targetMinutes" BETWEEN 0 AND 48)),
    CHECK ("isStarter" IN (0, 1))
) WITHOUT ROWID;

CREATE TABLE "SimSeason" (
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
    CHECK ("phase" IN ('EXPANSION_DRAFT', 'DRAFT_LOTTERY', 'DRAFT', 'FREE_AGENCY', 'OFFSEASON', 'REGULAR_SEASON', 'PLAY_IN', 'PLAYOFFS', 'COMPLETE')),
    CHECK (typeof("salaryCap") = 'integer' AND "salaryCap" >= 1),
    CHECK (typeof("maxIndividualSalary") = 'integer' AND "maxIndividualSalary" BETWEEN 1 AND "salaryCap"),
    CHECK ("tradeDeadlinePassed" IN (0, 1)),
    CHECK (typeof("regularSeasonDay") = 'integer' AND "regularSeasonDay" >= 0)
);

CREATE TABLE "LeagueSettings" (
    "id" INTEGER NOT NULL PRIMARY KEY DEFAULT 1,
    "rosterMin" INTEGER NOT NULL,
    "rosterMax" INTEGER NOT NULL,
    "currentSeasonId" INTEGER NOT NULL,
    "popularity" INTEGER NOT NULL,
    CONSTRAINT "LeagueSettings_currentSeasonId_fkey" FOREIGN KEY ("currentSeasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK ("id" = 1),
    CHECK (typeof("rosterMin") = 'integer' AND "rosterMin" >= 0 AND typeof("rosterMax") = 'integer' AND "rosterMax" >= 1 AND "rosterMin" <= "rosterMax"),
    CHECK (typeof("popularity") = 'integer' AND "popularity" BETWEEN 0 AND 100)
) WITHOUT ROWID;

CREATE TABLE "PopularityLog" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "seasonId" INTEGER NOT NULL,
    "previousValue" INTEGER NOT NULL,
    "newValue" INTEGER NOT NULL,
    "reason" TEXT NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "PopularityLog_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("previousValue") = 'integer' AND "previousValue" BETWEEN 0 AND 100),
    CHECK (typeof("newValue") = 'integer' AND "newValue" BETWEEN 0 AND 100),
    CHECK (length(trim("reason")) > 0)
);

CREATE TABLE "TeamTactics" (
    "teamId" INTEGER NOT NULL PRIMARY KEY,
    "pace" INTEGER NOT NULL DEFAULT 0,
    "threePointEmphasis" INTEGER NOT NULL DEFAULT 0,
    "defensiveFocus" TEXT NOT NULL DEFAULT 'BALANCED',
    "loadManagement" INTEGER NOT NULL DEFAULT 0,
    "developmentPlan" TEXT NOT NULL DEFAULT 'BALANCED',
    "notes" TEXT,
    CONSTRAINT "TeamTactics_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CHECK (typeof("pace") = 'integer' AND "pace" BETWEEN -2 AND 2),
    CHECK (typeof("threePointEmphasis") = 'integer' AND "threePointEmphasis" BETWEEN -2 AND 2),
    CHECK ("defensiveFocus" IN ('BALANCED', 'PERIMETER', 'INTERIOR')),
    CHECK ("developmentPlan" IN ('BALANCED', 'SHOOTING', 'PLAYMAKING', 'DEFENSE', 'REBOUNDING')),
    CHECK (typeof("loadManagement") = 'integer' AND "loadManagement" BETWEEN 0 AND 2)
) WITHOUT ROWID;

CREATE TABLE "TeamStaff" (
    "teamId" INTEGER NOT NULL,
    "role" TEXT NOT NULL,
    "name" TEXT,
    "quality" INTEGER NOT NULL DEFAULT 5,
    "plan" TEXT,

    PRIMARY KEY ("teamId", "role"),
    CONSTRAINT "TeamStaff_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CHECK ("role" IN ('HEAD_COACH', 'DEVELOPMENT', 'NUTRITION')),
    CHECK (typeof("quality") = 'integer' AND "quality" BETWEEN 0 AND 10)
);

CREATE TABLE "SeasonTeam" (
    "seasonId" INTEGER NOT NULL,
    "teamId" INTEGER NOT NULL,
    "conferenceSeed" INTEGER,
    "playoffSeed" INTEGER,
    "lotteryOrder" INTEGER,
    "lotteryWeight" INTEGER,

    PRIMARY KEY ("seasonId", "teamId"),
    CONSTRAINT "SeasonTeam_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "SeasonTeam_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK ("conferenceSeed" IS NULL OR (typeof("conferenceSeed") = 'integer' AND "conferenceSeed" BETWEEN 1 AND 16)),
    CHECK ("playoffSeed" IS NULL OR (typeof("playoffSeed") = 'integer' AND "playoffSeed" BETWEEN 1 AND 8)),
    CHECK ("lotteryOrder" IS NULL OR (typeof("lotteryOrder") = 'integer' AND "lotteryOrder" BETWEEN 1 AND 16)),
    CHECK ("lotteryWeight" IS NULL OR (typeof("lotteryWeight") = 'integer' AND "lotteryWeight" >= 0))
);

CREATE TABLE "PlayoffSeries" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "seasonId" INTEGER NOT NULL,
    "round" TEXT NOT NULL,
    "conference" TEXT,
    "slot" TEXT NOT NULL,
    "higherSeedTeamId" INTEGER NOT NULL,
    "lowerSeedTeamId" INTEGER NOT NULL,
    "winnerTeamId" INTEGER,
    "revealedAt" DATETIME,
    CONSTRAINT "PlayoffSeries_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "PlayoffSeries_higherSeedTeamId_fkey" FOREIGN KEY ("higherSeedTeamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "PlayoffSeries_lowerSeedTeamId_fkey" FOREIGN KEY ("lowerSeedTeamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "PlayoffSeries_winnerTeamId_fkey" FOREIGN KEY ("winnerTeamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (("round" = 'FINALS' AND "conference" IS NULL AND "slot" = 'FINALS')
        OR ("conference" IS NOT NULL AND "conference" IN ('EAST', 'WEST')
            AND substr("slot", 1, 2) = substr("conference", 1, 1) || '-'
            AND (("round" = 'FIRST_ROUND' AND substr("slot", 3) IN ('1-8', '4-5', '2-7', '3-6'))
                OR ("round" = 'CONFERENCE_SEMIFINALS' AND substr("slot", 3) IN ('SF1', 'SF2'))
                OR ("round" = 'CONFERENCE_FINALS' AND substr("slot", 3) = 'CF')))),
    CHECK ("revealedAt" IS NULL OR "winnerTeamId" IS NOT NULL),
    CHECK ("winnerTeamId" IN ("higherSeedTeamId", "lowerSeedTeamId")),
    CHECK ("higherSeedTeamId" <> "lowerSeedTeamId")
);

CREATE TABLE "Game" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "seasonId" INTEGER NOT NULL,
    "stage" TEXT NOT NULL,
    "day" INTEGER NOT NULL,
    "homeTeamId" INTEGER NOT NULL,
    "awayTeamId" INTEGER NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'SCHEDULED',
    "seed" BIGINT NOT NULL,
    "homeScore" INTEGER,
    "awayScore" INTEGER,
    "overtimePeriods" INTEGER NOT NULL DEFAULT 0,
    "playInSlot" TEXT,
    "seriesId" INTEGER,
    "seriesGameNumber" INTEGER,
    "playedAt" DATETIME,
    "revealedAt" DATETIME,
    CONSTRAINT "Game_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Game_homeTeamId_fkey" FOREIGN KEY ("homeTeamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Game_awayTeamId_fkey" FOREIGN KEY ("awayTeamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Game_seriesId_seasonId_fkey" FOREIGN KEY ("seriesId", "seasonId") REFERENCES "PlayoffSeries" ("id", "seasonId") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK ("stage" IN ('REGULAR_SEASON', 'PLAY_IN', 'PLAYOFFS')),
    CHECK ("status" IN ('SCHEDULED', 'FINAL')),
    CHECK (typeof("day") = 'integer' AND "day" >= 1),
    CHECK ("homeTeamId" <> "awayTeamId"),
    CHECK (typeof("overtimePeriods") = 'integer' AND "overtimePeriods" >= 0),
    CHECK ("homeScore" IS NULL OR (typeof("homeScore") = 'integer' AND "homeScore" >= 0)),
    CHECK ("awayScore" IS NULL OR (typeof("awayScore") = 'integer' AND "awayScore" >= 0)),
    CHECK (("status" = 'SCHEDULED' AND "homeScore" IS NULL AND "awayScore" IS NULL
            AND "overtimePeriods" = 0 AND "playedAt" IS NULL)
        OR ("status" = 'FINAL' AND "homeScore" IS NOT NULL AND "awayScore" IS NOT NULL AND "homeScore" <> "awayScore")),
    CHECK (("stage" = 'PLAYOFFS' AND "seriesId" IS NOT NULL AND "seriesGameNumber" IS NOT NULL
            AND typeof("seriesGameNumber") = 'integer' AND "seriesGameNumber" BETWEEN 1 AND 7)
        OR ("stage" <> 'PLAYOFFS' AND "seriesId" IS NULL AND "seriesGameNumber" IS NULL)),
    CHECK (typeof("seed") = 'integer' AND "seed" BETWEEN 0 AND 9007199254740991),
    CHECK ("revealedAt" IS NULL OR "status" = 'FINAL'),
    CHECK (("stage" = 'PLAY_IN') = ("playInSlot" IS NOT NULL)),
    CHECK ("playInSlot" IN ('E-7-8', 'E-9-10', 'E-8-SEED', 'W-7-8', 'W-9-10', 'W-8-SEED'))
);

CREATE TABLE "BoxScoreLine" (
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
    CHECK (typeof("minutes") IN ('integer', 'real') AND "minutes" >= 0),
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

CREATE TABLE "Injury" (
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
    CHECK (typeof("gamesOut") = 'integer' AND "gamesOut" >= 1),
    CHECK (typeof("gamesRemaining") = 'integer' AND "gamesRemaining" >= 0 AND "gamesRemaining" <= "gamesOut"),
    CHECK (length(trim("description")) > 0)
);

CREATE TABLE "DraftClass" (
    "draftYear" INTEGER NOT NULL PRIMARY KEY,
    CHECK (typeof("draftYear") = 'integer' AND "draftYear" >= 2026)
) WITHOUT ROWID;

CREATE TABLE "DraftProspect" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "playerId" INTEGER NOT NULL,
    "draftYear" INTEGER NOT NULL,
    "scoutingRank" INTEGER NOT NULL,
    "scoutingNotes" TEXT,
    CONSTRAINT "DraftProspect_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "DraftProspect_draftYear_fkey" FOREIGN KEY ("draftYear") REFERENCES "DraftClass" ("draftYear") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("scoutingRank") = 'integer' AND "scoutingRank" >= 1)
);

CREATE TABLE "DraftPick" (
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
    CHECK ("originalPickNumber" IS NULL OR (typeof("originalPickNumber") = 'integer' AND "originalPickNumber" BETWEEN 1 AND 64)),
    CHECK ("pickNumber" IS NULL OR (typeof("pickNumber") = 'integer' AND "pickNumber" BETWEEN 1 AND 64)),
    CHECK ("status" IN ('AVAILABLE', 'UNRESOLVED', 'USED', 'FORFEITED')),
    CHECK ("status" NOT IN ('AVAILABLE', 'USED') OR "ownerTeamId" IS NOT NULL),
    CHECK (("status" = 'USED') = ("selectedProspectId" IS NOT NULL)),
    CHECK ("status" <> 'USED' OR "pickNumber" IS NOT NULL),
    CHECK ("status" <> 'UNRESOLVED' OR length(trim(coalesce("protectionNotes", ''))) > 0),
    CHECK ("moraleBoost" IN (0, 1) AND ("moraleBoost" = 0 OR "status" = 'USED'))
);

CREATE TABLE "FreeAgent" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "seasonId" INTEGER NOT NULL,
    "playerId" INTEGER NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'AVAILABLE',
    "notes" TEXT,
    CONSTRAINT "FreeAgent_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "FreeAgent_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK ("status" IN ('AVAILABLE', 'SIGNED', 'WITHDRAWN'))
);

CREATE TABLE "FreeAgentAllowedTeam" (
    "freeAgentId" INTEGER NOT NULL,
    "teamId" INTEGER NOT NULL,

    PRIMARY KEY ("freeAgentId", "teamId"),
    CONSTRAINT "FreeAgentAllowedTeam_freeAgentId_fkey" FOREIGN KEY ("freeAgentId") REFERENCES "FreeAgent" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "FreeAgentAllowedTeam_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE "FreeAgentBid" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "freeAgentId" INTEGER NOT NULL,
    "teamId" INTEGER NOT NULL,
    "attempt" INTEGER NOT NULL,
    "salaryCost" INTEGER NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'PENDING',
    "notes" TEXT,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "decidedAt" DATETIME,
    CONSTRAINT "FreeAgentBid_freeAgentId_fkey" FOREIGN KEY ("freeAgentId") REFERENCES "FreeAgent" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "FreeAgentBid_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("attempt") = 'integer' AND "attempt" BETWEEN 1 AND 2),
    CHECK (typeof("salaryCost") = 'integer' AND "salaryCost" >= 1),
    CHECK ("status" IN ('PENDING', 'APPROVED', 'REJECTED', 'WITHDRAWN'))
);

CREATE TABLE "Trade" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "seasonId" INTEGER NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'PENDING',
    "notes" TEXT,
    "decisionNotes" TEXT,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "decidedAt" DATETIME,
    "revertedAt" DATETIME,
    CONSTRAINT "Trade_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK ("status" IN ('PENDING', 'APPROVED', 'REJECTED', 'REVERTED'))
);

CREATE TABLE "TradeParticipant" (
    "tradeId" INTEGER NOT NULL,
    "teamId" INTEGER NOT NULL,
    "slot" INTEGER NOT NULL,
    "signedAt" DATETIME,

    PRIMARY KEY ("tradeId", "teamId"),
    CONSTRAINT "TradeParticipant_tradeId_fkey" FOREIGN KEY ("tradeId") REFERENCES "Trade" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "TradeParticipant_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("slot") = 'integer' AND "slot" BETWEEN 1 AND 3)
);

CREATE TABLE "TradeAsset" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "tradeId" INTEGER NOT NULL,
    "fromTeamId" INTEGER NOT NULL,
    "toTeamId" INTEGER NOT NULL,
    "playerId" INTEGER,
    "draftPickId" INTEGER,
    CONSTRAINT "TradeAsset_tradeId_fromTeamId_fkey" FOREIGN KEY ("tradeId", "fromTeamId") REFERENCES "TradeParticipant" ("tradeId", "teamId") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "TradeAsset_tradeId_toTeamId_fkey" FOREIGN KEY ("tradeId", "toTeamId") REFERENCES "TradeParticipant" ("tradeId", "teamId") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "TradeAsset_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "TradeAsset_draftPickId_fkey" FOREIGN KEY ("draftPickId") REFERENCES "DraftPick" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK ("fromTeamId" <> "toTeamId"),
    CHECK (("playerId" IS NULL) <> ("draftPickId" IS NULL))
);

CREATE TABLE "ExpansionDraft" (
    "seasonId" INTEGER NOT NULL PRIMARY KEY,
    "firstTeamId" INTEGER,
    "protectionsLockedAt" DATETIME,
    "completedAt" DATETIME,
    CONSTRAINT "ExpansionDraft_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "SimSeason" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "ExpansionDraft_firstTeamId_fkey" FOREIGN KEY ("firstTeamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK ("completedAt" IS NULL OR ("protectionsLockedAt" IS NOT NULL AND "completedAt" >= "protectionsLockedAt" AND "firstTeamId" IS NOT NULL))
) WITHOUT ROWID;

CREATE TABLE "ExpansionProtection" (
    "seasonId" INTEGER NOT NULL,
    "teamId" INTEGER NOT NULL,
    "playerId" INTEGER NOT NULL,
    "slot" INTEGER NOT NULL,

    PRIMARY KEY ("seasonId", "playerId"),
    CONSTRAINT "ExpansionProtection_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "ExpansionDraft" ("seasonId") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "ExpansionProtection_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "ExpansionProtection_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("slot") = 'integer' AND "slot" BETWEEN 1 AND 8)
);

CREATE TABLE "ExpansionPick" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "seasonId" INTEGER NOT NULL,
    "pickNumber" INTEGER NOT NULL,
    "fromTeamId" INTEGER NOT NULL,
    "toTeamId" INTEGER NOT NULL,
    "playerId" INTEGER NOT NULL,
    "pickedAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "ExpansionPick_seasonId_fkey" FOREIGN KEY ("seasonId") REFERENCES "ExpansionDraft" ("seasonId") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "ExpansionPick_fromTeamId_fkey" FOREIGN KEY ("fromTeamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "ExpansionPick_toTeamId_fkey" FOREIGN KEY ("toTeamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "ExpansionPick_playerId_fkey" FOREIGN KEY ("playerId") REFERENCES "Player" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (typeof("pickNumber") = 'integer' AND "pickNumber" BETWEEN 1 AND 24),
    CHECK ("fromTeamId" <> "toTeamId")
);

CREATE TABLE "LeagueTransaction" (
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
    CHECK ("kind" NOT IN ('TACTICS_EDIT', 'STAFF_EDIT', 'ROLLBACK') OR "isPublic" = 0),
    CHECK ("snapshotFile" IS NULL OR length(trim("snapshotFile")) > 0),
    CHECK ("kind" NOT IN ('SIM_RUN', 'ROLLBACK') OR "snapshotFile" IS NOT NULL),
    CHECK ("kind" <> 'ROLLBACK' OR "revertsId" IS NOT NULL),
    CHECK ("kind" IN ('TRADE_APPROVED', 'TRADE_REVERTED', 'FREE_AGENT_SIGNED', 'FREE_AGENT_LISTED', 'PLAYER_RELEASED', 'DRAFT_SELECTION', 'DRAFT_PICK_RESOLVED', 'EXPANSION_SELECTION', 'ROSTER_EDIT', 'CONTRACT_EDIT', 'TACTICS_EDIT', 'STAFF_EDIT', 'SETTINGS_EDIT', 'PHASE_CHANGE', 'SIM_RUN', 'INJURY_EDIT', 'POPULARITY_EDIT', 'DRAFT_LOTTERY', 'ROLLBACK')),
    CHECK ("before" IS NULL OR json_valid("before")),
    CHECK ("after" IS NULL OR json_valid("after")),
    CHECK ("revertsId" IS NULL OR "revertsId" < "id"),
    CHECK ("rolledBackById" IS NULL OR "rolledBackById" > "id")
);

CREATE TABLE "LeagueTransactionTeam" (
    "transactionId" INTEGER NOT NULL,
    "teamId" INTEGER NOT NULL,
    PRIMARY KEY ("transactionId", "teamId"),
    CONSTRAINT "LeagueTransactionTeam_transactionId_fkey" FOREIGN KEY ("transactionId") REFERENCES "LeagueTransaction" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "LeagueTransactionTeam_teamId_fkey" FOREIGN KEY ("teamId") REFERENCES "Team" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
) WITHOUT ROWID;

PRAGMA defer_foreign_keys=ON;
PRAGMA foreign_keys=OFF;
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
    CHECK (length(trim("name")) > 0 AND length(trim("gmName")) > 0),
    CHECK ("isExpansion" IN (0, 1))
);
-- The init table lacks the metadata needed to migrate populated placeholder rows.
INSERT INTO "new_Team" ("id", "name") SELECT "id", "name" FROM "Team";
DROP TABLE "Team";
ALTER TABLE "new_Team" RENAME TO "Team";
CREATE UNIQUE INDEX "Team_name_key" ON "Team"("name");
CREATE UNIQUE INDEX "Team_abbreviation_key" ON "Team"("abbreviation");
CREATE INDEX "Team_conference_division_name_idx" ON "Team"("conference", "division", "name");
PRAGMA foreign_keys=ON;
PRAGMA defer_foreign_keys=OFF;

CREATE UNIQUE INDEX "Player_slug_key" ON "Player"("slug");

CREATE UNIQUE INDEX "Player_nbaPlayerId_key" ON "Player"("nbaPlayerId");

CREATE INDEX "Player_name_idx" ON "Player"("name");

CREATE INDEX "HistoricalSeasonStat_teamId_seasonYear_idx" ON "HistoricalSeasonStat"("teamId", "seasonYear");

CREATE INDEX "PlayerContract_status_endSeasonYear_idx" ON "PlayerContract"("status", "endSeasonYear");

CREATE UNIQUE INDEX "OpeningRosterSpot_teamId_rotationOrder_key" ON "OpeningRosterSpot"("teamId", "rotationOrder");

CREATE UNIQUE INDEX "RosterSpot_teamId_rotationOrder_key" ON "RosterSpot"("teamId", "rotationOrder");

CREATE UNIQUE INDEX "SimSeason_startYear_key" ON "SimSeason"("startYear");

CREATE UNIQUE INDEX "LeagueSettings_currentSeasonId_key" ON "LeagueSettings"("currentSeasonId");

CREATE INDEX "PopularityLog_seasonId_createdAt_id_idx" ON "PopularityLog"("seasonId", "createdAt", "id");

CREATE INDEX "SeasonTeam_teamId_seasonId_idx" ON "SeasonTeam"("teamId", "seasonId");

CREATE UNIQUE INDEX "SeasonTeam_seasonId_lotteryOrder_key" ON "SeasonTeam"("seasonId", "lotteryOrder");

CREATE UNIQUE INDEX "PlayoffSeries_seasonId_slot_key" ON "PlayoffSeries"("seasonId", "slot");

CREATE UNIQUE INDEX "PlayoffSeries_id_seasonId_key" ON "PlayoffSeries"("id", "seasonId");

CREATE INDEX "Game_seasonId_stage_status_day_idx" ON "Game"("seasonId", "stage", "status", "day");

CREATE INDEX "Game_homeTeamId_seasonId_day_idx" ON "Game"("homeTeamId", "seasonId", "day");

CREATE INDEX "Game_awayTeamId_seasonId_day_idx" ON "Game"("awayTeamId", "seasonId", "day");

CREATE UNIQUE INDEX "Game_seasonId_playInSlot_key" ON "Game"("seasonId", "playInSlot");

CREATE UNIQUE INDEX "Game_seriesId_seriesGameNumber_key" ON "Game"("seriesId", "seriesGameNumber");

CREATE UNIQUE INDEX "Game_seasonId_stage_day_homeTeamId_awayTeamId_key" ON "Game"("seasonId", "stage", "day", "homeTeamId", "awayTeamId");

CREATE INDEX "BoxScoreLine_playerId_gameId_idx" ON "BoxScoreLine"("playerId", "gameId");

CREATE INDEX "BoxScoreLine_gameId_teamId_idx" ON "BoxScoreLine"("gameId", "teamId");

CREATE INDEX "BoxScoreLine_teamId_gameId_idx" ON "BoxScoreLine"("teamId", "gameId");

CREATE INDEX "Injury_playerId_gamesRemaining_idx" ON "Injury"("playerId", "gamesRemaining");

CREATE INDEX "Injury_seasonId_gameId_idx" ON "Injury"("seasonId", "gameId");

CREATE INDEX "Injury_gameId_idx" ON "Injury"("gameId");

CREATE UNIQUE INDEX "DraftProspect_playerId_key" ON "DraftProspect"("playerId");

CREATE UNIQUE INDEX "DraftProspect_draftYear_scoutingRank_key" ON "DraftProspect"("draftYear", "scoutingRank");

CREATE UNIQUE INDEX "DraftProspect_id_draftYear_key" ON "DraftProspect"("id", "draftYear");

CREATE UNIQUE INDEX "DraftPick_selectedProspectId_key" ON "DraftPick"("selectedProspectId");

CREATE INDEX "DraftPick_ownerTeamId_draftYear_round_idx" ON "DraftPick"("ownerTeamId", "draftYear", "round");

CREATE INDEX "DraftPick_originalTeamId_draftYear_round_idx" ON "DraftPick"("originalTeamId", "draftYear", "round");

CREATE UNIQUE INDEX "DraftPick_draftYear_round_originalTeamId_key" ON "DraftPick"("draftYear", "round", "originalTeamId");

CREATE UNIQUE INDEX "DraftPick_draftYear_originalPickNumber_key" ON "DraftPick"("draftYear", "originalPickNumber");

CREATE UNIQUE INDEX "DraftPick_draftYear_pickNumber_key" ON "DraftPick"("draftYear", "pickNumber");

CREATE INDEX "FreeAgent_seasonId_status_idx" ON "FreeAgent"("seasonId", "status");

CREATE INDEX "FreeAgent_playerId_seasonId_idx" ON "FreeAgent"("playerId", "seasonId");

CREATE UNIQUE INDEX "FreeAgent_seasonId_playerId_key" ON "FreeAgent"("seasonId", "playerId");

CREATE INDEX "FreeAgentAllowedTeam_teamId_freeAgentId_idx" ON "FreeAgentAllowedTeam"("teamId", "freeAgentId");

CREATE INDEX "FreeAgentBid_freeAgentId_status_idx" ON "FreeAgentBid"("freeAgentId", "status");

CREATE INDEX "FreeAgentBid_teamId_status_idx" ON "FreeAgentBid"("teamId", "status");

CREATE UNIQUE INDEX "FreeAgentBid_freeAgentId_teamId_attempt_key" ON "FreeAgentBid"("freeAgentId", "teamId", "attempt");

CREATE INDEX "Trade_seasonId_status_createdAt_idx" ON "Trade"("seasonId", "status", "createdAt");

CREATE INDEX "TradeParticipant_teamId_tradeId_idx" ON "TradeParticipant"("teamId", "tradeId");

CREATE UNIQUE INDEX "TradeParticipant_tradeId_slot_key" ON "TradeParticipant"("tradeId", "slot");

CREATE INDEX "TradeAsset_tradeId_fromTeamId_idx" ON "TradeAsset"("tradeId", "fromTeamId");

CREATE INDEX "TradeAsset_tradeId_toTeamId_idx" ON "TradeAsset"("tradeId", "toTeamId");

CREATE INDEX "TradeAsset_playerId_idx" ON "TradeAsset"("playerId");

CREATE INDEX "TradeAsset_draftPickId_idx" ON "TradeAsset"("draftPickId");

CREATE UNIQUE INDEX "TradeAsset_tradeId_playerId_key" ON "TradeAsset"("tradeId", "playerId");

CREATE UNIQUE INDEX "TradeAsset_tradeId_draftPickId_key" ON "TradeAsset"("tradeId", "draftPickId");

CREATE INDEX "ExpansionProtection_playerId_idx" ON "ExpansionProtection"("playerId");

CREATE UNIQUE INDEX "ExpansionProtection_seasonId_teamId_slot_key" ON "ExpansionProtection"("seasonId", "teamId", "slot");

CREATE INDEX "ExpansionPick_seasonId_toTeamId_idx" ON "ExpansionPick"("seasonId", "toTeamId");

CREATE UNIQUE INDEX "ExpansionPick_seasonId_pickNumber_key" ON "ExpansionPick"("seasonId", "pickNumber");

CREATE UNIQUE INDEX "ExpansionPick_seasonId_fromTeamId_key" ON "ExpansionPick"("seasonId", "fromTeamId");

CREATE UNIQUE INDEX "ExpansionPick_seasonId_playerId_key" ON "ExpansionPick"("seasonId", "playerId");

CREATE UNIQUE INDEX "LeagueTransaction_snapshotFile_key" ON "LeagueTransaction"("snapshotFile");

CREATE INDEX "LeagueTransaction_revertsId_idx" ON "LeagueTransaction"("revertsId");

CREATE INDEX "LeagueTransaction_rolledBackById_idx" ON "LeagueTransaction"("rolledBackById");

CREATE INDEX "LeagueTransaction_seasonId_createdAt_id_idx" ON "LeagueTransaction"("seasonId", "createdAt", "id");

CREATE INDEX "LeagueTransaction_seasonId_isPublic_simDay_id_idx" ON "LeagueTransaction"("seasonId", "isPublic", "simDay", "id");

CREATE INDEX "LeagueTransactionTeam_teamId_transactionId_idx" ON "LeagueTransactionTeam"("teamId", "transactionId");

CREATE INDEX "LeagueTransaction_playerId_createdAt_id_idx" ON "LeagueTransaction"("playerId", "createdAt", "id");

CREATE INDEX "LeagueTransaction_tradeId_idx" ON "LeagueTransaction"("tradeId");

CREATE INDEX "LeagueTransaction_draftPickId_idx" ON "LeagueTransaction"("draftPickId");

CREATE INDEX "LeagueTransaction_freeAgentBidId_idx" ON "LeagueTransaction"("freeAgentBidId");

CREATE INDEX "LeagueTransaction_expansionPickId_idx" ON "LeagueTransaction"("expansionPickId");

CREATE UNIQUE INDEX "Injury_one_active_per_player" ON "Injury"("playerId") WHERE "gamesRemaining" > 0;

CREATE UNIQUE INDEX "FreeAgentBid_one_approved_per_listing" ON "FreeAgentBid"("freeAgentId") WHERE "status" = 'APPROVED';

CREATE TRIGGER "Game_no_double_booking_insert"
BEFORE INSERT ON "Game"
WHEN EXISTS (
    SELECT 1 FROM "Game" g
    WHERE g."seasonId" = NEW."seasonId" AND g."stage" = NEW."stage" AND g."day" = NEW."day"
      AND (g."homeTeamId" IN (NEW."homeTeamId", NEW."awayTeamId")
           OR g."awayTeamId" IN (NEW."homeTeamId", NEW."awayTeamId"))
)
BEGIN
    SELECT RAISE(ABORT, 'team already has a game on this season, stage and day');
END;

CREATE TRIGGER "Game_no_double_booking_update"
BEFORE UPDATE OF "seasonId", "stage", "day", "homeTeamId", "awayTeamId" ON "Game"
WHEN EXISTS (
    SELECT 1 FROM "Game" g
    WHERE g."seasonId" = NEW."seasonId" AND g."stage" = NEW."stage" AND g."day" = NEW."day"
      AND g."id" <> OLD."id"
      AND (g."homeTeamId" IN (NEW."homeTeamId", NEW."awayTeamId")
           OR g."awayTeamId" IN (NEW."homeTeamId", NEW."awayTeamId"))
)
BEGIN
    SELECT RAISE(ABORT, 'team already has a game on this season, stage and day');
END;
