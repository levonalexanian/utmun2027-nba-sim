import {readFileSync} from "node:fs";
import {basename, dirname, join} from "node:path";
import {nbaRatings, projectedRatings, salaryTier} from "./ratings.mjs";

const countingStats = [
    "games", "starts", "points", "rebounds", "offensiveRebounds", "defensiveRebounds",
    "assists", "steals", "blocks", "turnovers", "fouls", "fieldGoalsMade",
    "fieldGoalsAttempted", "threesMade", "threesAttempted", "freeThrowsMade", "freeThrowsAttempted",
];

function expectedRosters() {
    const rows = readFileSync(join(import.meta.dirname, "opening-rosters.tsv"), "utf8")
        .trimEnd().split("\n").slice(1).map((row) => row.split("\t"));
    const expected = new Map(rows.map(([team, slug]) => [slug, team]));
    if (rows.length !== 450 || expected.size !== 450) {
        throw new Error("Expected 450 unique players in opening-rosters.tsv");
    }
    return expected;
}

function checkLeague(db, expected, report) {
    const teams = db.prepare('SELECT * FROM "Team" ORDER BY "abbreviation"').all();
    const settings = db.prepare(`
        SELECT l.*, s."startYear" FROM "LeagueSettings" l
        JOIN "SimSeason" s ON s."id" = l."currentSeasonId" WHERE l."id" = 1
    `).get();
    const seasons = db.prepare('SELECT "startYear" FROM "SimSeason" ORDER BY "startYear"').all();
    const expansion = teams.filter((team) => team.isExpansion).map((team) => team.abbreviation);
    const byTeam = new Map(teams.map((team) => [team.abbreviation, team]));
    report(teams.length === 32 && teams.filter((t) => t.conference === "EAST").length === 16,
        "Expected 32 teams with 16 in each conference");
    report(expansion.join() === "LVA,SEA", "Expected only LVA and SEA to be expansion teams");
    report(byTeam.get("MIN")?.conference === "EAST" && byTeam.get("MIN")?.division === "CENTRAL",
        "Expected MIN in East/Central");
    report(byTeam.get("SEA")?.division === "NORTHWEST" && byTeam.get("LVA")?.division === "PACIFIC",
        "Expected SEA in the Northwest and LVA in the Pacific");
    for (const team of new Set(expected.values())) {
        report(byTeam.has(team) && !byTeam.get(team).isExpansion, `Missing legacy team ${team}`);
    }
    report(settings?.startYear === 2026 && settings.phase === "EXPANSION_DRAFT"
        && !settings.tradeDeadlinePassed, "Expected the league at the opening expansion draft");
    report(seasons.map((row) => row.startYear).join() === "2026,2027,2028",
        "Expected the three committee seasons");
    report(db.prepare('SELECT COUNT(*) AS n FROM "SeasonTeam"').get().n === 96,
        "Expected 32 teams registered for each committee season");
    return settings;
}

function checkStatsAndRatings(player, rows, report) {
    const bySeason = Map.groupBy(rows, (row) => row.seasonYear);
    const totals = [];
    for (const [year, entries] of bySeason) {
        const full = entries.find((row) => row.teamCode === "TOT");
        const splits = entries.filter((row) => row.teamCode !== "TOT");
        report(year >= 2021 && year <= 2025, `${player.slug}: historical season ${year} is outside 2021–2025`);
        report(splits.length === 1 ? !full : splits.length > 1 && full,
            `${player.slug}: ${year} needs one team row, or all team splits and a TOT row`);
        for (const split of splits) {
            report(split.teamCode === split.abbreviation && !split.isExpansion,
                `${player.slug}: ${year} has an invalid historical team ${split.teamCode}`);
        }
        if (full && splits.length > 1) {
            for (const field of countingStats) {
                report(full[field] === splits.reduce((sum, split) => sum + split[field], 0),
                    `${player.slug}: ${year} TOT ${field} differs from the team splits`);
            }
            const splitMinutes = splits.reduce((sum, split) => sum + split.minutes, 0);
            report(Math.abs(full.minutes - splitMinutes) <= Math.floor(splits.length / 2),
                `${player.slug}: ${year} TOT minutes differ from the team splits beyond rounding`);
        }
        totals.push(full ?? splits[0]);
    }
    report(totals.length <= 5, `${player.slug}: expected at most five historical seasons`);
    const hasHistory = totals.length > 0;
    report(hasHistory ? player.noHistoryReason === null : /https?:\/\/\S+/.test(player.noHistoryReason ?? ""),
        `${player.slug}: expected real NBA history or a sourced noHistoryReason`);
    report(player.basis === (hasHistory ? "NBA_STATS" : "PROJECTION"),
        `${player.slug}: rating basis does not match the historical data`);
    const calculated = hasHistory ? nbaRatings(totals) : projectedRatings(player.position, player.scoutingRank);
    for (const [key, value] of Object.entries(calculated)) {
        report(player[key] === value && value >= 1 && value <= 99,
            `${player.slug}: expected ${key} rating ${value}, found ${player[key]}`);
    }
}

export function checkSeed(db, files) {
    const errors = [];
    const report = (valid, message) => { if (!valid) errors.push(message); };
    const integrity = db.prepare("PRAGMA integrity_check").all().map((row) => row.integrity_check);
    report(integrity.join() === "ok", `SQLite integrity check failed: ${integrity.join("; ")}`);
    report(!db.prepare("PRAGMA foreign_key_check").get(), "SQLite foreign key check failed");

    const expected = expectedRosters();
    const settings = checkLeague(db, expected, report);
    const playerFiles = files.filter((file) => dirname(file) === "players");
    const mode = process.env.SEED_CHECK_MODE ?? "auto";
    if (!["auto", "full"].includes(mode)) throw new Error("SEED_CHECK_MODE must be auto or full");
    const reference = mode === "auto" && playerFiles.length === 1 && basename(playerFiles[0]) === "lebron-james.sql";

    const players = db.prepare(`
        SELECT p.*, r."basis", r."offense", r."defense", r."shooting", r."playmaking",
               r."rebounding", r."durability", r."overall",
               opening."abbreviation" AS "openingTeam", o."rotationOrder" AS "openingOrder",
               o."isStarter" AS "openingStarter", current."abbreviation" AS "currentTeam",
               m."rotationOrder" AS "currentOrder", m."isStarter" AS "currentStarter",
               c."salaryCost", c."status" AS "contractStatus", c."startSeasonYear",
               d."draftYear" AS "prospectYear", d."scoutingRank", fa."status" AS "freeAgencyStatus"
        FROM "Player" p
        LEFT JOIN "PlayerRating" r ON r."playerId" = p."id"
        LEFT JOIN "OpeningRosterSpot" o ON o."playerId" = p."id"
        LEFT JOIN "Team" opening ON opening."id" = o."teamId"
        LEFT JOIN "RosterSpot" m ON m."playerId" = p."id"
        LEFT JOIN "Team" current ON current."id" = m."teamId"
        LEFT JOIN "PlayerContract" c ON c."playerId" = p."id"
        LEFT JOIN "DraftProspect" d ON d."playerId" = p."id"
        LEFT JOIN "FreeAgent" fa ON fa."playerId" = p."id" AND fa."seasonId" = ?
        ORDER BY p."slug"
    `).all(settings?.currentSeasonId ?? 0);
    const stats = Map.groupBy(db.prepare(`
        SELECT h.*, t."abbreviation", t."isExpansion" FROM "HistoricalSeasonStat" h
        LEFT JOIN "Team" t ON t."id" = h."teamId"
        ORDER BY h."seasonYear", h."teamCode"
    `).all(), (row) => row.playerId);

    const playerBySlug = new Map(players.map((player) => [player.slug, player]));
    const byOpeningTeam = Map.groupBy(players, (player) => player.openingTeam);
    for (const code of new Set(expected.values())) {
        const team = byOpeningTeam.get(code) ?? [];
        const wanted = [...expected].filter(([slug, abbr]) => abbr === code && (!reference || slug === "lebron-james"));
        const missing = wanted.filter(([slug]) => playerBySlug.get(slug)?.openingTeam !== code);
        report(team.length === wanted.length && missing.length === 0,
            `${code}: expected ${wanted.length} opening players, found ${team.length}`
            + (missing.length ? `; missing ${missing.map(([slug]) => slug).join(", ")}` : ""));
        const payroll = team.reduce((sum, player) => sum + (player.salaryCost ?? 0), 0);
        report(payroll <= (settings?.salaryCap ?? 0), `${code}: opening payroll ${payroll} exceeds the team cap`);
    }

    const personFiles = new Map();
    for (const file of files) {
        const group = dirname(file);
        if (!["players", "prospects", "free-agents"].includes(group)) continue;
        const slug = basename(file, ".sql");
        report(!personFiles.has(slug), `${slug}: use one seed file across all player groups`);
        report(playerBySlug.has(slug), `${file}: expected a player with slug ${slug}`);
        personFiles.set(slug, group);
    }

    for (const player of players) {
        const {slug, openingTeam} = player;
        const group = personFiles.get(slug);
        report(group, `${slug}: no matching seed file`);
        report(player.openingSalaryCost === salaryTier(player.salary2025Usd),
            `${slug}: opening salary cost does not match the 2025–26 tier`);
        report(player.currentTeam === openingTeam, `${slug}: current and opening teams differ`);
        if (group === "players") {
            report(openingTeam && expected.get(slug) === openingTeam,
                `${slug}: expected opening team ${expected.get(slug)}, found ${openingTeam}`);
            report(player.currentOrder === player.openingOrder && player.currentStarter === player.openingStarter,
                `${slug}: current and opening rotation differ`);
            report(["ACTIVE", "EXPIRING"].includes(player.contractStatus) && player.startSeasonYear === 2026
                && player.salaryCost === player.openingSalaryCost
                && player.salaryCost <= settings?.maxIndividualSalary,
                `${slug}: expected a valid opening contract at the opening salary cost`);
            report(player.prospectYear === null && player.freeAgencyStatus === null,
                `${slug}: opening player is in the prospect or free-agent pool`);
        } else if (group === "prospects") {
            report(openingTeam === null && player.contractStatus === "UNSIGNED"
                && player.prospectYear === 2026 && player.freeAgencyStatus === null,
                `${slug}: expected an unsigned, unrostered 2026 draft prospect`);
        } else if (group === "free-agents") {
            report(openingTeam === null && player.contractStatus === "FREE_AGENT"
                && player.freeAgencyStatus === "AVAILABLE" && player.prospectYear === null,
                `${slug}: expected an available, unrostered 2026 free agent`);
        }
        checkStatsAndRatings(player, stats.get(player.id) ?? [], report);
    }

    if (reference) {
        const lebron = playerBySlug.get("lebron-james");
        report(lebron?.openingTeam === "LAL" && (stats.get(lebron?.id) ?? []).length === 5,
            "Expected five LeBron James seasons and his Lakers opening roster spot");
    }
    const lalPicks = db.prepare(`
        SELECT COUNT(*) AS n FROM "DraftPick" p JOIN "Team" t ON p."originalTeamId" = t."id"
        WHERE t."abbreviation" = 'LAL' AND p."draftYear" BETWEEN 2026 AND 2031
    `).get().n;
    report(lalPicks === 12, "Expected all 12 original Lakers draft assets for 2026–2031");

    if (errors.length) throw new Error(errors.join("\n"));
    process.stdout.write(reference
        ? "Seed check passed for the reference dataset (32 teams, 1 opening player, 12 LAL draft assets).\n"
        : "Seed check passed for all 450 opening assignments across 30 legacy teams and two empty expansion teams.\n");
}
