import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import test from "node:test";
import {database} from "./fixture.mjs";

test("every Prisma enum matches the migrated column checks and the engine audit vocabulary", (t) => {
    const db = database(t);
    const schema = readFileSync(new URL("../schema.prisma", import.meta.url), "utf8");
    const enums = new Map(Array.from(schema.matchAll(/enum (\w+) \{([^}]+)\}/g),
        ([, name, body]) => [name, body.trim().split(/\s+/).sort()]));
    const checked = new Set();
    for (const [, model, body] of schema.matchAll(/model (\w+) \{([^}]+)\}/g)) {
        const {sql} = db.prepare("SELECT sql FROM sqlite_schema WHERE name=?").get(model);
        for (const [, field, type] of body.matchAll(/^\s*(\w+)\s+(\w+)/gm)) {
            if (!enums.has(type)) continue;
            const predicate = new RegExp(`"${field}" (?:IN \\(([^)]+)\\)|= ('[A-Z_]+'))`, "g");
            const values = new Set();
            for (const [, list, single] of sql.matchAll(predicate)) {
                for (const [, value] of (list ?? single).matchAll(/'([A-Z_]+)'/g)) values.add(value);
            }
            assert.deepEqual([...values].sort(), enums.get(type), `${model}.${field}`);
            checked.add(type);
        }
    }
    assert.deepEqual(checked, new Set(enums.keys()));
    const engine = readFileSync(new URL("../../backend/engine/audit_kind.ml", import.meta.url), "utf8");
    const kinds = Array.from(engine.matchAll(/^\s*\| \w+ -> "([A-Z_]+)"$/gm), ([, kind]) => kind);
    assert.deepEqual(kinds.sort(), enums.get("TransactionKind"));
});

test("directory, expiry and season history indexes support ordered reads", (t) => {
    const db = database(t);
    assert.equal(db.prepare("PRAGMA index_xinfo('Player_name_idx')").get().coll, "NOCASE");
    for (const query of [
        "SELECT id FROM Player ORDER BY name COLLATE NOCASE,id",
        "SELECT id FROM Trade WHERE seasonId=1 ORDER BY id DESC",
        "SELECT id FROM Trade WHERE seasonId=1 AND status='PENDING' ORDER BY id DESC",
        "SELECT id FROM PopularityLog WHERE seasonId=1 ORDER BY id DESC",
        ...["", "AND EXISTS (SELECT 1 FROM LeagueTransactionTeam tt WHERE tt.transactionId=x.id AND tt.teamId=1)"]
            .map((filter) => `SELECT x.id FROM LeagueTransaction x WHERE x.seasonId=1 AND x.isPublic=1
                 AND x.rolledBackById IS NULL ${filter} ORDER BY x.id DESC LIMIT 10`),
        "SELECT playerId FROM PlayerContract WHERE endSeasonYear<2027",
    ]) {
        const plan = db.prepare("EXPLAIN QUERY PLAN " + query).all().map(({detail}) => detail).join("\n");
        assert.doesNotMatch(plan, /TEMP B-TREE/, query);
        assert.match(plan, /USING (?:COVERING )?INDEX/, query);
        if (query.includes("LeagueTransaction")) assert.match(plan, /seasonId_isPublic_id_idx/);
        if (query.includes("PlayerContract")) assert.match(plan, /SEARCH .*endSeasonYear/);
    }
});
