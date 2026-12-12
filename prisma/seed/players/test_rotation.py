import csv
import runpy
import tempfile
import unittest
from pathlib import Path

rotation = runpy.run_path(str(Path(__file__).resolve().parents[1] / "rotation.py"))["rotation"]


def manifest(slugs):
    return "team\tslug\trotationOrder\n" + "".join(
        f"NYK\t{slug}\t{order}\n" for order, slug in enumerate(slugs, 1)
    )


class RotationTest(unittest.TestCase):
    def setUp(self):
        self.minutes = {"Bobby Portis Jr.": 1200}
        self.games = []

    def appearances(self, player, minutes, starts, games):
        self.minutes[player] = minutes
        for game in range(games):
            self.games.append((game, player, "Regular Season", "false", "true" if game < starts else "false"))

    def assert_order(self, incoming, expected):
        with tempfile.TemporaryDirectory() as scratch:
            directory = Path(scratch)
            with (directory / "per100.csv").open("w", encoding="utf-8", newline="") as totals:
                writer = csv.writer(totals)
                writer.writerow(("player", "mp"))
                writer.writerows(self.minutes.items())
            with (directory / "box_scores.csv").open("w", encoding="utf-8", newline="") as box_scores:
                writer = csv.writer(box_scores)
                writer.writerow(("game_id", "player", "season_type", "did_not_play", "starter"))
                writer.writerows(self.games)
            self.assertEqual(rotation(manifest(incoming), directory), manifest(expected))

    def test_cup_semifinal_counts_and_final_is_excluded(self):
        self.appearances("Mikal Bridges", 2300, 9, 9)
        self.appearances("Jalen Brunson", 2400, 9, 9)
        self.games.append(("401809837", "Mikal Bridges", "Regular Season", "false", "true"))
        self.games.append(("401809839", "Jalen Brunson", "Regular Season", "false", "true"))
        self.assert_order(["jalen-brunson", "mikal-bridges"], ["mikal-bridges", "jalen-brunson"])

    def test_aliases_match_minutes_and_preserve_manifest_slugs(self):
        self.games.append((0, "Bobby Portis", "Regular Season", "false", "false"))
        self.appearances("Xavier Tillman", 1400, 0, 1)
        self.appearances("Josh Hart", 1100, 0, 1)
        self.assert_order(
            ["josh-hart", "bobby-portis", "xavier-tillman-sr"],
            ["xavier-tillman-sr", "bobby-portis", "josh-hart"],
        )

    def test_ten_starts_in_half_of_regular_season_appearances(self):
        self.appearances("Mikal Bridges", 500, 10, 20)
        self.appearances("Josh Hart", 600, 10, 21)
        self.games.append((20, "Mikal Bridges", "Regular Season", "true", "false"))
        self.games.append((21, "Mikal Bridges", "Playoffs", "false", "false"))
        self.assert_order(["josh-hart", "mikal-bridges"], ["mikal-bridges", "josh-hart"])

    def test_minutes_then_starts_then_slug_with_inactive_players_last(self):
        self.appearances("Josh Hart", 800, 2, 8)
        self.appearances("Mikal Bridges", 800, 4, 8)
        self.appearances("Jalen Brunson", 800, 2, 8)
        self.appearances("Karl-Anthony Towns", 900, 1, 8)
        self.assert_order(
            ["kyrie-irving", "josh-hart", "jalen-brunson", "mikal-bridges", "karl-anthony-towns"],
            ["karl-anthony-towns", "mikal-bridges", "jalen-brunson", "josh-hart", "kyrie-irving"],
        )


if __name__ == "__main__":
    unittest.main()
