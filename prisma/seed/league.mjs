import {readFileSync} from "node:fs";
import {DatabaseSync} from "node:sqlite";

export const leagueSql = readFileSync(new URL("00_league.sql", import.meta.url), "utf8");

const fixtureBoundary = "-- The checker executes only the fixture views above this boundary.";
const boundary = leagueSql.indexOf(fixtureBoundary);
if (boundary < 0) throw new Error("Missing opening fixture boundary in 00_league.sql");

const fixture = new DatabaseSync(":memory:");
export const opening = (() => {
    try {
        fixture.exec(leagueSql.slice(0, boundary));
        return {
            settings: fixture.prepare('SELECT * FROM "opening_settings"').get(),
            seasons: fixture.prepare('SELECT * FROM "opening_seasons" ORDER BY "startYear"').all(),
        };
    } finally {
        fixture.close();
    }
})();
