import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";

import { prepare } from "../../backend/api/test/fixture.mjs";
import { serve } from "../../backend/api/test/http.mjs";

const docs = readFileSync("docs/api.md", "utf8");
const examples = [...docs.matchAll(/```json\n([^]*?)\n```/g)].map(([, body]) => JSON.parse(body));
const example = (key) => examples.find((value) => Object.hasOwn(value, key));

for (const [, anchor] of docs.matchAll(/\(infra\.md#([\w-]+)\)/g)) {
  const headings = readFileSync("docs/infra.md", "utf8").match(/^#+ .+$/gm);
  assert.ok(headings.some((h) => h.replace(/^#+ /, "").toLowerCase().replaceAll(" ", "-") === anchor), anchor);
}

const scratch = await mkdtemp(join(tmpdir(), "api-examples-"));
try {
  const dbPath = join(scratch, "opening.db");
  prepare(process.argv[2], dbPath, { synthetic: false });
  const server = await serve({
    dbPath, executable: "backend/_build/default/bin/main.exe", snapshotDir: join(scratch, "snapshots"),
  });
  try {
    assert.deepEqual(await server.get("/status"), example("phase"));
    const [, schedule] = docs.match(/GET \/api(\/schedule\?[^\s`]+)/);
    assert.deepEqual(await server.get(schedule), example("games"));
    const validation = await server.write("/trades/validate", example("participants"));
    assert.deepEqual(validation, example("issues"));
  } finally {
    await server.stop();
  }
} finally {
  await rm(scratch, { recursive: true, force: true });
}
