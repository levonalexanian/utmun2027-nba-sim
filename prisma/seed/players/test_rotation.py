import csv
import runpy
import tempfile
import unittest
from pathlib import Path

rotation = runpy.run_path(str(Path(__file__).resolve().parents[1] / "rotation.py"))["rotation"]


class RotationTest(unittest.TestCase):
    def test_cup_semifinal_counts_and_final_is_excluded(self):
        with tempfile.TemporaryDirectory() as scratch:
            directory = Path(scratch)
            (directory / "per100.csv").write_text(
                "player,mp\nBobby Portis Jr.,1\nMikal Bridges,2300\nJalen Brunson,2400\n", encoding="utf-8"
            )
            with (directory / "box_scores.csv").open("w", encoding="utf-8", newline="") as box_scores:
                writer = csv.writer(box_scores)
                writer.writerow(("game_id", "player", "season_type", "did_not_play", "starter"))
                for game in range(9):
                    for player in ("Mikal Bridges", "Jalen Brunson"):
                        writer.writerow((game, player, "Regular Season", "false", "true"))
                writer.writerow(("401809837", "Mikal Bridges", "Regular Season", "false", "true"))
                writer.writerow(("401809839", "Jalen Brunson", "Regular Season", "false", "true"))

            header = "team\tslug\trotationOrder\n"
            incoming = header + "NYK\tjalen-brunson\t1\nNYK\tmikal-bridges\t2\n"
            expected = header + "NYK\tmikal-bridges\t1\nNYK\tjalen-brunson\t2\n"
            self.assertEqual(rotation(incoming, directory), expected)


if __name__ == "__main__":
    unittest.main()
