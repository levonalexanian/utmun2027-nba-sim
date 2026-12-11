import ipaddress
import os
from pathlib import Path
import subprocess
from urllib.parse import urlsplit


def loopback(host):
    if host == "localhost":
        return True
    try:
        return ipaddress.ip_address(host).is_loopback
    except ValueError:
        return False


def main():
    app_url = os.environ["APP_URL"]
    try:
        url = urlsplit(app_url)
        port = url.port
    except ValueError as error:
        raise SystemExit(f"Invalid APP_URL: {error}") from None
    if not url.hostname or url.username is not None or url.query or url.fragment:
        raise SystemExit("APP_URL must be a base URL without credentials, a query, or a fragment.")
    if url.scheme != "https" and not (url.scheme == "http" and loopback(url.hostname)):
        raise SystemExit("APP_URL requires HTTPS for remote downloads. HTTP is allowed on loopback.")

    directory = Path(os.environ["DUMP_DIR"])
    directory.mkdir(parents=True, exist_ok=True)
    args = ["curl", "-q", "--globoff", "--proto", "=http,https", "-fsS", "-OJ", "-H", "@-"]
    if url.scheme == "http":
        args += ["--noproxy", "*"]
        if url.hostname == "localhost":
            args += ["--resolve", f"localhost:{port or 80}:127.0.0.1"]
    args += [f"{app_url.rstrip('/')}/api/admin/dump"]
    header = f"Authorization: Bearer {os.environ['ADMIN_TOKEN']}\n"
    result = subprocess.run(args, cwd=directory, input=header, text=True)
    raise SystemExit(result.returncode)


if __name__ == "__main__":
    main()
