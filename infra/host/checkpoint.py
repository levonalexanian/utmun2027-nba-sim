from contextlib import closing, ExitStack
import fcntl
import hashlib
import io
import os
from pathlib import Path
import re
import shutil
import sqlite3
import stat
import struct
import sys
import tarfile
import tempfile


UNDO_NAME = re.compile(r"[a-f0-9]{32}\.db")


def connect(path, writable=False):
    mode = "rw" if writable else "ro&immutable=1"
    return sqlite3.connect(path.resolve().as_uri() + "?mode=" + mode, uri=True)


def publish(candidate, output, archive=None):
    directory = os.open(output.parent, os.O_DIRECTORY | os.O_RDONLY)
    try:
        fcntl.flock(directory, fcntl.LOCK_EX)
        for suffix in ("", "-wal", "-shm", "-journal", ".undo.tar.gz"):
            if os.path.lexists(str(output) + suffix):
                raise FileExistsError(f"Refusing to overwrite {output}{suffix}")
        companion = output.with_name(output.name + ".undo.tar.gz")
        candidate.chmod(0o600)
        if archive:
            archive.chmod(0o600)
            os.link(archive, companion)
        try:
            os.link(candidate, output)
        except OSError:
            if archive:
                companion.unlink()
            raise
    finally:
        os.close(directory)


def verify(path):
    if not path.is_file() or not path.stat().st_size:
        raise ValueError("Missing or empty SQLite file: " + str(path))
    with closing(connect(path)) as db:
        if db.execute("PRAGMA quick_check").fetchall() != [("ok",)]:
            raise ValueError("SQLite quick_check failed: " + str(path))
        if not db.execute("SELECT 1 FROM sqlite_master WHERE type='table' AND name='Team'").fetchone():
            raise ValueError("No Team table in " + str(path))
        if db.execute("PRAGMA foreign_key_check").fetchone():
            raise ValueError("SQLite foreign_key_check failed: " + str(path))


def sha256(path):
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def fingerprint(path):
    with closing(connect(path)) as db:
        digest = hashlib.sha256()
        tables = db.execute("SELECT name FROM sqlite_master WHERE type='table' ORDER BY name")
        for name in ["sqlite_master"] + [row[0] for row in tables]:
            quoted = '"' + name.replace('"', '""') + '"'
            columns = db.execute(f"PRAGMA table_info({quoted})").fetchall()
            order = ",".join(str(col[0] + 1) for col in columns if col[5]) or "rowid"
            for row in db.execute(f"SELECT * FROM {quoted} ORDER BY {order}"):
                for value in row:
                    if isinstance(value, bytes):
                        data = value
                    elif isinstance(value, float):
                        data = struct.pack(">d", value)
                    else:
                        data = str(value).encode()
                    digest.update(type(value).__name__.encode() + struct.pack(">Q", len(data)) + data)
                digest.update(b"\n")
        print(digest.hexdigest())


def references(db):
    if not db.execute("SELECT 1 FROM sqlite_master WHERE type='table' AND name='LeagueTransaction'").fetchone():
        return set()
    if "snapshotFile" not in {column[1] for column in db.execute("PRAGMA table_info(LeagueTransaction)")}:
        return set()
    return {row[0] for row in db.execute("SELECT DISTINCT snapshotFile FROM LeagueTransaction WHERE snapshotFile IS NOT NULL")}


def legacy(db):
    table = db.execute("SELECT sql FROM sqlite_master WHERE name='LeagueTransaction'").fetchone()
    return table and '"snapshotFile" IS NOT NULL' in table[0]


def prune_references(path, available, live=False):
    with closing(connect(path, writable=True)) as db, db:
        if legacy(db):
            if live:
                raise ValueError("League Office migration required for missing Undo files")
            return
        unavailable = references(db) - available
        if unavailable:
            if not live:
                db.execute("PRAGMA journal_mode=DELETE")
            db.executemany("UPDATE LeagueTransaction SET snapshotFile=NULL WHERE snapshotFile=?",
                           ((name,) for name in unavailable))


def collect(path, sources, target, keep=None):
    with closing(connect(path)) as db:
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
                info = os.fstat(descriptor)
                if not stat.S_ISREG(info.st_mode):
                    continue
                with (target / name).open("xb") as destination:
                    shutil.copyfileobj(source, destination)
                try:
                    verify(target / name)
                except (ValueError, sqlite3.DatabaseError) as error:
                    (target / name).unlink()
                    print(f"Skipping damaged Undo file {name}: {error}", file=sys.stderr)
                    continue
                if keep:
                    keep(name, source, info)
                    (target / name).unlink()
            collected.add(name)
            break
    return collected


def pack(path, archive, sources):
    verify(path)
    with tempfile.TemporaryDirectory() as scratch, ExitStack() as stack:
        files = {}

        def keep(name, source, info):
            handle = stack.enter_context(os.fdopen(os.dup(source.fileno()), "rb"))
            handle.seek(0)
            files[name] = (handle, info)

        names = collect(path, sources, Path(scratch), keep)
        prune_references(path, names)
        if not names:
            return
        with tarfile.open(archive, "w:gz") as bundle:
            digest = sha256(path).encode()
            entry = tarfile.TarInfo("database.sha256")
            entry.size = len(digest)
            bundle.addfile(entry, io.BytesIO(digest))
            with closing(connect(path)) as db:
                missing = references(db) - names
            if missing:
                data = "\n".join(sorted(missing)).encode()
                entry = tarfile.TarInfo("legacy.missing")
                entry.size = len(data)
                bundle.addfile(entry, io.BytesIO(data))
            for name, (source, info) in files.items():
                entry = tarfile.TarInfo(name)
                entry.size = info.st_size
                entry.mode = 0o600
                bundle.addfile(entry, source)
                current = os.fstat(source.fileno())
                if (info.st_size, info.st_mtime_ns) != (current.st_size, current.st_mtime_ns):
                    raise ValueError(f"Undo file changed during backup: {name}")


def unpack(path, archive, target):
    with closing(connect(path)) as db:
        expected = references(db)
        allow_missing = legacy(db)
    collected = set()
    missing = set()
    with tarfile.open(archive, "r:gz") as bundle:
        items = iter(bundle)
        first = next(items, None)
        if (first is None or first.name != "database.sha256" or not first.isfile()
                or first.size != 64 or bundle.extractfile(first).read() != sha256(path).encode()):
            raise ValueError("Undo archive digest does not match the database")
        for item in items:
            if not item.isfile():
                raise ValueError("Unexpected entry in the Undo archive")
            if item.name == "legacy.missing" and allow_missing and not missing and item.size <= 65536:
                missing = set(bundle.extractfile(item).read().decode().splitlines())
                continue
            if not UNDO_NAME.fullmatch(item.name) or item.name not in expected:
                raise ValueError("Unexpected entry in the Undo archive")
            with bundle.extractfile(item) as source, (target / item.name).open("xb") as destination:
                shutil.copyfileobj(source, destination)
            verify(target / item.name)
            collected.add(item.name)
    if expected - collected != missing:
        raise ValueError("Incomplete Undo archive")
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
    elif action == "prune":
        prune_references(path, {item.name for item in Path(rest[0]).iterdir() if item.is_file()}, live=True)
    elif action == "install":
        verify(path)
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
