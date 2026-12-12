import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";

export const fixturePlayers = ["api-fixture-agent-a", "api-fixture-agent-b", "api-fixture-agent-c"];

export function withDatabase(path, use, options = {}) {
  const db = new DatabaseSync(path, options);
  try {
    db.exec("PRAGMA foreign_keys=ON");
    return use(db);
  } finally {
    db.close();
  }
}

export function prepare(source, target, { synthetic }) {
  withDatabase(source, (db) => db.prepare("VACUUM INTO ?").run(target), { readOnly: true });
  if (!synthetic) return;
  return withDatabase(target, (db) => {
    db.exec(`
      BEGIN;
      DELETE FROM FreeAgentAllowedTeam;
      DELETE FROM FreeAgent;
      DELETE FROM DraftPick;
      DELETE FROM DraftProspect;
      DELETE FROM HistoricalSeasonStat;
      DELETE FROM OpeningRosterSpot;
      DELETE FROM RosterSpot;
      DELETE FROM PlayerContract;
      DELETE FROM PlayerRating;
      DELETE FROM Player;
    `);
    const season = db.prepare("SELECT currentSeasonId AS id FROM LeagueSettings WHERE id=1").get().id;
    const teams = db.prepare("SELECT id, abbreviation, isExpansion FROM Team ORDER BY abbreviation").all();
    assert.equal(teams.length, 32);
    const insertPlayer = db.prepare("INSERT INTO Player(slug,name,position,openingSalaryCost) VALUES (?,?,'SF',?) RETURNING id");
    const insertRatings = db.prepare(`
      INSERT INTO PlayerRating(playerId,basis,offense,defense,shooting,playmaking,rebounding,durability,overall)
      VALUES (?,'PROJECTION',62,60,58,55,55,80,60)
    `);
    const addPlayer = (slug, name = slug, salary = 1) => {
      const id = insertPlayer.get(slug, name, salary).id;
      insertRatings.run(id);
      return id;
    };
    const insertRoster = db.prepare("INSERT INTO RosterSpot(teamId,playerId,rotationOrder,isStarter,targetMinutes) VALUES (?,?,?,?,?)");
    const insertContract = db.prepare("INSERT INTO PlayerContract(playerId,status,salaryCost,startSeasonYear) VALUES (?,'ACTIVE',?,2026)");
    const insertListing = db.prepare("INSERT INTO FreeAgent(seasonId,playerId,status) VALUES (?,?,'AVAILABLE') RETURNING id");
    const restrict = db.prepare("INSERT INTO FreeAgentAllowedTeam(freeAgentId,teamId) SELECT ?,id FROM Team WHERE abbreviation=?");
    const insertProspect = db.prepare("INSERT INTO DraftProspect(playerId,draftYear,scoutingRank) VALUES (?,?,?)");
    const insertPick = db.prepare(`
      INSERT INTO DraftPick(draftYear,round,originalTeamId,ownerTeamId,originalPickNumber,status)
      VALUES (?,?,?,?,?,'AVAILABLE')
    `);
    for (const team of teams.filter((team) => !team.isExpansion)) {
      for (let slot = 1; slot <= 15; slot++) {
        const slug = `api-fixture-${team.abbreviation.toLowerCase()}-${slot}`;
        const player = addPlayer(slug, `Fixture ${team.abbreviation} player ${slot}`);
        insertRoster.run(team.id, player, slot, slot <= 5 ? 1 : 0, slot <= 5 ? 30 : null);
        insertContract.run(player, 1);
      }
    }
    insertListing.get(season, addPlayer(fixturePlayers[0]));
    restrict.run(insertListing.get(season, addPlayer(fixturePlayers[1])).id, "SEA");
    addPlayer(fixturePlayers[2]);
    addPlayer("jose-nunez", "José Núñez");
    addPlayer("display-name-fixture", "Đorđe Łukasz");
    for (const year of [2026, 2027]) {
      for (let rank = 1; rank <= 64; rank++) {
        const slug = `api-fixture-prospect-${year}-${rank}`;
        const name = year === 2026 && rank === 1 ? "Rehearsal Prospect Jr." : slug;
        insertProspect.run(addPlayer(slug, name), year, rank);
      }
    }
    for (const year of [2026, 2027, 2028, 2029, 2030, 2031]) {
      for (const round of [1, 2]) {
        let published = (round - 1) * 30;
        for (const team of teams) {
          insertPick.run(year, round, team.id, team.id, year === 2026 && !team.isExpansion ? ++published : null);
        }
      }
    }
    db.exec(`
      UPDATE DraftPick SET status='UNRESOLVED', protectionNotes='Smoke test protection',
        resolutionNotes='Prior ruling', resolvedAt=1723456789000
      WHERE draftYear=2026 AND originalPickNumber=1;
      COMMIT;
    `);
    const tradablePick = db.prepare(`
      SELECT d.id,t.abbreviation,d.draftYear AS year,d.round,o.abbreviation AS originalTeam
      FROM DraftPick d JOIN Team t ON d.ownerTeamId=t.id JOIN Team o ON d.originalTeamId=o.id
      WHERE draftYear=2027 AND t.abbreviation='BOS' AND round=1
    `).get();
    return { tradablePick };
  });
}
