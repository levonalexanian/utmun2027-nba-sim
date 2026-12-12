import {existsSync, readdirSync} from "node:fs";
import {join} from "node:path";
import {isDeepStrictEqual} from "node:util";
import {readUtf8} from "./inputs.mjs";
import {pathToFileURL} from "node:url";

const pools = ["players", "free-agents", "prospects", "draft-picks"];
const seasonRosters = new Map([
    ["https://www.nba.com/gamenotes/bulls.pdf?tid=1732254249398", "https://www.basketball-reference.com/teams/CHI/2026.html"],
    ["https://www.nba.com/gamenotes/wizards.pdf", "https://www.basketball-reference.com/teams/WAS/2026.html"],
]);
const shared = [
    ["draft-rank/2026", "https://www.rookiescale.com/2026-consensus-board/",
        "https://github.com/levonalexanian/utmun2027-nba-sim/pull/9"],
    ["draft-rank/2027", "https://spreadsheetsports.com/draft/2027/"],
    ["draft-rank/2028", "https://ultimatebigboard.com/nba/2028/",
        "https://www.ultimatenba.com/en/draft/prospects/2028/"],
    ["published-picks/2026", "https://pr.nba.com/2026-nba-draft-lottery-results/"],
];

function reviewSources(pool, directory) {
    const path = join(directory, pool, "SOURCES.md");
    const entries = new Map();
    if (!existsSync(path)) return entries;
    const board = pool === "prospects" ? new Map(readUtf8(join(directory, pool, "board-2026.tsv"))
        .trimEnd().split(/\r?\n/).slice(1).map((line) => line.split("\t"))) : null;
    for (const [row, key] of readUtf8(path).matchAll(/^\| ([^|\r\n]+) \| .*https?:.*$/gm)) {
        let slug = key;
        if (pool === "players") {
            slug = key.normalize("NFKD").toLowerCase().replace(/[\p{M}.’']/gu, "")
                .replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");
        }
        for (const origin of slug.split("/")) {
            const file = `${pool}/${board?.get(origin) ?? origin}.sql`;
            entries.set(file, (entries.get(file) ?? "") + "\n" + row);
        }
    }
    return entries;
}

function citedSources(directory) {
    const reviews = new Map();
    return (file) => {
        const [pool] = file.split("/");
        if (!reviews.has(pool)) reviews.set(pool, reviewSources(pool, directory));
        const notes = reviews.get(pool).get(file);
        const sql = pool === "free-agents" ? "" : readUtf8(join(directory, file));
        const matches = [sql, notes].join("\n").match(/https?:\/\/[^\s'"<>|]+/g) ?? [];
        const urls = matches.map((match) => {
            let url = match.replace(/[,.;]+$/, "");
            let balance = url.split(")").length - url.split("(").length;
            while (balance-- > 0 && url.endsWith(")")) url = url.slice(0, -1);
            return seasonRosters.get(url) ?? url;
        });
        return {urls: [...new Set(urls)].sort(), notes};
    };
}

function printSources() {
    const sources = citedSources(import.meta.dirname);
    const rows = [...shared];
    for (const pool of pools) {
        const files = readdirSync(join(import.meta.dirname, pool))
            .filter((file) => file.endsWith(".sql")).sort();
        for (const file of files) {
            const relative = `${pool}/${file}`;
            const {urls} = sources(relative);
            if (urls.length || pool !== "draft-picks") rows.push([relative, ...urls]);
        }
    }
    process.stdout.write(`seed\tsourceURLs\n${rows.map(([key, ...urls]) => `${key}\t${urls.join(" ")}`).join("\n")}\n`);
}

export function checkProvenance(people, picks, report, mode, directory = import.meta.dirname) {
    const [header, ...rows] = readUtf8(join(directory, "sources.tsv")).trimEnd().split(/\r?\n/);
    const sources = citedSources(directory);
    const records = new Map();
    report(header === "seed\tsourceURLs", "Invalid sources.tsv header");
    for (const row of rows) {
        const [key, list, ...extra] = row.split("\t");
        const urls = list?.split(" ") ?? [];
        const valid = urls.length > 0 && urls.every((source) => /^https?:\/\//.test(source) && URL.canParse(source));
        report(!records.has(key) && !extra.length && valid, `sources.tsv: invalid or duplicate source entry for ${key}`);
        records.set(key, urls);
    }
    const required = new Set();
    const compare = (key, urls) => {
        report(isDeepStrictEqual(records.get(key), urls), `sources.tsv: missing or outdated sources for ${key}`);
        records.delete(key);
    };
    for (const {file, prospect} of people) {
        const {urls, notes} = sources(file);
        report(urls.length, `Missing citations for ${file}`);
        compare(file, urls);
        if (prospect) {
            if ([2026, 2028].includes(prospect.draftYear)) {
                report(notes, `prospects/SOURCES.md: missing review for ${file}`);
            }
            required.add(`draft-rank/${prospect.draftYear}`);
        }
    }
    for (const {file, assets} of picks) {
        const {urls} = sources(file);
        if (urls.length) compare(file, urls);
        else report(!records.has(file), `sources.tsv: stale sources for ${file}`);
        for (const {draftYear, originalPickNumber} of assets) {
            if (originalPickNumber !== null) required.add(`published-picks/${draftYear}`);
        }
    }
    for (const [key, ...urls] of shared) {
        if (mode === "full" || required.has(key)) compare(key, urls);
        required.delete(key);
    }
    for (const key of required) report(false, `Missing shared reference for ${key}`);
    if (mode === "full") {
        for (const key of records.keys()) report(false, `sources.tsv: orphaned entry for ${key}`);
    }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) printSources();
