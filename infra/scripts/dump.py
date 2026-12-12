import ipaddress
import os
from pathlib import Path
import re
import sqlite3
import subprocess
import sys
import tempfile
from urllib.parse import urlsplit


os.sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "host"))
import checkpoint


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
    token = token.strip(" \t\n\r\f")
    if not re.fullmatch(r"[!-~]+", token):
        raise SystemExit("ADMIN_TOKEN must be a nonempty printable ASCII bearer token.")
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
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
        checkpoint.verify(candidate)
        filename = re.search(r'(?im)^content-disposition: attachment; filename="?([\w.-]+\.db)"?\r?$', headers)
        if not filename:
            raise SystemExit("Admin dump did not return a valid SQLite filename.")
        target = directory / filename[1]
        checkpoint.publish(candidate, target)
    print(f"Saved {target}")


if __name__ == "__main__":
    try:
        download(Path(sys.argv[1]).resolve(), os.environ["APP_URL"], os.environ["ADMIN_TOKEN"])
    except (OSError, ValueError, sqlite3.Error) as error:
        raise SystemExit(str(error)) from None
