import { readFileSync } from "node:fs";
import { expect, it } from "vitest";
import { auditKinds } from "../api/types";

it("includes each engine and database audit kind exactly once", () => {
  const source = readFileSync("../backend/engine/audit_kind.ml", "utf8");
  const schema = readFileSync("../prisma/schema.prisma", "utf8");
  const engine = Array.from(source.matchAll(/"([A-Z_]+)"/g), (match) => match[1]);
  const database = /enum TransactionKind\s*\{([^}]+)\}/.exec(schema)?.[1].trim().split(/\s+/);
  expect([...auditKinds].sort()).toEqual(engine.sort());
  expect([...auditKinds].sort()).toEqual(database?.sort());
});
