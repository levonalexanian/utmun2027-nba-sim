import {isDeepStrictEqual} from "node:util";
import {historyTotals, readUtf8, sameFacts, sameHistory} from "./inputs.mjs";
import {opening} from "./league.mjs";
import {checkProvenance} from "./provenance.mjs";
import {playerRatings, salaryTier} from "./ratings.mjs";

const draftYears = opening.seasons.map(({startYear}) => startYear);
const minimumProspects = 64;
const minimumFreeAgents = 32;

function checkLeague(db, legacyTeams, expansionTeams, report) {
    const teams = db.prepare('SELECT * FROM "Team" ORDER BY "abbreviation"').all();
    const settings = db.prepare('SELECT * FROM "LeagueSettings" WHERE "id" = ?').get(opening.settings.id);
    const seasons = db.prepare('SELECT * FROM "SimSeason" ORDER BY "startYear"').all();
    const openingSeason = seasons.find(({startYear}) => startYear === opening.settings.currentYear);
    const classes = db.prepare('SELECT "draftYear" FROM "DraftClass" ORDER BY "draftYear"').all();
    const expansion = teams.filter((row) => row.isExpansion).map((row) => row.abbreviation);
    const byTeam = new Map(teams.map((row) => [row.abbreviation, row]));
    report(teams.length === 32 && teams.filter((row) => row.conference === "EAST").length === 16,
        "Expected 32 teams with 16 in each conference");
    for (const expected of opening.teams) {
        const row = byTeam.get(expected.abbreviation);
        report(row && sameFacts(row, expected), `${expected.abbreviation}: team identity differs from opening fixture`);
    }
    report(expansion.join() === [...expansionTeams].sort().join(), "Expected only LVJ and SEA as expansion teams");
    report(byTeam.get("MIN")?.conference === "EAST" && byTeam.get("MIN")?.division === "CENTRAL",
        "Expected MIN in East/Central");
    report(byTeam.get("SEA")?.conference === "WEST" && byTeam.get("SEA")?.division === "NORTHWEST"
        && byTeam.get("LVJ")?.conference === "WEST" && byTeam.get("LVJ")?.division === "PACIFIC",
    "Expected SEA in West/Northwest and LVJ in West/Pacific");
    for (const team of legacyTeams) report(byTeam.has(team) && !byTeam.get(team).isExpansion, `Missing legacy team ${team}`);
    const {currentYear, ...expectedSettings} = opening.settings;
    report(settings && openingSeason && settings.currentSeasonId === openingSeason.id && sameFacts(settings, expectedSettings),
        `Expected opening league settings and current season ${currentYear}`);
    report(seasons.length === opening.seasons.length && opening.seasons.every((expected, index) => (
        sameFacts(seasons[index], expected)
        && seasons[index].regularSeasonDay === 0 && seasons[index].tradeDeadlinePassed === 0
        && seasons[index].lotteryRevealedCount === 0 && seasons[index].lotterySeed === null
    )), "Expected the three opening seasons with configured seeds, salary rules and initial phase state");
    report(classes.map((row) => row.draftYear).join() === draftYears.join(), "Expected the 2026, 2027 and 2028 draft classes");
    const missingSeasonTeam = db.prepare(`
        SELECT 1 FROM "SimSeason" s CROSS JOIN "Team" t
        LEFT JOIN "SeasonTeam" st ON st."seasonId" = s."id" AND st."teamId" = t."id"
        WHERE st."teamId" IS NULL OR st."conferenceSeed" IS NOT NULL OR st."playoffSeed" IS NOT NULL
            OR st."lotteryOrder" IS NOT NULL OR st."lotteryWeight" IS NOT NULL
        LIMIT 1
    `).get();
    report(!missingSeasonTeam, "Expected every opening season/team assignment with no standings or lottery fields");
    const drafts = db.prepare('SELECT * FROM "ExpansionDraft"').all();
    report(drafts.length === 1 && drafts[0].seasonId === openingSeason?.id && drafts[0].firstTeamId === null
        && drafts[0].protectionsLockedAt === null && drafts[0].completedAt === null,
    "Expected a new unlocked 2026 expansion draft");
    report(!db.prepare('SELECT 1 FROM "ExpansionProtection" UNION ALL SELECT 1 FROM "ExpansionPick" LIMIT 1').get(),
        "Expected no opening expansion protections or picks");
    const badTactics = db.prepare(`
        SELECT 1 FROM "Team" t LEFT JOIN "TeamTactics" tt ON tt."teamId" = t."id"
        WHERE tt."teamId" IS NULL OR tt."pace" <> 0 OR tt."threePointEmphasis" <> 0
            OR tt."defensiveFocus" <> 'BALANCED' OR tt."loadManagement" <> 0
            OR tt."developmentPlan" <> 'BALANCED' OR tt."notes" IS NOT NULL
        LIMIT 1
    `).get();
    report(!badTactics, "Expected default opening tactics for every team");
    const badStaff = db.prepare(`
        WITH roles("role") AS (VALUES ('HEAD_COACH'), ('DEVELOPMENT'), ('NUTRITION'))
        SELECT 1 FROM "Team" t CROSS JOIN roles r
        LEFT JOIN "TeamStaff" ts ON ts."teamId" = t."id" AND ts."role" = r."role"
        WHERE ts."teamId" IS NULL OR ts."quality" <> 5 OR ts."name" IS NOT NULL OR ts."plan" IS NOT NULL
        LIMIT 1
    `).get();
    report(!badStaff, "Expected three default opening staff roles for every team");
    report(!db.prepare(`
        SELECT 1 FROM "Team" t WHERE t."isExpansion" AND (
            EXISTS (SELECT 1 FROM "OpeningRosterSpot" o WHERE o."teamId" = t."id")
            OR EXISTS (SELECT 1 FROM "RosterSpot" r WHERE r."teamId" = t."id")
        )
    `).get(), "Expected empty opening rosters for SEA and LVJ");
    return openingSeason;
}

function validDate(value) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(value ?? "")) return false;
    const date = new Date(`${value}T00:00:00Z`);
    return Number.isFinite(date.valueOf()) && date.toISOString().slice(0, 10) === value;
}

function checkPeople(db, people, rosters, openingSeason, team, report) {
    const manifestSlugs = team ? [...rosters].filter(([, assignment]) => assignment.team === team).map(([slug]) => slug) : [];
    const playerFilter = team ? `WHERE opening."abbreviation" = ? OR live."abbreviation" = ?
        ${manifestSlugs.length ? `OR p."slug" IN (${manifestSlugs.map(() => "?").join(", ")})` : ""}` : "";
    const players = db.prepare(`
        SELECT p.*, r."basis", r."offense", r."defense", r."shooting", r."playmaking",
            r."rebounding", r."durability", r."overall",
            opening."abbreviation" AS "openingTeam", o."rotationOrder" AS "openingOrder",
            o."isStarter" AS "openingStarter", live."abbreviation" AS "currentTeam",
            m."rotationOrder" AS "currentOrder", m."isStarter" AS "currentStarter", m."targetMinutes",
            c."salaryCost", c."status" AS "contractStatus", c."startSeasonYear", c."endSeasonYear",
            d."draftYear" AS "prospectYear", d."scoutingRank", d."scoutingNotes",
            fa."status" AS "freeAgencyStatus", fa."notes" AS "freeAgencyNotes", fa."bidRound",
            EXISTS (SELECT 1 FROM "FreeAgentAllowedTeam" WHERE "freeAgentId" = fa."id") AS "hasAllowedTeams",
            EXISTS (SELECT 1 FROM "FreeAgentBid" WHERE "freeAgentId" = fa."id") AS "hasBids"
        FROM "Player" p
        LEFT JOIN "PlayerRating" r ON r."playerId" = p."id"
        LEFT JOIN "OpeningRosterSpot" o ON o."playerId" = p."id"
        LEFT JOIN "Team" opening ON opening."id" = o."teamId"
        LEFT JOIN "RosterSpot" m ON m."playerId" = p."id"
        LEFT JOIN "Team" live ON live."id" = m."teamId"
        LEFT JOIN "PlayerContract" c ON c."playerId" = p."id"
        LEFT JOIN "DraftProspect" d ON d."playerId" = p."id"
        LEFT JOIN "FreeAgent" fa ON fa."playerId" = p."id" AND fa."seasonId" = ?
        ${playerFilter}
    `).all(openingSeason?.id ?? -1, ...(team ? [team, team, ...manifestSlugs] : []));
    const bySlug = new Map(players.map((player) => [player.slug, player]));
    const historyQuery = `
        SELECT h.*, t."abbreviation", t."isExpansion"
        FROM "HistoricalSeasonStat" h LEFT JOIN "Team" t ON t."id" = h."teamId"
    `;
    const forPlayer = team ? db.prepare(`${historyQuery} WHERE h."playerId" = ?`) : null;
    const history = forPlayer ? players.flatMap(({id}) => forPlayer.all(id)) : db.prepare(historyQuery).all();
    const byPlayer = Map.groupBy(history, (row) => row.playerId);
    const entries = new Set(people.map(({slug}) => slug));
    for (const player of players) report(entries.has(player.slug), `${player.slug}: loaded player has no matching seed file`);

    const payroll = new Map();
    for (const entry of people) {
        const {file, slug, group, stats, prospect} = entry;
        const player = bySlug.get(slug);
        if (!player) {
            report(false, `${file}: missing from the database; rebuild the scratch DB after changes`);
            continue;
        }
        const rows = byPlayer.get(player.id) ?? [];
        report(sameFacts(player, entry.player), `${file}: loaded bio differs from file; rebuild the scratch DB`);
        report(sameHistory(rows, stats), `${file}: loaded historical stats differ from file; rebuild the scratch DB`);
        report(player.openingSalaryCost === salaryTier(player.salary2025Usd),
            `${slug}: incorrect computed opening salary cost`);
        for (const {seasonYear, teamCode, abbreviation, isExpansion, games, minutes} of rows) {
            if (minutes > games * 48) {
                console.warn(`${slug}: verify overtime minutes for ${seasonYear} ${teamCode} against the box scores`);
            }
            report(teamCode === "TOT" || (teamCode === abbreviation && !isExpansion),
                `${slug}: ${seasonYear} has invalid historical team ${teamCode}`);
        }
        const totals = historyTotals(rows, (valid, message) => report(valid, `${slug}: ${message}`));
        report(player.birthDate === null || validDate(player.birthDate), `${slug}: birthDate must be a calendar date in YYYY-MM-DD`);
        if (rows.length) {
            report(player.nbaPlayerId && player.birthDate && player.heightInches && player.weightLbs,
                `${slug}: NBA history requires nbaPlayerId, birthDate, heightInches and weightLbs`);
            report(player.noHistoryReason === null, `${slug}: omit noHistoryReason when providing history`);
        } else {
            const reason = player.noHistoryReason ?? "";
            const urls = /https?:\/\/\S+/g;
            report((reason.match(urls) ?? []).some((url) => URL.canParse(url)) && /\p{L}/u.test(reason.replace(urls, "")),
                `${slug}: no NBA history requires a sourced noHistoryReason`);
        }
        report(sameFacts(player, playerRatings(player, totals, player.scoutingRank)), `${slug}: incorrect computed ratings`);

        if (group === "players") {
            const {team, rotationOrder, isStarter} = rosters.get(slug);
            report(player.openingTeam === team && player.openingOrder === rotationOrder && player.openingStarter === isStarter,
                `${slug}: expected opening assignment ${team} #${rotationOrder}`);
            report(player.currentTeam === team && player.currentOrder === rotationOrder && player.currentStarter === isStarter
                && player.targetMinutes === null,
                `${slug}: expected current assignment ${team} #${rotationOrder} with no target minutes`);
            report(player.contractStatus === "ACTIVE" && player.startSeasonYear === openingSeason?.startYear && player.endSeasonYear === null
                && player.salaryCost === player.openingSalaryCost && player.salaryCost <= openingSeason?.maxIndividualSalary,
            `${slug}: expected an opening contract at the computed cost within the individual maximum`);
            report(player.prospectYear === null && player.freeAgencyStatus === null, `${slug}: unexpected pool membership`);
            payroll.set(team, (payroll.get(team) ?? 0) + player.openingSalaryCost);
        } else {
            report(player.openingTeam === null && player.currentTeam === null && player.contractStatus === null,
                `${slug}: an opening pool player must be unrostered and have no contract`);
            if (prospect) {
                report(player.draftPickNumber === null && player.draftYear === player.prospectYear && draftYears.includes(prospect.draftYear) && player.prospectYear === prospect.draftYear
                    && sameFacts(player, prospect)
                    && player.freeAgencyStatus === null,
                `${slug}: expected matching ranked prospect in the ${prospect.draftYear} class`);
            } else {
                report(player.freeAgencyStatus === "AVAILABLE" && player.prospectYear === null
                    && player.bidRound === 1 && player.freeAgencyNotes === null && !player.hasAllowedTeams && !player.hasBids,
                `${slug}: expected an unrestricted 2026 free agent in round 1 with no notes or bids`);
            }
        }
    }
    for (const [team, total] of payroll) {
        report(total <= (openingSeason?.salaryCap ?? 0),
            `${team}: opening payroll ${total} exceeds cap ${openingSeason?.salaryCap}; verify salaries or obtain a dais-approved starting cap`);
    }
}

function referenceRows(file) {
    return readUtf8(new URL(file, import.meta.url)).trimEnd().split(/\r?\n/).slice(1).map((line) => line.split("\t"));
}

function checkBoards(db, report) {
    const board = db.prepare(`
        SELECT d.scoutingRank, p.slug FROM DraftProspect d JOIN Player p ON p.id=d.playerId
        WHERE d.draftYear=? ORDER BY d.scoutingRank
    `);
    for (const year of draftYears) {
        const expected = referenceRows(`prospects/board-${year}.tsv`).map(([rank, slug]) => [Number(rank), slug]);
        report(isDeepStrictEqual(board.all(year).map(Object.values), expected), `${year}: prospects differ from pinned board`);
    }
}

function checkPicks(db, picks, requiredTeams, mode, team, report) {
    const loaded = Map.groupBy(db.prepare(`
        SELECT p.*, original."abbreviation" AS "originalTeam", owner."abbreviation" AS "ownerTeam"
        FROM "DraftPick" p
        JOIN "Team" original ON original."id" = p."originalTeamId"
        LEFT JOIN "Team" owner ON owner."id" = p."ownerTeamId"
        ${team ? 'WHERE original."abbreviation" = ?' : ""}
    `).all(...(team ? [team] : [])), (row) => row.originalTeam);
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
        const published = referenceRows("draft-picks/published-2026.tsv")
            .map(([number, round, origin, owner]) => [Number(number), Number(round), origin, owner]);
        const actual = [...loaded.values()].flat().filter((row) => row.originalPickNumber !== null)
            .sort((a, b) => a.originalPickNumber - b.originalPickNumber)
            .map((row) => [row.originalPickNumber, row.round, row.originalTeam, row.ownerTeam]);
        report(isDeepStrictEqual(actual, published), "Opening assets differ from published 2026 draft order or ownership");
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

    checkProvenance(people, picks, report, mode);
    const openingSeason = checkLeague(db, legacyTeams, expansionTeams, report);
    if (!team) {
        report(!db.prepare("SELECT 1 FROM FreeAgent WHERE seasonId<>? LIMIT 1").get(openingSeason?.id ?? -1),
            "Expected no future free-agent listings");
    }
    checkPeople(db, people, rosters, openingSeason, team, report);
    checkPicks(db, picks, new Set([...legacyTeams, ...expansionTeams]), mode, team, report);
    if (mode === "full") {
        for (const table of ["Game", "PlayoffSeries", "Injury", "Trade", "LeagueTransaction", "PopularityLog"]) {
            report(!db.prepare(`SELECT 1 FROM "${table}" LIMIT 1`).get(), `Expected no opening ${table} rows`);
        }
        const {rosterMin, rosterMax} = opening.settings;
        const outside = db.prepare(`
            SELECT t.abbreviation FROM Team t LEFT JOIN OpeningRosterSpot o ON t.id=o.teamId
            WHERE NOT t.isExpansion GROUP BY t.id HAVING count(o.playerId) NOT BETWEEN ? AND ?
        `).all(rosterMin, rosterMax);
        report(!outside.length && rosterMax >= 12, "Configured roster limits cannot accommodate the opening draft and rosters");
        checkBoards(db, report);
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
