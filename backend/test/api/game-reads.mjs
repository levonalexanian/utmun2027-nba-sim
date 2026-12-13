import assert from "node:assert/strict";

export async function publishedGames({ get, database }) {
  const slug = (n) => "api-fixture-bos-" + n;
  database((db) => {
    db.exec(`
      UPDATE SimSeason SET phase='PLAYOFFS' WHERE id=1;
      UPDATE SeasonTeam SET conferenceSeed=1, playoffSeed=1 WHERE seasonId=1 AND teamId=1;
    `);
    const insert = db.prepare(`
      INSERT INTO Game(seasonId,stage,day,homeTeamId,awayTeamId,seed,status,homeScore,awayScore,playInSlot,revealedAt)
      VALUES(1,?,?,?,?,1,'FINAL',?,?,?,?) RETURNING id
    `);
    const game = (day, home, away, margin, revealed = 1, slot = null) =>
      insert.get(slot ? "PLAY_IN" : "REGULAR_SEASON", day, home, away, 100 + margin, 100, slot, revealed).id;
    const first = game(1, 1, 2, 10);
    const second = game(2, 2, 1, -10);
    for (let day = 3; day <= 11; day++) game(day, 1, 2, 10);
    for (let day = 1; day <= 12; day++) game(day, 6, 7, 20);
    for (let day = 12; day <= 21; day++) game(day, 2, 3, day === 12 ? 5 : -5);
    const hidden = game(22, 2, 1, 25, null);
    const postseason = game(1, 2, 1, 25, 1, "E-7-8");
    const line = db.prepare(`
      INSERT INTO BoxScoreLine(gameId,playerId,teamId,minutes,dnpReason,points,
        rebounds,offensiveRebounds,defensiveRebounds,assists,steals,blocks,turnovers,fouls,
        fieldGoalsMade,fieldGoalsAttempted,threesMade,threesAttempted,freeThrowsMade,freeThrowsAttempted,plusMinus)
      VALUES(?,(SELECT id FROM Player WHERE slug=?),?,?,?,?,0,0,0,0,0,0,0,0,?,?,?,?,?,?,0)
    `);
    for (const player of [slug(1), slug(2)]) {
      line.run(first, player, 2, 20, null, 4, 1, 1, 1, 1, 1, 1);
      line.run(second, player, 1, 20, null, 2, 1, 4, 0, 3, 0, 4);
    }
    for (const id of [first, second]) line.run(id, slug(3), 1, 10, null, 0, 0, 0, 0, 0, 0, 0);
    for (const id of [first, hidden, postseason]) line.run(id, slug(4), 1, 30, null, 40, 20, 20, 0, 0, 0, 0);
    line.run(second, slug(4), 1, 0, "Rest", 0, 0, 0, 0, 0, 0, 0);
  });
  const { conferences, divisions } = await get("/standings");
  const east = conferences.find((c) => c.teams.some((t) => t.team === "BOS")).teams;
  assert.deepEqual(east.slice(0, 2).map((row) => row.team), ["CHI", "BOS"]);
  const bos = east[1];
  assert.deepEqual(bos, {
    team: "BOS", seed: 2, playoffSeed: null, wins: 11, losses: 0, winPct: 1, gamesBack: 0.5,
    homeWins: 10, homeLosses: 0, awayWins: 1, awayLosses: 0, lastTenWins: 10, lastTenLosses: 0, streak: "W11",
  });
  assert.deepEqual((await get("/teams/BOS")).standing, bos);
  assert.deepEqual(divisions.flatMap((d) => d.teams).find((t) => t.team === "BOS"), { ...bos, gamesBack: 0 });
  const form = (team) => {
    const row = east.find((row) => row.team === team);
    return [row.lastTenWins, row.lastTenLosses, row.streak];
  };
  assert.deepEqual(form("BKN"), [1, 9, "L9"]);
  assert.deepEqual(form("PHI"), [0, 0, null]);
  for (const [stat, value] of [["PTS", 3], ["FG_PCT", 2/5], ["THREE_PCT", 1/4], ["FT_PCT", 1/5]]) {
    const { minGames, leaders } = await get("/leaders?stat=" + stat);
    assert.equal(minGames, 2);
    const expected = [[1, slug(1), 2, value], [2, slug(2), 2, value]];
    if (stat === "PTS") expected.push([3, slug(3), 2, 0]);
    assert.deepEqual(leaders.map((row) => [row.rank, row.player.slug, row.games, row.value]), expected);
  }
  const log = (await get("/players/" + slug(1))).gameLog;
  assert.deepEqual(log.map(({ game, team }) => [game.day, team]), [[2, "BOS"], [1, "BKN"]]);
  assert.equal((await get("/schedule?stage=REGULAR_SEASON")).day, 21);
  assert.equal((await get("/schedule")).day, 23);
  assert.deepEqual((await get("/schedule?day=23&stage=REGULAR_SEASON")).games, []);
}
