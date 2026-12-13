#!/usr/bin/env python3
from contextlib import closing
import fcntl
import os
from pathlib import Path
import shutil
import sqlite3
import subprocess
import sys
import tempfile


def inspect(path):
    if path.is_symlink() or (path.exists() and (not path.is_file() or path.stat().st_nlink != 1)):
        raise SystemExit(f"Expected a regular scratch database at {path}.")
    if any(os.path.lexists(f"{path}{suffix}") for suffix in ("-wal", "-shm", "-journal")):
        raise SystemExit(f"Close and checkpoint {path} before rebuilding it.")


def ensure_closed(path):
    if path.exists():
        if not shutil.which("fuser"):
            raise SystemExit("Install psmisc to check for open database files.")
        result = subprocess.run(["fuser", path], capture_output=True, check=False)
        if result.returncode != 1 or result.stderr:
            raise SystemExit(f"Close all processes using {path} before rebuilding it.")


def rebuild(path, stage_dir):
    inspect(path)
    ensure_closed(path)
    with tempfile.TemporaryDirectory(prefix=".nba-db-", dir=stage_dir) as stage:
        candidate = Path(stage, "league.db")
        for targets in (["db-migrate"], ["db-seed"], ["db-status", "seed-check"]):
            subprocess.run(["make", *targets, f"DB_PATH={candidate}"], check=True)
        inspect(candidate)
        inspect(path)
        ensure_closed(path)
        if path.is_file() and path.stat().st_size:
            original = path.stat()
            with closing(sqlite3.connect(path.as_uri() + "?mode=rw", uri=True, timeout=0)) as existing:
                existing.execute("BEGIN EXCLUSIVE")
            inspect(path)
            ensure_closed(path)
            if not os.path.samestat(original, path.stat()):
                raise SystemExit("Scratch database changed during rebuild.")
        os.replace(candidate, path)


def main():
    root = Path(__file__).resolve().parents[2]
    if any(char in sys.argv[1] for char in "?#%\r\n"):
        raise SystemExit("Invalid scratch database path.")
    result = subprocess.run(
        ["bash", "-ec", 'source backend/scripts/scratch-db.sh; validate_scratch_db "$1"', "bash", sys.argv[1]],
        cwd=root, check=True, stdout=subprocess.PIPE, text=True,
    )
    path = Path(result.stdout.rstrip("\n"))
    descriptor = os.open(f"{path}.lock", os.O_CREAT | os.O_NOFOLLOW | os.O_RDWR | os.O_NONBLOCK, 0o600)
    with os.fdopen(descriptor, "rb") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        rebuild(path, path.parent)


if __name__ == "__main__":
    try:
        main()
    except (OSError, sqlite3.Error, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error)) from None
