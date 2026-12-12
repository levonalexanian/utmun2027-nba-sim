import tempfile
import unittest
from pathlib import Path

from rotation import rotation, slug


class RotationTest(unittest.TestCase):
    def test_name_folding(self):
        self.assertEqual(slug("Karl–Anthony Towns"), "karl-anthony-towns")
        self.assertEqual(slug("Đorđe Łukasz O’Neal Jr."), "dorde-lukasz-oneal-jr")

    def test_offline_order(self):
        players = [
            ("Starter", 20, 10, 100),
            ("Reserve", 21, 10, 800),
            ("Alpha", 21, 9, 700),
            ("Bravo", 21, 9, 700),
            ("Charlie", 21, 8, 700),
        ]
        header = "team\tslug\trotationOrder\n"
        order = [slug(name) for name, *_ in players] + ["kyrie-irving"]
        with tempfile.TemporaryDirectory() as scratch:
            directory = Path(scratch)
            (directory / "per100.csv").write_text("player,mp\n" + "".join(
                f"{name},{minutes}\n" for name, _, _, minutes in players
            ))
            (directory / "box_scores.csv").write_text("game_id,player,season_type,did_not_play,starter\n" + "".join(
                f"{i},{name},Regular Season,false,{str(i < starts).lower()}\n"
                for name, games, starts, _ in players for i in range(games)
            ))
            manifest = header + "".join(f"BOS\t{name}\t{i}\n" for i, name in enumerate(reversed(order), 1))
            result = rotation(manifest, directory)
            self.assertEqual(result, header + "".join(f"BOS\t{name}\t{i}\n" for i, name in enumerate(order, 1)))


if __name__ == "__main__":
    unittest.main()
