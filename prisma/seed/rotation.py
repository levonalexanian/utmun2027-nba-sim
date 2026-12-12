import argparse
import csv
import difflib
import io
import re
import sys
import unicodedata
from collections import Counter, defaultdict
from pathlib import Path
from urllib.request import urlopen


SOURCE = (
    "https://raw.githubusercontent.com/ismayc/nba-season-data/"
    "b5b96b7dd49c9ffce1fee5ab23b7337de4ae612b/data/2025-26"
)
MANIFEST = Path(__file__).with_name("opening-rosters.tsv")
ALIASES = {
    "xavier-tillman-sr": "xavier-tillman",
    "ron-holland": "ronald-holland-ii",
    "cameron-christie": "cam-christie",
    "herb-jones": "herbert-jones",
    "moe-wagner": "moritz-wagner",
}
MINUTES_ALIASES = {"bobby-portis": "bobby-portis-jr"}
NO_APPEARANCES = {
    "kyrie-irving", "fred-vanvleet", "tyrese-haliburton", "damian-lillard", "thomas-sorber",
}


def slug(name):
    normalized = unicodedata.normalize("NFKD", name.lower()).translate(str.maketrans({
        "đ": "d", "ø": "o", "ł": "l", "ß": "ss", "ı": "i", "æ": "ae", "œ": "oe",
        ".": "", "'": "", "’": "",
    }))
    base = "".join(char for char in normalized if not unicodedata.category(char).startswith("M"))
    return re.sub(r"[^a-z0-9]+", "-", base).strip("-")


def read_source(file, directory):
    if directory:
        content = (directory / file).read_text(encoding="utf-8")
    else:
        with urlopen(f"{SOURCE}/{file}", timeout=30) as response:
            content = response.read().decode("utf-8")
    return csv.DictReader(io.StringIO(content))


def rotation(manifest, directory):
    minutes = {slug(row["player"]): int(row["mp"]) for row in read_source("per100.csv", directory)}
    starts = Counter()
    appearances = Counter()
    for row in read_source("box_scores.csv", directory):
        if row["season_type"] != "Regular Season" or row["did_not_play"] != "false" or row["game_id"] == "401809839":
            continue
        player = slug(row["player"])
        appearances[player] += 1
        starts[player] += row["starter"] == "true"

    teams = defaultdict(list)
    for row in csv.DictReader(io.StringIO(manifest), delimiter="\t"):
        player = row["slug"]
        key = ALIASES.get(player, player)
        minutes_key = MINUTES_ALIASES.get(key, key)
        if (minutes_key not in minutes or key not in appearances) and player not in NO_APPEARANCES:
            raise ValueError(f"No matching rotation data for {row['team']} {player}")
        regular_starter = starts[key] >= 10 and 2 * starts[key] >= appearances[key]
        teams[row["team"]].append((-regular_starter, -minutes.get(minutes_key, 0), -starts[key], player))

    lines = ["team\tslug\trotationOrder\n"]
    for team, players in sorted(teams.items()):
        lines.extend(f"{team}\t{entry[-1]}\t{order}\n" for order, entry in enumerate(sorted(players), 1))
    return "".join(lines)


def main():
    parser = argparse.ArgumentParser(description="Reproduce opening roster order from the pinned 2025–26 rotation data.")
    parser.add_argument("--check", action="store_true", help="Fail if the manifest differs from the regenerated output.")
    parser.add_argument("--source-dir", type=Path, help="Read previously downloaded per100.csv and box_scores.csv.")
    args = parser.parse_args()
    manifest = MANIFEST.read_text(encoding="utf-8")
    expected = rotation(manifest, args.source_dir)
    if not args.check:
        sys.stdout.write(expected)
    elif expected != manifest:
        sys.stderr.writelines(difflib.unified_diff(
            manifest.splitlines(keepends=True), expected.splitlines(keepends=True),
            fromfile=MANIFEST.name, tofile="pinned rotation",
        ))
        return 1
    else:
        print("Opening roster order matches the pinned rotation data.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
