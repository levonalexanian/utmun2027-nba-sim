from pathlib import Path
import re
import sys


def main():
    failed = False
    for filename in sys.argv[1:]:
        path = Path(filename)
        if path.is_symlink() or not path.is_file():
            continue
        data = path.read_bytes()
        if not data or b"\0" in data:
            continue
        if b"\r" in data:
            print(f"File {filename!r} has non-LF line endings.")
            failed = True
        if re.search(rb"[ \t](?=\r?$)", data, re.MULTILINE):
            print(f"File {filename!r} has trailing whitespace.")
            failed = True
        if data.endswith(b"\n\n"):
            print(f"File {filename!r} has more than one final newline.")
            failed = True
        elif not data.endswith(b"\n"):
            print(f"File {filename!r} is missing its final newline.")
            failed = True
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
