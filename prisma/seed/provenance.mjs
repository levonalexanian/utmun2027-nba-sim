import {readFileSync, readdirSync} from "node:fs";
import {join} from "node:path";
import {pathToFileURL} from "node:url";

const index = new URL("sources.tsv", import.meta.url);
const freeAgentTable = new URL("free-agents/SOURCES.md", import.meta.url);
const freeAgentSources = new Map(Array.from(
    readFileSync(freeAgentTable, "utf8").matchAll(/^\| ([a-z0-9-]+) \| [^|\r\n]+ \| [^|\r\n]+ \| ([^|\r\n]+) \|$/gm),
    ([, slug, sources]) => [`free-agents/${slug}.sql`, sources],
));
const pools = ["players", "free-agents", "prospects", "draft-picks"];
const shared = [
    ["draft-rank/2026", "https://www.rookiescale.com/2026-consensus-board/",
        "https://github.com/levonalexanian/utmun2027-nba-sim/pull/9"],
    ["draft-rank/2027", "https://spreadsheetsports.com/draft/2027/"],
    ["draft-rank/2028", "https://ultimatebigboard.com/nba/2028/",
        "https://www.ultimatenba.com/en/draft/prospects/2028/"],
    ["published-picks/2026", "https://pr.nba.com/2026-nba-draft-lottery-results/"],
];

function reviewSources() {
    const read = (file) => readFileSync(new URL(file, import.meta.url), "utf8");
    const board = new Map(read("prospects/board-2026.tsv").trimEnd().split(/\r?\n/).slice(1)
        .map((line) => line.split("\t")));
    const sources = new Map();
    for (const [row, slug] of read("players/SOURCES.md").matchAll(/^\| ([a-z0-9-]+) \| .*https?:.*$/gm)) {
        const file = `players/${slug}.sql`;
        sources.set(file, [sources.get(file), row].filter(Boolean).join("\n"));
    }
    for (const [row, key] of read("prospects/SOURCES.md").matchAll(/^\| ([a-z0-9-]+) \| .*https?:.*$/gm)) {
        sources.set(`prospects/${board.get(key) ?? key}.sql`, row);
    }
    for (const [row, origins] of read("draft-picks/SOURCES.md").matchAll(/^\| ([A-Z/]+) \| .*$/gm)) {
        for (const team of origins.split("/")) sources.set(`draft-picks/${team}.sql`, row);
    }
    return sources;
}

function sourceUrls(file, reviews) {
    const content = file.startsWith("free-agents/")
        ? freeAgentSources.get(file) ?? ""
        : readFileSync(join(import.meta.dirname, file), "utf8");
    const matches = [content, reviews.get(file)].join("\n").match(/https?:\/\/[^\s'"<>]+/g) ?? [];
    return [...new Set(matches.map((url) => url.replace(/[),.;]+$/, "")))].sort();
}

function printSources() {
    const reviews = reviewSources();
    const rows = [...shared];
    for (const pool of pools) {
        const files = readdirSync(join(import.meta.dirname, pool))
            .filter((file) => file.endsWith(".sql")).sort();
        for (const file of files) {
            const relative = `${pool}/${file}`;
            const urls = sourceUrls(relative, reviews);
            if (urls.length || pool !== "draft-picks") rows.push([relative, ...urls]);
        }
    }
    process.stdout.write(`seed\tsourceURLs\n${rows.map(([key, ...urls]) => `${key}\t${urls.join(" ")}`).join("\n")}\n`);
}

export function checkProvenance(people, picks, report) {
    const [header, ...rows] = readFileSync(index, "utf8").trimEnd().split(/\r?\n/);
    const reviews = reviewSources();
    const records = new Map();
    report(header === "seed\tsourceURLs", "Invalid sources.tsv header");
    for (const row of rows) {
        const [key, sources, ...extra] = row.split("\t");
        const urls = sources?.split(" ") ?? [];
        const valid = urls.length > 0 && urls.every((source) => /^https?:\/\//.test(source) && URL.canParse(source));
        report(!records.has(key) && !extra.length && valid, `sources.tsv: invalid or duplicate source entry for ${key}`);
        records.set(key, urls);
    }
    for (const {file, prospect} of people) {
        const urls = records.get(file) ?? [];
        report(urls.length > 0 && urls.join() === sourceUrls(file, reviews).join(),
            `sources.tsv: missing or outdated sources for ${file}`);
        if (prospect) {
            if ([2026, 2028].includes(prospect.draftYear)) {
                report(reviews.has(file), `prospects/SOURCES.md: missing review for ${file}`);
            }
            report(records.has(`draft-rank/${prospect.draftYear}`), `sources.tsv: missing rank sources for ${prospect.draftYear}`);
        }
    }
    for (const {file, assets} of picks) {
        const urls = records.get(file) ?? [];
        report(urls.join() === sourceUrls(file, reviews).join(), `sources.tsv: missing or outdated sources for ${file}`);
        for (const {draftYear, originalPickNumber} of assets) {
            if (originalPickNumber !== null) {
                report(records.has(`published-picks/${draftYear}`), `sources.tsv: missing published order for ${draftYear}`);
            }
        }
    }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) printSources();
