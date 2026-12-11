import hashlib
import io
import os
from pathlib import Path
import re
import shutil
import sqlite3
import stat
import sys
import tarfile
import tempfile


UNDO_NAME = re.compile(r"[a-f0-9]{32}\.db")


def connect(path, writable=False):
    mode = "rw" if writable else "ro&immutable=1"
    return sqlite3.connect(path.resolve().as_uri() + "?mode=" + mode, uri=True)


def verify(path):
    with connect(path) as db:
        if db.execute("PRAGMA quick_check").fetchall() != [("ok",)]:
            raise ValueError("SQLite quick_check failed: " + str(path))


def sha256(path):
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def fingerprint(path):
    with connect(path) as db:
        digest = hashlib.sha256()
        for statement in db.iterdump():
            digest.update(statement.encode())
            digest.update(b"\n")
        print(digest.hexdigest())


def references(db):
    if not db.execute("SELECT 1 FROM sqlite_master WHERE type='table' AND name='LeagueTransaction'").fetchone():
        return set()
    if "snapshotFile" not in {column[1] for column in db.execute("PRAGMA table_info(LeagueTransaction)")}:
        return set()
    return {row[0] for row in db.execute("SELECT DISTINCT snapshotFile FROM LeagueTransaction WHERE snapshotFile IS NOT NULL")}


def prune_references(path, available):
    with connect(path, writable=True) as db:
        unavailable = references(db) - available
        if unavailable:
            db.execute("PRAGMA journal_mode=DELETE")
            db.executemany("UPDATE LeagueTransaction SET snapshotFile=NULL WHERE snapshotFile=?",
                           ((name,) for name in unavailable))


def collect(path, sources, target):
    with connect(path) as db:
        names = references(db)
    collected = set()
    for name in sorted(names):
        if not isinstance(name, str) or not UNDO_NAME.fullmatch(name):
            continue
        for directory in sources:
            try:
                parent = os.open(directory, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
            except FileNotFoundError:
                continue
            try:
                descriptor = os.open(name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=parent)
            except FileNotFoundError:
                continue
            finally:
                os.close(parent)
            with os.fdopen(descriptor, "rb") as source:
                if not stat.S_ISREG(os.fstat(source.fileno()).st_mode):
                    continue
                with (target / name).open("xb") as destination:
                    shutil.copyfileobj(source, destination)
            verify(target / name)
            collected.add(name)
            break
    return collected


def pack(path, archive, sources):
    with tempfile.TemporaryDirectory() as scratch:
        target = Path(scratch)
        names = collect(path, sources, target)
        prune_references(path, names)
        if not names:
            return
        with tarfile.open(archive, "w:gz") as bundle:
            digest = sha256(path).encode()
            entry = tarfile.TarInfo("database.sha256")
            entry.size = len(digest)
            bundle.addfile(entry, io.BytesIO(digest))
            for name in sorted(names):
                bundle.add(target / name, arcname=name, recursive=False)


def unpack(path, archive, target):
    with connect(path) as db:
        expected = references(db)
    collected = set()
    with tarfile.open(archive, "r:gz") as bundle:
        items = iter(bundle)
        first = next(items, None)
        if (first is None or first.name != "database.sha256" or not first.isfile()
                or first.size != 64 or bundle.extractfile(first).read() != sha256(path).encode()):
            raise ValueError("Undo archive digest does not match the database")
        for item in items:
            if not item.isfile() or not UNDO_NAME.fullmatch(item.name) or item.name not in expected:
                raise ValueError("Unexpected entry in the Undo archive")
            with bundle.extractfile(item) as source, (target / item.name).open("xb") as destination:
                shutil.copyfileobj(source, destination)
            verify(target / item.name)
            collected.add(item.name)
    return collected


def main(args):
    action, path, *rest = args
    path = Path(path)
    if action == "verify":
        verify(path)
    elif action == "fingerprint":
        fingerprint(path)
    elif action == "pack":
        archive, *sources = map(Path, rest)
        pack(path, archive, sources)
    elif action == "install":
        target, archive, *sources = map(Path, rest)
        names = unpack(path, archive, target) if archive.is_file() else collect(path, sources, target)
        prune_references(path, names)
    else:
        raise ValueError("Unknown checkpoint command")


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except (OSError, ValueError, sqlite3.Error, tarfile.TarError) as error:
        raise SystemExit(str(error)) from None
