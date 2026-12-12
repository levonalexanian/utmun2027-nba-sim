import argparse
import csv
import re
import runpy
import sqlite3
from datetime import date
from pathlib import Path

SEED = Path(__file__).resolve().parents[1]
EXPANSION_TEAMS = {"LVJ", "SEA"}
PICK_REFERENCE = re.compile(r"\b(20\d\d) ([A-Z]{3}) round ([12])\b")


def read_rows(path, delimiter=","):
    with path.open(encoding="utf-8", newline="") as source:
        return list(csv.DictReader(source, delimiter=delimiter))


def validate(valid, message):
    if not valid:
        raise ValueError(message)


def check_rotations(db, source_dir):
    manifest = (SEED / "opening-rosters.tsv").read_text(encoding="utf-8")
    regenerate = runpy.run_path(str(SEED / "rotation.py"))["rotation"]
    expected = regenerate(manifest, source_dir)
    validate(manifest == expected, "Opening roster manifest differs from the pinned rotation data")
    observed = db.execute('''
        SELECT team.abbreviation, player.slug, spot.rotationOrder
        FROM OpeningRosterSpot spot JOIN Team team ON team.id = spot.teamId
        JOIN Player player ON player.id = spot.playerId
        ORDER BY team.abbreviation, spot.rotationOrder
    ''').fetchall()
    actual = "team\tslug\trotationOrder\n" + "".join(f"{team}\t{slug}\t{order}\n" for team, slug, order in observed)
    validate(actual == expected, "Loaded opening roster rotations differ from the pinned sources")


def check_player_facts(db):
    facts = {
        "jamal-shead": ("birthDate", "2002-07-24"),
        "dangelo-russell": ("jerseyNumber", None),
        "amen-thompson": ("previousTeam", "City Reapers (Overtime Elite)"),
        "andre-drummond": ("college", "Connecticut"),
        "austin-reaves": ("draftYear", 2021),
        "bez-mbeng": ("salary2025Usd", 3 * 73_153),
        "blake-wesley": ("salary2025Usd", 4_726_328 - 1_378_870 + 2_378_870),
        "bradley-beal": ("salary2025Usd", 19_383_010 + 5_354_000),
        "charles-bassey": ("salary2025Usd", 5 * 141_463 + 113_171),
        "jalen-green": ("salary2025Usd", 33_333_333),
        "jordan-clarkson": ("salary2025Usd", 14_285_714 - 3_634_153 + 3_634_153),
        "killian-hayes": ("salary2025Usd", 2 * 153_330 + 444_658),
        "kyle-anderson": ("salary2025Usd", 8_300_531 + 898_095),
        "malachi-smith": ("salary2025Usd", 42_650 + 2 * 73_153 + 65_838),
        "marcus-smart": ("salary2025Usd", 14_786_855 + 5_134_000),
        "mason-plumlee": ("salary2025Usd", 3_634_153 + 208_859 + 939_867),
        "mike-conley": ("salary2025Usd", 10_774_038 - 857_804 + 1_148_727),
        "nick-smith-jr": ("salary2025Usd", 2_710_680 + 649_632),
        "damian-lillard": ("salary2025Usd", 21_311_053 + 14_104_000),
        "olivier-maxence-prosper": ("salary2025Usd", 1_002_360 + round(636_435 * 134 / 174) + 527_879),
    }
    prorated = {
        "aj-lawson": (172, 27_343), "amari-williams": (107, 490_128),
        "bryce-mcgowens": (122, 710_927), "jd-davison": (168, 82_030),
        "kobe-sanders": (109, 475_497), "max-shulga": (145, 212_145),
        "myron-gardner": (120, 395_029),
        "ryan-nembhard": (130, 321_875), "spencer-jones": (121, 623_967),
    }
    for slug, (days, standard) in prorated.items():
        facts[slug] = ("salary2025Usd", round(636_435 * days / 174) + standard)
    for slug, (field, expected) in facts.items():
        value = db.execute(f'SELECT "{field}" FROM Player WHERE slug = ?', (slug,)).fetchone()
        validate(value == (expected,), f"{slug}: {field} should be {expected}")
    for slug, year, team, minutes in (
        ("aaron-nesmith", 2024, "IND", 1122),
        ("anthony-davis", 2024, "LAL", 1439),
        ("amir-coffey", 2025, "TOT", 491),
        ("collin-sexton", 2025, "TOT", 1613),
    ):
        row = db.execute('''
            SELECT minutes FROM HistoricalSeasonStat JOIN Player ON Player.id = playerId
            WHERE slug = ? AND seasonYear = ? AND teamCode = ?
        ''', (slug, year, team)).fetchone()
        validate(row == (minutes,), f"{slug}: expected {minutes} minutes for {year} {team}")
    row = db.execute('''
        SELECT effectiveFieldGoalPct FROM HistoricalSeasonStat JOIN Player ON Player.id = playerId
        WHERE slug = 'cj-mccollum' AND seasonYear = 2024 AND teamCode = 'NOP'
    ''').fetchone()
    validate(row == (0.530,), "cj-mccollum: expected .530 effective FG for 2024 NOP")


def check_experience(db):
    prior = {row["slug"]: int(row["seasons"])
             for row in read_rows(SEED / "players" / "seasons-before-2021.tsv", "\t")}
    players = db.execute("""
        SELECT p.slug, p.yearsPro, COUNT(DISTINCT s.seasonYear)
        FROM Player p LEFT JOIN HistoricalSeasonStat s
            ON s.playerId = p.id AND s.games > 0 AND s.seasonYear BETWEEN 2021 AND 2025
        WHERE NOT EXISTS (SELECT 1 FROM DraftProspect WHERE playerId = p.id)
        GROUP BY p.id
    """)
    errors = []
    for slug, years, recent in players:
        expected = prior.get(slug, 0) + recent
        if years != expected:
            errors.append(f"{slug}: yearsPro should be {expected}, got {years}")
    validate(not errors, "\n".join(errors))


def check_board(year, board, actual):
    validate(len(board) >= 64, f"{year}: expected at least 64 ranked prospects")
    previous = 0
    expected = []
    for rank, row in enumerate(board, 1):
        slug = row["slug"]
        published = row.get("publishedRank") or ""
        validate(published.isdecimal() and int(published) > previous and (year == 2028 or int(published) == rank),
                 f"{year} {slug}: invalid publishedRank {published!r} at rank {rank}")
        previous = int(published)
        validate(int(row["rank"]) == rank, f"{year} {slug}: expected board rank {rank}")
        expected.append((rank, slug))
    validate(actual == expected, f"{year}: ranked prospects differ from the pinned board")


def check_prospects(db):
    for year in (2026, 2027, 2028):
        board = read_rows(SEED / "prospects" / f"board-{year}.tsv", "\t")
        actual = db.execute('''
            SELECT prospect.scoutingRank, player.slug, player.birthDate
            FROM DraftProspect prospect JOIN Player player ON player.id = prospect.playerId
            WHERE prospect.draftYear = ? ORDER BY prospect.scoutingRank
        ''', (year,)).fetchall()
        check_board(year, board, [(rank, slug) for rank, slug, _ in actual])
        for _, slug, birth_date in actual:
            validate(birth_date is None or date.fromisoformat(birth_date).year <= year - 19,
                     f"{slug}: must turn 19 by year-end to enter the {year} draft")
    leonard = db.execute("SELECT position, heightInches, weightLbs, previousTeam FROM Player WHERE slug = 'josh-leonard'").fetchone()
    validate(leonard == ("SF", 79, 205, "Wilson High School"), "Josh Leonard's Wilson listing does not match")
    jamison = db.execute("SELECT name, previousTeam FROM Player WHERE slug = 'tyrone-jamison-jr'").fetchone()
    validate(jamison == ("Tyrone Jamison Jr.", "Calvary Baptist Academy"), "Tyrone Jamison Jr.'s signing bio does not match")


def check_links(terms):
    redirects = {}
    for source, note in terms.items():
        if not note:
            continue
        for directive in re.finditer(r"\bsee\b\s*", note, re.IGNORECASE):
            validate(PICK_REFERENCE.match(note, directive.end()),
                     f"{source}: invalid pick reference {note[directive.start():]!r}")
        targets = []
        for year, origin, round_no in PICK_REFERENCE.findall(note):
            target = (int(year), origin, int(round_no))
            validate(target != source and (terms.get(target) or "").strip(),
                     f"{source}: missing linked terms on {target}")
            targets.append(target)
        if targets and not re.sub(r"\bsee\b[^.]*\.?", "", note, flags=re.IGNORECASE).strip():
            redirects[source] = targets

    def follow(source, visited):
        validate(source not in visited, f"{source}: circular pick redirect")
        for target in redirects.get(source, ()):
            follow(target, visited | {source})

    for source in redirects:
        follow(source, set())


def check_picks(db):
    picks = db.execute('''
        SELECT pick.draftYear, pick.originalPickNumber, pick.round, original.abbreviation,
               owner.abbreviation, pick.status, pick.protectionNotes
        FROM DraftPick pick JOIN Team original ON original.id = pick.originalTeamId
        LEFT JOIN Team owner ON owner.id = pick.ownerTeamId
    ''').fetchall()
    published = read_rows(SEED / "draft-picks" / "published-2026.tsv", "\t")
    expected = [(int(row["number"]), int(row["round"]), row["origin"], row["owner"]) for row in published]
    actual = []
    for year, number, round_no, origin, owner, status, _ in picks:
        if year != 2026 or origin in EXPANSION_TEAMS:
            continue
        validate(round_no in (1, 2) and isinstance(number, int) and 30 * (round_no - 1) < number <= 30 * round_no,
                 f"2026 {origin} round {round_no}: invalid published pick number {number}")
        validate(status == "AVAILABLE", f"2026 {origin} pick {number}: expected AVAILABLE, got {status}")
        actual.append((number, round_no, origin, owner))
    validate(len(expected) == 60 and sorted(actual) == expected, "published 2026 pick numbers, origins or owners differ")
    expansion = {(number, round_no, origin, owner, status) for year, number, round_no, origin, owner, status, _ in picks
                 if year == 2026 and origin in EXPANSION_TEAMS}
    validate(expansion == {(None, round_no, team, team, "AVAILABLE") for team in EXPANSION_TEAMS for round_no in (1, 2)},
             "expected four unnumbered, self-owned 2026 expansion picks")
    terms = {(year, origin, round_no): note for year, _, round_no, origin, _, _, note in picks}
    check_links(terms)


def main():
    parser = argparse.ArgumentParser(description="Check the full opening seed against independent data sources")
    parser.add_argument("database", type=Path)
    sources = parser.add_mutually_exclusive_group(required=True)
    sources.add_argument("source_directory", type=Path, nargs="?", help="Directory containing the pinned rotation CSVs")
    sources.add_argument("--database-only", action="store_true", help="Run the offline checks without rotation CSVs")
    args = parser.parse_args()
    with sqlite3.connect(args.database.resolve().as_uri() + "?mode=ro", uri=True) as db:
        if not args.database_only:
            check_rotations(db, args.source_directory)
        check_player_facts(db)
        check_experience(db)
        check_prospects(db)
        check_picks(db)
    print("Seed data audit passed for player facts, prospect boards and draft picks.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, sqlite3.Error) as error:
        raise SystemExit(str(error)) from error
