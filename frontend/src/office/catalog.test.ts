import { readFileSync, readdirSync } from "node:fs";
import { expect, it } from "vitest";
import { auditKinds } from "../api/types";

it("includes each engine and database audit kind exactly once", () => {
  const source = readFileSync("../backend/src/engine/audit_kind.ml", "utf8");
  const schema = readdirSync("../backend/migrations", { withFileTypes: true })
    .filter((entry) => entry.isDirectory())
    .map((entry) => entry.name)
    .sort()
    .map((name) =>
      readFileSync(`../backend/migrations/${name}/migration.sql`, "utf8"),
    )
    .join("\n");
  const engine = Array.from(
    source.matchAll(/"([A-Z_]+)"/g),
    (match) => match[1],
  );
  const body = [...schema.matchAll(/CHECK \("kind" IN \(([^)]+)\)\)/g)].at(
    -1,
  )?.[1];
  if (!body) throw new Error("The schema has no transaction kinds");
  const database = Array.from(
    body.matchAll(/'([A-Z_]+)'/g),
    (match) => match[1],
  );
  expect([...auditKinds].sort()).toEqual(engine.sort());
  expect([...auditKinds].sort()).toEqual(database.sort());
});
