from contextlib import closing
import json
import os
from pathlib import Path
import signal
import socket
import subprocess
import tempfile
import time
from urllib.request import urlopen


def reserve_port():
    sock = socket.socket()
    sock.bind(("127.0.0.1", 0))
    return sock


def check_status(server, port):
    for _ in range(120):
        if server.poll() is not None:
            raise RuntimeError("make dev exited before the API was ready")
        try:
            with urlopen(f"http://127.0.0.1:{port}/api/status", timeout=2) as response:
                league = json.load(response)
        except OSError:
            time.sleep(0.5)
            continue
        if league["seasonYear"] != 2026 or league["phase"] != "EXPANSION_DRAFT":
            raise RuntimeError("Unexpected opening league")
        return
    raise TimeoutError("Vite did not proxy the API")


with tempfile.TemporaryDirectory() as scratch:
    root = Path(scratch)
    database = root / "league.db"
    subprocess.run(["make", "db-migrate", "db-seed", f"DB_PATH={database}"], check=True)
    with closing(reserve_port()) as api, closing(reserve_port()) as web:
        ports = [sock.getsockname()[1] for sock in (api, web)]
    env = dict(os.environ, PORT=str(ports[0]), DEV_PORT=str(ports[1]), DB_PATH=str(database), DEV_HOST="127.0.0.1")
    server = subprocess.Popen(["make", "dev"], env=env, start_new_session=True)
    try:
        check_status(server, ports[1])
    finally:
        if server.poll() is None:
            os.killpg(server.pid, signal.SIGINT)
        server.wait(timeout=15)
    for port in ports:
        with socket.socket() as sock:
            sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            sock.bind(("127.0.0.1", port))
