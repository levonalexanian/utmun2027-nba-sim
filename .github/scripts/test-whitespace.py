from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


checker = Path(__file__).with_name("check-whitespace.py").resolve()


class Whitespace(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)

    def check(self, paths, *diagnostics):
        result = subprocess.run([sys.executable, checker, *paths], cwd=self.root, capture_output=True, text=True)
        self.assertEqual(result.returncode, int(bool(diagnostics)), result)
        self.assertEqual(result.stdout.splitlines(), list(diagnostics))
        self.assertEqual(result.stderr, "")

    def test_batch(self):
        files = {"empty": b"", "binary": b"late NUL \n" * 12_000 + b"\0\x04",
                 "space here": b"line \nnext\n", "extra": b"line\n\n", "clean": b"line\n"}
        for name, data in files.items():
            (self.root / name).write_bytes(data)
        self.check(files, "File 'space here' has trailing whitespace.",
                   "File 'extra' has more than one final newline.")

    def test_endings(self):
        for data, *issues in [
            (b"a\rb\n", "has non-LF line endings"),
            (b"line\r\n", "has non-LF line endings"),
            (b"line\t\n", "has trailing whitespace"),
            (b"line ", "has trailing whitespace", "is missing its final newline"),
        ]:
            with self.subTest(data=data):
                (self.root / "file").write_bytes(data)
                self.check(["file"], *(f"File 'file' {issue}." for issue in issues))

    def test_nonfiles(self):
        (self.root / "target").write_bytes(b"line")
        (self.root / "link").symlink_to("target")
        self.check([".", "link", "missing"])
        self.check(["target"], "File 'target' is missing its final newline.")


if __name__ == "__main__":
    unittest.main()
