CREATE TEMP VIEW "opening_seasons" ("startYear", "seed", "phase", "salaryCap", "maxIndividualSalary") AS
VALUES
    (2026, 202627, 'EXPANSION_DRAFT', 45, 4),
    (2027, 202728, 'OFFSEASON', 45, 4),
    (2028, 202829, 'OFFSEASON', 45, 4);

CREATE TEMP VIEW "opening_settings" ("id", "currentYear", "rosterMin", "rosterMax", "popularity") AS
VALUES (1, 2026, 12, 15, 50);

-- The checker executes only the fixture views above this boundary.

WITH opening("name", "abbreviation", "conference", "division", "gmName", "isExpansion") AS (
    VALUES
        ('Boston Celtics', 'BOS', 'EAST', 'ATLANTIC', 'Brad Stevens', 0),
        ('Brooklyn Nets', 'BKN', 'EAST', 'ATLANTIC', 'Sean Marks', 0),
        ('New York Knicks', 'NYK', 'EAST', 'ATLANTIC', 'William Wesley', 0),
        ('Philadelphia 76ers', 'PHI', 'EAST', 'ATLANTIC', 'Jameer Nelson', 0),
        ('Toronto Raptors', 'TOR', 'EAST', 'ATLANTIC', 'Bobby Webster', 0),
        ('Chicago Bulls', 'CHI', 'EAST', 'CENTRAL', 'Stephen Mervis', 0),
        ('Cleveland Cavaliers', 'CLE', 'EAST', 'CENTRAL', 'Brandon Weems', 0),
        ('Detroit Pistons', 'DET', 'EAST', 'CENTRAL', 'Michael Blackstone', 0),
        ('Indiana Pacers', 'IND', 'EAST', 'CENTRAL', 'Chad Buchanan', 0),
        ('Milwaukee Bucks', 'MIL', 'EAST', 'CENTRAL', 'Jon Horst', 0),
        ('Minnesota Timberwolves', 'MIN', 'EAST', 'CENTRAL', 'Matt Lloyd', 0),
        ('Atlanta Hawks', 'ATL', 'EAST', 'SOUTHEAST', 'Onsi Saleh', 0),
        ('Charlotte Hornets', 'CHA', 'EAST', 'SOUTHEAST', 'Jeff Peterson', 0),
        ('Miami Heat', 'MIA', 'EAST', 'SOUTHEAST', 'Andy Elisburg', 0),
        ('Orlando Magic', 'ORL', 'EAST', 'SOUTHEAST', 'Anthony Parker', 0),
        ('Washington Wizards', 'WAS', 'EAST', 'SOUTHEAST', 'Will Dawkins', 0),
        ('Denver Nuggets', 'DEN', 'WEST', 'NORTHWEST', 'Ben Tenzer', 0),
        ('Oklahoma City Thunder', 'OKC', 'WEST', 'NORTHWEST', 'Sam Presti', 0),
        ('Portland Trail Blazers', 'POR', 'WEST', 'NORTHWEST', 'Joe Cronin', 0),
        ('Seattle SuperSonics', 'SEA', 'WEST', 'NORTHWEST', 'Bob Myers', 1),
        ('Utah Jazz', 'UTA', 'WEST', 'NORTHWEST', 'Justin Zanik', 0),
        ('Golden State Warriors', 'GSW', 'WEST', 'PACIFIC', 'Mike Dunleavy Jr.', 0),
        ('LA Clippers', 'LAC', 'WEST', 'PACIFIC', 'Trent Redden', 0),
        ('Las Vegas Jacks', 'LVJ', 'WEST', 'PACIFIC', 'Jordan Farmar', 1),
        ('Los Angeles Lakers', 'LAL', 'WEST', 'PACIFIC', 'Rob Pelinka', 0),
        ('Phoenix Suns', 'PHX', 'WEST', 'PACIFIC', 'Brian Gregory', 0),
        ('Sacramento Kings', 'SAC', 'WEST', 'PACIFIC', 'Scott Perry', 0),
        ('Dallas Mavericks', 'DAL', 'WEST', 'SOUTHWEST', 'Mike Schmitz', 0),
        ('Houston Rockets', 'HOU', 'WEST', 'SOUTHWEST', 'Rafael Stone', 0),
        ('Memphis Grizzlies', 'MEM', 'WEST', 'SOUTHWEST', 'Zack Kleiman', 0),
        ('New Orleans Pelicans', 'NOP', 'WEST', 'SOUTHWEST', 'Troy Weaver', 0),
        ('San Antonio Spurs', 'SAS', 'WEST', 'SOUTHWEST', 'Brian Wright', 0)
)
INSERT INTO "Team" ("name", "abbreviation", "conference", "division", "gmName", "isExpansion")
SELECT o.* FROM opening o
WHERE NOT EXISTS (SELECT 1 FROM "Team" t WHERE t."abbreviation" = o."abbreviation");

INSERT INTO "SimSeason" ("startYear", "seed", "phase", "salaryCap", "maxIndividualSalary")
SELECT o.* FROM "opening_seasons" o
WHERE NOT EXISTS (SELECT 1 FROM "SimSeason" s WHERE s."startYear" = o."startYear");

INSERT INTO "DraftClass" ("draftYear")
SELECT "startYear" FROM "opening_seasons" WHERE true
ON CONFLICT ("draftYear") DO NOTHING;

INSERT INTO "LeagueSettings" ("id", "rosterMin", "rosterMax", "currentSeasonId", "popularity")
SELECT o."id", o."rosterMin", o."rosterMax", s."id", o."popularity"
FROM "opening_settings" o JOIN "SimSeason" s ON s."startYear" = o."currentYear"
WHERE NOT EXISTS (SELECT 1 FROM "LeagueSettings" l WHERE l."id" = o."id");

INSERT INTO "SeasonTeam" ("seasonId", "teamId")
SELECT s."id", t."id" FROM "SimSeason" s CROSS JOIN "Team" t
WHERE s."startYear" IN (SELECT "startYear" FROM "opening_seasons")
ON CONFLICT ("seasonId", "teamId") DO NOTHING;

INSERT INTO "TeamTactics" ("teamId")
SELECT "id" FROM "Team" WHERE true
ON CONFLICT ("teamId") DO NOTHING;

WITH roles("role") AS (VALUES ('HEAD_COACH'), ('DEVELOPMENT'), ('NUTRITION'))
INSERT INTO "TeamStaff" ("teamId", "role")
SELECT t."id", roles."role" FROM "Team" t CROSS JOIN roles WHERE true
ON CONFLICT ("teamId", "role") DO NOTHING;

INSERT INTO "ExpansionDraft" ("seasonId")
VALUES ((SELECT "id" FROM "SimSeason" WHERE "startYear" = (SELECT "currentYear" FROM "opening_settings")))
ON CONFLICT ("seasonId") DO NOTHING;

DROP VIEW "opening_settings";
DROP VIEW "opening_seasons";
