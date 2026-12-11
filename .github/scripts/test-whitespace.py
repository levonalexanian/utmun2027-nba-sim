from pathlib import Path
import subprocess
import sys
import tempfile


checker = Path(__file__).with_name("check-whitespace.py").resolve()
with tempfile.TemporaryDirectory() as scratch:
    cases = {
        "empty": (b"", None),
        "binary": (b"late NUL \n" * 12_000 + b"\0\x04", None),
        "clean": (b"line\n", None),
        "missing": (b"line", "missing its final newline"),
        "extra": (b"line\n\n", "more than one final newline"),
        "blank": (b"line \nnext\n", "trailing whitespace"),
    }
    for name, (data, issue) in cases.items():
        path = Path(scratch, name)
        path.write_bytes(data)
        result = subprocess.run([sys.executable, checker, path], capture_output=True, text=True)
        assert result.returncode == int(issue is not None), result
        assert issue is None or issue in result.stdout, result
