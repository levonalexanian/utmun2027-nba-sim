import os
from pathlib import Path
import sqlite3
import subprocess
import tempfile
import unittest


class LocalToolsTest(unittest.TestCase):
    def test_scratch_guards(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory, "league.db")
            for target in ("relative.db", f"{path}?name=test.db"):
                result = subprocess.run(["make", "db-migrate", f"DB_PATH={target}"], capture_output=True)
                self.assertIn(b"absolute DB_PATH", result.stderr)
            for target in ("relative.db", str(Path("prisma/dev.db").resolve())):
                result = subprocess.run(["infra/scripts/scratch-db.py", target], capture_output=True)
                self.assertNotEqual(result.returncode, 0)
            env = dict(os.environ, TMPDIR=directory, RUNNER_TEMP=directory)
            subprocess.run(["make", "-n", "db-fresh", "check-api", "e2e-run", f"DB_PATH={path}"],
                           env=env, check=True, stdout=subprocess.DEVNULL)
            self.assertEqual(list(Path(directory).iterdir()), [])
            db = sqlite3.connect(path)
            db.execute("CREATE TABLE Original (id INTEGER)")
            try:
                result = subprocess.run(["infra/scripts/scratch-db.py", path], capture_output=True)
                self.assertIn(b"Close all processes", result.stderr)
                db.execute("PRAGMA journal_mode=WAL")
            finally:
                db.close()
            sidecar = Path(f"{path}-wal")
            sidecar.write_bytes(b"preserve")
            result = subprocess.run(["make", "db-fresh", f"DB_PATH={path}"], capture_output=True)
            self.assertIn(b"Close and checkpoint", result.stderr)
            self.assertEqual(sidecar.read_bytes(), b"preserve")
            sidecar.unlink()
            for _ in range(2):
                subprocess.run(["make", "db-fresh", f"DB_PATH={path}"], check=True, stdout=subprocess.DEVNULL)
                self.assertFalse(sidecar.exists())
                self.assertFalse(Path(f"{path}-shm").exists())

    def test_infra_environment_failure(self):
        with tempfile.TemporaryDirectory() as directory:
            setup = Path(directory, "setup")
            setup.write_text("false\necho continued\n")
            for action in ("tf-output", "backup"):
                result = subprocess.run(["make", action, f"INFRA_ENV={setup}"], capture_output=True)
                self.assertNotEqual(result.returncode, 0)
                self.assertNotIn(b"continued", result.stdout)


if __name__ == "__main__":
    unittest.main()
