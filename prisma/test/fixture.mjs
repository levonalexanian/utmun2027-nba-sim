import {readdirSync, readFileSync} from "node:fs";
import {DatabaseSync} from "node:sqlite";
export const migrations = readdirSync(new URL("../migrations/", import.meta.url), {withFileTypes: true})
    .filter((entry) => entry.isDirectory()).map(({name}) => name).sort();
export function migrate(db, names = migrations) {
    for (const name of names) {
        db.exec(readFileSync(new URL(`../migrations/${name}/migration.sql`, import.meta.url), "utf8"));
    }
}

export function database(t, names = migrations, path = ":memory:") {
    const db = new DatabaseSync(path, {enableForeignKeyConstraints: false});
    t.after(() => db.close());
    migrate(db, names);
    db.exec("PRAGMA foreign_keys=ON");
    return db;
}
