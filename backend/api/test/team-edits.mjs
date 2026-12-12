import assert from "node:assert/strict";

export async function teamEdits({ get, admin, write, database }) {
  database((db) => db.exec("UPDATE SimSeason SET phase='DRAFT' WHERE startYear=2026"));
  const team = () => get("/teams/BOS");
  const audit = async () => (await admin("/audit")).entries[0];
  const initial = await team();
  const { roster } = initial;
  const rotation = roster.map(({ slug, rotationOrder, isStarter, targetMinutes }) =>
    ({ playerSlug: slug, rotationOrder, isStarter, targetMinutes }));
  const expected = roster.map(({ slug, rotationOrder, isStarter, targetMinutes }) =>
    ({ slug, rotationOrder, isStarter, targetMinutes }));
  const rotate = (players, code, extra = {}) => write("/teams/BOS/rotation", { players, ...extra }, code, "PUT");
  const change = (players, index, patch) => players.with(index, { ...players[index], ...patch });
  const full = rotation.map((row, index) => ({ ...row, targetMinutes: index < 5 ? 48 : null }));
  for (const [players, code] of [
    [rotation.slice(1), 409],
    [change(rotation, 0, { playerSlug: rotation[1].playerSlug }), 400],
    [change(rotation, 0, { playerSlug: "api-fixture-lal-1" }), 400],
    [change(rotation, 0, { rotationOrder: 2 }), 400],
    [change(rotation, 0, { rotationOrder: 16 }), 400],
    [change(rotation, 0, { targetMinutes: 49 }), 400],
    [change(rotation, 5, { isStarter: true }), 400],
    [change(full, 5, { targetMinutes: 1 }), 400],
    [rotation, 409],
  ]) await rotate(players, code);
  assert.deepEqual((await team()).roster, roster);
  assert.equal(await audit(), undefined);
  const save = await rotate(full, 200, { expected });
  await rotate(full, 409);
  await rotate(rotation, 409, { expected });
  assert.equal((await audit()).id, save.auditId);
  await write(`/audit/${save.auditId}/undo`);
  assert.deepEqual((await team()).roster, roster);

  const tactics = { ...initial.tactics, pace: 2, notes: "Opening week" };
  const set = (body, code) => write("/teams/BOS/tactics", body, code, "PUT");
  for (const [key, value] of Object.entries({ pace: -3, threePointEmphasis: 3, loadManagement: -1,
    defensiveFocus: "ZONE", developmentPlan: "NONE" })) {
    assert.equal((await set({ ...tactics, [key]: value }, 400)).error.details.field, key);
  }
  const saved = await set({ ...tactics, expected: initial.tactics }, 200);
  await set(tactics, 409);
  await set({ ...tactics, pace: 1, expected: initial.tactics }, 409);
  assert.equal((await audit()).id, saved.auditId);
  assert.equal((await set({ ...tactics, notes: null }, 200)).data.notes, null);
  const assign = (role, body, code) => write("/teams/BOS/staff/" + role, body, code, "PUT");
  assert.equal((await assign("OTHER", { quality: 3 }, 400)).error.details.field, "role");
  assert.equal((await assign("NUTRITION", { quality: 11 }, 400)).error.details.field, "quality");
  for (const role of ["NUTRITION", "DEVELOPMENT"]) {
    const expected = initial.staff.find((s) => s.role === role);
    const member = { name: "Rehearsal staff", quality: 8, plan: "Public plan", actorNote: "Private reason" };
    const updated = await assign(role, { ...member, expected }, 200);
    await assign(role, member, 409);
    await assign(role, { ...member, quality: 6, expected }, 409);
    assert.equal((await audit()).id, updated.auditId);
    assert.ok((await audit()).summary.includes(role.toLowerCase()));
    assert.equal((await audit()).actorNote, member.actorNote);
    const view = await team();
    assert.deepEqual(view.staff.find((s) => s.role === role), updated.data);
    assert.ok(!JSON.stringify(view).includes(member.actorNote));
    const clear = await assign(role, { name: null, plan: null, quality: 8 }, 200);
    assert.deepEqual(clear.data, { role, name: null, plan: null, quality: 8 });
  }
  assert.deepEqual((await team()).staff.find((s) => s.role === "HEAD_COACH"), initial.staff.find((s) => s.role === "HEAD_COACH"));

  const settings = (patch, code) => write("/settings", { expectedSeasonYear: 2026, confirmation: "CAPS", reason: "Vote", ...patch }, code, "PATCH");
  await settings({ salaryCap: 11 }, 400);
  await settings({ salaryCap: 15 }, 200);
  await settings({ rosterMin: 16, rosterMax: 16 }, 400);
  const contract = (salaryCost, code) => write(`/players/${roster[0].slug}/contract`, {
    salaryCost, fromTeam: "BOS", reason: "Reprice",
  }, code, "PATCH");
  const before = await audit();
  assert.equal((await contract(2, 409)).error.code, "CAP_EXCEEDED");
  assert.equal((await team()).cap.used, 15);
  assert.equal((await audit()).id, before.id);
  const restored = await settings({ salaryCap: 45 }, 200);
  await contract(5, 409);
  assert.equal((await audit()).id, restored.auditId);
  assert.equal((await team()).cap.used, 15);
  await contract(4, 200);
  assert.ok((await audit()).summary.includes(roster[0].name));
  await settings({ maxIndividualSalary: 2 }, 200);
  assert.equal((await contract(3, 200)).data.salaryCost, 3);
}

export async function oversizedRoster({ database, write, get }) {
  database((db) => db.exec(`
    UPDATE SimSeason SET phase='DRAFT' WHERE startYear=2026;
    UPDATE RosterSpot SET teamId=(SELECT id FROM Team WHERE abbreviation='SEA'),rotationOrder=NULL,isStarter=0,targetMinutes=NULL
      WHERE playerId IN (SELECT playerId FROM RosterSpot ORDER BY playerId LIMIT 101)
  `));
  const { roster } = await get("/teams/SEA");
  const players = roster.map(({ slug }, index) => ({
    playerSlug: slug, isStarter: index === 0, rotationOrder: index === 0 ? 1 : null, targetMinutes: null,
  }));
  const result = await write("/teams/SEA/rotation", { players }, 200, "PUT");
  assert.equal(result.data.length, 101);
  assert.equal(result.data[0].isStarter, true);
}
