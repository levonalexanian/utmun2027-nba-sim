import argparse
import csv
import re
import runpy
import sqlite3
from datetime import date
from pathlib import Path

SEED = Path(__file__).resolve().parents[1]
EXPANSION_TEAMS = {"LVJ", "SEA"}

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


def check_prospects(db):
    for year in (2026, 2027, 2028):
        board = read_rows(SEED / "prospects" / f"board-{year}.tsv", "\t")
        expected = [(int(row["rank"]), row["slug"]) for row in board]
        actual = db.execute('''
            SELECT prospect.scoutingRank, player.slug, player.birthDate
            FROM DraftProspect prospect JOIN Player player ON player.id = prospect.playerId
            WHERE prospect.draftYear = ? ORDER BY prospect.scoutingRank
        ''', (year,)).fetchall()
        validate(len(expected) == 64 and [(rank, slug) for rank, slug, _ in actual] == expected,
                 f"{year}: ranked prospects differ from the pinned board")
        for _, slug, birth_date in actual:
            validate(birth_date is None or date.fromisoformat(birth_date).year <= year - 19,
                     f"{slug}: must turn 19 by year-end to enter the {year} draft")
    leonard = db.execute("SELECT position, heightInches, weightLbs, previousTeam FROM Player WHERE slug = 'josh-leonard'").fetchone()
    validate(leonard == ("SF", 79, 205, "Wilson High School"), "Josh Leonard's Wilson listing does not match")
    jamison = db.execute("SELECT name, previousTeam FROM Player WHERE slug = 'tyrone-jamison-jr'").fetchone()
    validate(jamison == ("Tyrone Jamison Jr.", "Calvary Baptist Academy"), "Tyrone Jamison Jr.'s signing bio does not match")


def check_picks(db):
    picks = db.execute('''
        SELECT pick.draftYear, pick.originalPickNumber, pick.round, original.abbreviation,
               owner.abbreviation, pick.status, pick.protectionNotes
        FROM DraftPick pick JOIN Team original ON original.id = pick.originalTeamId
        LEFT JOIN Team owner ON owner.id = pick.ownerTeamId
    ''').fetchall()
    published = read_rows(SEED / "draft-picks" / "published-2026.tsv", "\t")
    expected = [(int(row["number"]), int(row["round"]), row["origin"], row["owner"]) for row in published]
    actual = sorted((number, round_no, origin, owner) for year, number, round_no, origin, owner, _, _ in picks
                    if year == 2026 and origin not in EXPANSION_TEAMS)
    validate(len(expected) == 60 and actual == expected, "published 2026 pick numbers, origins or owners differ")
    expansion = {(number, round_no, origin, owner, status) for year, number, round_no, origin, owner, status, _ in picks
                 if year == 2026 and origin in EXPANSION_TEAMS}
    validate(expansion == {(None, round_no, team, team, "AVAILABLE") for team in EXPANSION_TEAMS for round_no in (1, 2)},
             "expected four unnumbered, self-owned 2026 expansion picks")
    terms = {(year, origin, round_no): note for year, _, round_no, origin, _, _, note in picks}
    for source, note in terms.items():
        for year, origin, round_no in re.findall(r"\b(20\d\d) ([A-Z]{3}) round ([12])\b", note or ""):
            target = (int(year), origin, int(round_no))
            validate(target != source and terms.get(target), f"{source}: missing linked terms on {target}")


def main():
    parser = argparse.ArgumentParser(description="Check the full opening seed against independent data sources")
    parser.add_argument("database", type=Path)
    parser.add_argument("source_directory", type=Path, help="Directory containing the pinned rotation CSVs")
    args = parser.parse_args()
    with sqlite3.connect(args.database.resolve().as_uri() + "?mode=ro", uri=True) as db:
        check_rotations(db, args.source_directory)
        check_player_facts(db)
        check_prospects(db)
        check_picks(db)
    print("Seed data audit passed for opening rotations, player facts, prospect boards and draft picks.")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, sqlite3.Error) as error:
        raise SystemExit(str(error)) from error
