import {countingStats} from "./inputs.mjs";
import {playerRatings, salaryTier} from "./ratings.mjs";

const draftYears = [2026, 2027, 2028];
const minimumProspects = 64;
const minimumFreeAgents = 32;

function checkLeague(db, legacyTeams, expansionTeams, report) {
    const teams = db.prepare('SELECT * FROM "Team" ORDER BY "abbreviation"').all();
    const settings = db.prepare(`
        SELECT s.*, l."rosterMin", l."rosterMax" FROM "LeagueSettings" l
        JOIN "SimSeason" s ON s."id" = l."currentSeasonId" WHERE l."id" = 1
    `).get();
    const seasons = db.prepare('SELECT * FROM "SimSeason" ORDER BY "startYear"').all();
    const classes = db.prepare('SELECT "draftYear" FROM "DraftClass" ORDER BY "draftYear"').all();
    const expansion = teams.filter((row) => row.isExpansion).map((row) => row.abbreviation);
    const byTeam = new Map(teams.map((row) => [row.abbreviation, row]));
    report(teams.length === 32 && teams.filter((row) => row.conference === "EAST").length === 16,
        "Expected 32 teams with 16 in each conference");
    report(expansion.join() === [...expansionTeams].sort().join(), "Expected only LVJ and SEA as expansion teams");
    report(byTeam.get("MIN")?.conference === "EAST" && byTeam.get("MIN")?.division === "CENTRAL",
        "Expected MIN in East/Central");
    report(byTeam.get("SEA")?.conference === "WEST" && byTeam.get("SEA")?.division === "NORTHWEST"
        && byTeam.get("LVJ")?.conference === "WEST" && byTeam.get("LVJ")?.division === "PACIFIC",
    "Expected SEA in West/Northwest and LVJ in West/Pacific");
    for (const team of legacyTeams) report(byTeam.has(team) && !byTeam.get(team).isExpansion, `Missing legacy team ${team}`);
    report(settings?.startYear === 2026 && settings.phase === "EXPANSION_DRAFT"
        && settings.regularSeasonDay === 0 && !settings.tradeDeadlinePassed,
    "Expected the league at the opening expansion draft");
    report(seasons.map((row) => row.startYear).join() === draftYears.join(), "Expected the three committee seasons");
    report(classes.map((row) => row.draftYear).join() === draftYears.join(), "Expected the 2026, 2027 and 2028 draft classes");
    report(seasons.every((row) => (row.startYear === 2026 || row.phase === "OFFSEASON")
        && !row.regularSeasonDay && !row.tradeDeadlinePassed && !row.lotteryRevealedCount && row.lotterySeed === null),
    "Expected unopened future seasons and unrevealed lotteries");
    report(db.prepare('SELECT COUNT(*) AS n FROM "SeasonTeam"').get().n === 96,
        "Expected 32 teams registered for each committee season");
    const draft = db.prepare('SELECT * FROM "ExpansionDraft" WHERE "seasonId" = ?').get(settings?.id ?? -1);
    report(draft && draft.firstTeamId === null && draft.protectionsLockedAt === null && draft.completedAt === null,
        "Expected a new unlocked 2026 expansion draft");
    report(!db.prepare(`
        SELECT 1 FROM "Team" t WHERE t."isExpansion" AND (
            EXISTS (SELECT 1 FROM "OpeningRosterSpot" o WHERE o."teamId" = t."id")
            OR EXISTS (SELECT 1 FROM "RosterSpot" r WHERE r."teamId" = t."id")
        )
    `).get(), "Expected empty opening rosters for SEA and LVJ");
    return settings;
}

function sameFacts(actual, expected) {
    return Object.entries(expected).every(([field, value]) => actual[field] === value);
}

function validDate(value) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(value ?? "")) return false;
    const date = new Date(`${value}T00:00:00Z`);
    return Number.isFinite(date.valueOf()) && date.toISOString().slice(0, 10) === value;
}

function checkStats(slug, rows, report) {
    for (const [year, entries] of Map.groupBy(rows, (row) => row.seasonYear)) {
        const full = entries.find((row) => row.teamCode === "TOT");
        const splits = entries.filter((row) => row.teamCode !== "TOT");
        report(year >= 2021 && year <= 2025, `${slug}: ${year} is outside the 2021–25 history window`);
        report(splits.length === 1 ? !full : splits.length > 1 && full,
            `${slug}: ${year} needs one team row, or all team splits and a TOT row`);
        for (const split of splits) {
            report(split.teamCode === split.abbreviation && !split.isExpansion,
                `${slug}: ${year} has invalid historical team ${split.teamCode}`);
        }
        for (const row of entries) {
            const tsAttempts = row.fieldGoalsAttempted + 0.44 * row.freeThrowsAttempted;
            const ts = tsAttempts ? row.points / (2 * tsAttempts) : null;
            const efg = row.fieldGoalsAttempted ? (row.fieldGoalsMade + 0.5 * row.threesMade) / row.fieldGoalsAttempted : null;
            report(row.trueShootingPct === null || (ts !== null && Math.abs(row.trueShootingPct - ts) <= 0.00050001),
                `${slug}: ${year} ${row.teamCode} trueShootingPct disagrees with PTS, FGA and FTA`);
            report(row.effectiveFieldGoalPct === null || (efg !== null && Math.abs(row.effectiveFieldGoalPct - efg) <= 0.00050001),
                `${slug}: ${year} ${row.teamCode} effectiveFieldGoalPct disagrees with FGM, 3PM and FGA`);
        }
        if (full && splits.length > 1) {
            for (const field of countingStats) {
                report(full[field] === splits.reduce((sum, split) => sum + split[field], 0),
                    `${slug}: ${year} TOT ${field} differs from the team splits`);
            }
            const minutes = splits.reduce((sum, split) => sum + split.minutes, 0);
            report(Math.abs(full.minutes - minutes) <= Math.floor(splits.length / 2),
                `${slug}: ${year} TOT minutes differ from the team splits beyond rounding`);
        }
    }
}

function checkPeople(db, people, rosters, settings, team, report) {
    const players = db.prepare(`
        SELECT p.*, r."basis", r."offense", r."defense", r."shooting", r."playmaking",
            r."rebounding", r."durability", r."overall",
            opening."abbreviation" AS "openingTeam", o."rotationOrder" AS "openingOrder",
            o."isStarter" AS "openingStarter", live."abbreviation" AS "currentTeam",
            m."rotationOrder" AS "currentOrder", m."isStarter" AS "currentStarter",
            c."salaryCost", c."status" AS "contractStatus", c."startSeasonYear", c."endSeasonYear",
            d."draftYear" AS "prospectYear", d."scoutingRank", d."scoutingNotes",
            fa."status" AS "freeAgencyStatus"
        FROM "Player" p
        LEFT JOIN "PlayerRating" r ON r."playerId" = p."id"
        LEFT JOIN "OpeningRosterSpot" o ON o."playerId" = p."id"
        LEFT JOIN "Team" opening ON opening."id" = o."teamId"
        LEFT JOIN "RosterSpot" m ON m."playerId" = p."id"
        LEFT JOIN "Team" live ON live."id" = m."teamId"
        LEFT JOIN "PlayerContract" c ON c."playerId" = p."id"
        LEFT JOIN "DraftProspect" d ON d."playerId" = p."id"
        LEFT JOIN "FreeAgent" fa ON fa."playerId" = p."id" AND fa."seasonId" = ?
    `).all(settings?.id ?? -1);
    const bySlug = new Map(players.map((player) => [player.slug, player]));
    const history = Map.groupBy(db.prepare(`
        SELECT h.*, t."abbreviation", t."isExpansion"
        FROM "HistoricalSeasonStat" h LEFT JOIN "Team" t ON t."id" = h."teamId"
    `).all(), (row) => row.playerId);
    const entries = new Set(people.map(({slug}) => slug));
    const relevant = team ? players.filter((player) => rosters.get(player.slug)?.team === team
        || player.openingTeam === team || player.currentTeam === team) : players;
    for (const player of relevant) report(entries.has(player.slug), `${player.slug}: loaded player has no matching seed file`);

    const payroll = new Map();
    for (const entry of people) {
        const {file, slug, group, stats, prospect} = entry;
        const player = bySlug.get(slug);
        if (!player) {
            report(false, `${file}: missing from the database; rebuild the scratch DB after changes`);
            continue;
        }
        const rows = history.get(player.id) ?? [];
        const bySeasonTeam = new Map(rows.map((row) => [`${row.seasonYear}/${row.teamCode}`, row]));
        report(sameFacts(player, entry.player), `${file}: loaded bio differs from file; rebuild the scratch DB`);
        report(rows.length === stats.length && stats.every((row) => {
            const found = bySeasonTeam.get(`${row.seasonYear}/${row.teamCode}`);
            return found && sameFacts(found, row);
        }), `${file}: loaded historical stats differ from file; rebuild the scratch DB`);
        report(player.openingSalaryCost === salaryTier(player.salary2025Usd),
            `${slug}: incorrect computed opening salary cost`);
        checkStats(slug, rows, report);
        report(player.birthDate === null || validDate(player.birthDate), `${slug}: birthDate must be a calendar date in YYYY-MM-DD`);
        if (rows.length) {
            report(player.nbaPlayerId && player.birthDate && player.heightInches && player.weightLbs,
                `${slug}: NBA history requires nbaPlayerId, birthDate, heightInches and weightLbs`);
            report(player.noHistoryReason === null, `${slug}: omit noHistoryReason when providing history`);
        } else {
            report(/https?:\/\/\S+/.test(player.noHistoryReason ?? ""),
                `${slug}: no NBA history requires a sourced noHistoryReason`);
        }
        report(sameFacts(player, playerRatings(player, rows, player.scoutingRank)), `${slug}: incorrect computed ratings`);

        if (group === "players") {
            const {team, rotationOrder, isStarter} = rosters.get(slug);
            report(player.openingTeam === team && player.openingOrder === rotationOrder && player.openingStarter === isStarter,
                `${slug}: expected opening assignment ${team} #${rotationOrder}`);
            report(player.currentTeam === team && player.currentOrder === rotationOrder && player.currentStarter === isStarter,
                `${slug}: expected current assignment ${team} #${rotationOrder}`);
            report(player.contractStatus === "ACTIVE" && player.startSeasonYear === 2026 && player.endSeasonYear === null
                && player.salaryCost === player.openingSalaryCost && player.salaryCost <= settings?.maxIndividualSalary,
            `${slug}: expected an opening contract at the computed cost within the individual maximum`);
            report(player.prospectYear === null && player.freeAgencyStatus === null, `${slug}: unexpected pool membership`);
            payroll.set(team, (payroll.get(team) ?? 0) + player.openingSalaryCost);
        } else {
            report(player.openingTeam === null && player.currentTeam === null && player.contractStatus === null,
                `${slug}: an opening pool player must be unrostered and have no contract`);
            if (prospect) {
                report(draftYears.includes(prospect.draftYear) && player.prospectYear === prospect.draftYear
                    && player.scoutingRank === prospect.scoutingRank && player.scoutingNotes === (prospect.scoutingNotes ?? null)
                    && player.freeAgencyStatus === null,
                `${slug}: expected matching ranked prospect in the ${prospect.draftYear} class`);
            } else {
                report(player.freeAgencyStatus === "AVAILABLE" && player.prospectYear === null,
                    `${slug}: expected an available 2026 free agent`);
            }
        }
    }
    for (const [team, total] of payroll) {
        report(total <= (settings?.salaryCap ?? 0),
            `${team}: opening payroll ${total} exceeds cap ${settings?.salaryCap}; verify salaries or obtain a dais-approved starting cap`);
    }
}

function checkPicks(db, picks, requiredTeams, mode, team, report) {
    const loaded = Map.groupBy(db.prepare(`
        SELECT p.*, original."abbreviation" AS "originalTeam", owner."abbreviation" AS "ownerTeam"
        FROM "DraftPick" p
        JOIN "Team" original ON original."id" = p."originalTeamId"
        LEFT JOIN "Team" owner ON owner."id" = p."ownerTeamId"
        WHERE (? IS NULL OR original."abbreviation" = ?)
    `).all(team ?? null, team ?? null), (row) => row.originalTeam);
    const files = new Map(picks.map((entry) => [entry.team, entry]));
    for (const [abbr] of loaded) report(files.has(abbr), `${abbr}: loaded picks have no matching seed file`);
    for (const {file, team: original, assets} of picks) {
        const rows = loaded.get(original) ?? [];
        const byYearRound = new Map(rows.map((row) => [`${row.draftYear}/${row.round}`, row]));
        report(rows.length === assets.length && assets.every((asset) => {
            const row = byYearRound.get(`${asset.draftYear}/${asset.round}`);
            return row && sameFacts(row, asset) && row.pickNumber === null && row.selectedProspectId === null
                && !row.moraleBoost && row.resolvedAt === null && row.resolutionNotes === null;
        }), `${file}: loaded opening picks differ from file; rebuild the scratch DB`);
    }
    if (mode === "full") {
        const incomplete = [...requiredTeams].filter((abbr) => files.get(abbr)?.assets.length !== 12
            || loaded.get(abbr)?.length !== 12);
        report(incomplete.length === 0, `Expected 12 draft picks per team for 2026–31; incomplete: ${incomplete.join(", ")}`);
        const numbers = new Set([...loaded.values()].flat().filter((row) => row.draftYear === 2026)
            .map((row) => row.originalPickNumber));
        const missing = Array.from({length: 60}, (_, index) => index + 1).filter((number) => !numbers.has(number));
        report(missing.length === 0, `Missing published 2026 original pick numbers: ${missing.join(", ")}`);
    }
}

export function checkSeed(db, {people, picks}, rosters, legacyTeams, expansionTeams, mode, team) {
    const errors = [];
    const report = (valid, message) => { if (!valid) errors.push(message); };
    const integrity = db.prepare("PRAGMA integrity_check").all().map((row) => row.integrity_check);
    report(integrity.join() === "ok", `SQLite integrity check failed: ${integrity.join("; ")}`);
    report(!db.prepare("PRAGMA foreign_key_check").get(), "SQLite foreign key check failed");

    const settings = checkLeague(db, legacyTeams, expansionTeams, report);
    checkPeople(db, people, rosters, settings, team, report);
    checkPicks(db, picks, new Set([...legacyTeams, ...expansionTeams]), mode, team, report);
    if (mode === "full") {
        const present = new Set(people.filter(({group}) => group === "players").map(({slug}) => slug));
        const missing = [...rosters.keys()].filter((slug) => !present.has(slug));
        report(missing.length === 0, `Missing ${missing.length} of 450 opening players; first missing: ${missing.slice(0, 12).join(", ")}`);
        const pools = Map.groupBy(people, ({prospect}) => prospect?.draftYear);
        for (const year of draftYears) {
            const count = pools.get(year)?.length ?? 0;
            report(count >= minimumProspects, `Expected at least ${minimumProspects} prospects for ${year}, found ${count}`);
        }
        const count = people.filter(({group}) => group === "free-agents").length;
        report(count >= minimumFreeAgents, `Expected at least ${minimumFreeAgents} opening free agents, found ${count}`);
    }
    if (errors.length) throw new Error(errors.join("\n"));
    console.log(`Seed check passed (${mode}${team ? `, ${team}` : ""}, ${people.length} player files and ${picks.length} draft-pick files).`);
}
