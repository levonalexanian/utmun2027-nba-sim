import ipaddress
import os
from pathlib import Path
import re
import sqlite3
import subprocess
import sys
import tempfile
from urllib.parse import urlsplit


def loopback(host):
    if host == "localhost":
        return True
    try:
        return ipaddress.ip_address(host).is_loopback
    except ValueError:
        return False


def download(directory, url, token):
    origin = urlsplit(url)
    port = origin.port
    if (
        (origin.scheme != "https" and
         (origin.scheme != "http" or not loopback(origin.hostname)))
        or not origin.hostname or origin.username is not None or origin.password is not None
        or origin.query or origin.fragment
        or any(character.isspace() for character in url)
    ):
        raise SystemExit("APP_URL requires HTTPS for remote downloads. HTTP is allowed on loopback.")
    if not re.fullmatch(r"[A-Za-z0-9._~-]+", token):
        raise SystemExit("ADMIN_TOKEN must be a nonempty URL-safe bearer token.")
    os.umask(0o077)
    directory.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=directory) as stage:
        candidate = Path(stage, "dump.db")
        args = ["curl", "-q", "--globoff", "--proto", "=http,https",
                "--fail", "--silent", "--show-error", "--max-time", "120"]
        if origin.scheme == "http":
            args += ["--noproxy", "*"]
            if origin.hostname == "localhost":
                args += ["--resolve", f"localhost:{port or 80}:127.0.0.1"]
        args += ["--header", "@-", "--dump-header", "-", "--write-out", "%{http_code}",
                 "--output", candidate, url.rstrip("/") + "/api/admin/dump"]
        result = subprocess.run(args, input=f"Authorization: Bearer {token}\n", capture_output=True, text=True)
        headers, code = result.stdout[:-3], result.stdout[-3:]
        if result.returncode or code != "200":
            raise SystemExit(f"Admin dump failed (HTTP {code or 'unavailable'}).")
        with candidate.open("rb") as stream:
            if stream.read(16) != b"SQLite format 3\0":
                raise SystemExit("Admin dump response is not a SQLite database.")
        with sqlite3.connect(candidate.as_uri() + "?mode=ro&immutable=1", uri=True) as database:
            if database.execute("PRAGMA quick_check").fetchall() != [("ok",)]:
                raise SystemExit("Admin dump failed SQLite quick_check.")
        filename = re.search(r'(?im)^content-disposition: attachment; filename="?([\w.-]+\.db)"?\r?$', headers)
        if not filename:
            raise SystemExit("Admin dump did not return a valid SQLite filename.")
        target = directory / filename[1]
        os.link(candidate, target)
    print(f"Saved {target}")


if __name__ == "__main__":
    try:
        download(Path(sys.argv[1]).resolve(), os.environ["APP_URL"], os.environ["ADMIN_TOKEN"])
    except (OSError, ValueError, sqlite3.Error) as error:
        raise SystemExit(str(error)) from None
