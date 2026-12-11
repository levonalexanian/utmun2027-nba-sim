import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import time
import urllib.error
import urllib.request


root = Path(os.environ["SIM_ROOT"])
store = root / "data"
live = store / "live"
run = root / "run"


def active(unit):
    path = run / (unit + ".pid")
    if not path.is_file():
        return False
    try:
        status = Path("/proc", path.read_text(), "stat").read_text().rsplit(")", 1)[1]
    except FileNotFoundError:
        return False
    return status.split()[0] != "Z"


def stop(unit):
    path = run / (unit + ".pid")
    if active(unit):
        os.kill(int(path.read_text()), signal.SIGTERM)
        for _ in range(100):
            if not active(unit):
                break
            time.sleep(0.05)
        else:
            os.kill(int(path.read_text()), signal.SIGKILL)
    path.unlink(missing_ok=True)
    if unit == "nba-tunnel.service":
        (run / "tunnel").unlink(missing_ok=True)
        (run / "tunnel-pending").unlink(missing_ok=True)


def check_trial_auth():
    if not (live / "credentials/admin-token.pending").is_file():
        return True
    token = (root / "params/admin-token").read_text()
    request = urllib.request.Request(
        f"http://127.0.0.1:{os.environ['SIM_PORT']}/api/admin/popularity",
        data=b'{"value":99,"reason":"Fixture write during connector startup"}',
        headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=2):
            print("The production credential admitted a write before commit.", file=sys.stderr)
            return False
    except urllib.error.HTTPError as error:
        if error.code != 401:
            raise
    with (run / "blocked-trial-writes").open("a") as log:
        log.write("unauthorized\n")
    return True


def start(unit):
    if unit == "nba-tunnel.service":
        if (store / "deploying").exists() or (live / "isolated").exists():
            return False
        if (run / "fail-all").exists() or (live / "release/fail-tunnel").exists():
            return False
        if (live / "release/delay-ready").exists():
            (run / "tunnel-pending").touch()
        (run / "tunnel").touch()
        return check_trial_auth()
    if active(unit) or unit.endswith(".timer"):
        return True
    env = os.environ.copy()
    if unit == "nba-replica.service":
        (run / "control.sock").unlink(missing_ok=True)
        command = [live / "release/litestream", "replicate", "-config", live / "litestream.yml"]
    elif unit == "nba-app.service":
        env.update(
            BIND_ADDRESS="127.0.0.1",
            PORT=env["SIM_PORT"],
            APP_ENV="production",
            REQUEST_LOG="0",
            DB_PATH=str(live / "db/nba.db"),
            STATIC_DIR=str(live / "release/static"),
            MIGRATIONS_DIR=str(live / "release/migrations"),
            SNAPSHOT_DIR=str(live / "undo"),
            CREDENTIALS_DIRECTORY=str(root / "run/app-credentials"),
        )
        credentials = Path(env["CREDENTIALS_DIRECTORY"])
        credentials.mkdir(exist_ok=True)
        token = credentials / "admin-token"
        token.write_bytes((live / "credentials/admin-token").read_bytes())
        if os.getuid() == 0:
            uid, gid = int(os.environ["SIM_UID"]), int(os.environ["SIM_GID"])
            os.chown(credentials, uid, gid)
            os.chown(token, uid, gid)
        credentials.chmod(0o700)
        token.chmod(0o600)
        command = [live / "release/nba-sim"]
    else:
        return False
    if os.getuid() == 0:
        command[:0] = ["setpriv", "--reuid", os.environ["SIM_UID"], "--regid", os.environ["SIM_GID"], "--clear-groups"]
    with (run / (unit + ".log")).open("ab") as log:
        process = subprocess.Popen(command, env=env, stdout=log, stderr=log, start_new_session=True)
    (run / (unit + ".pid")).write_text(str(process.pid))
    return True


def systemctl(args):
    verb, *units = args
    if verb in {"enable", "daemon-reload"}:
        return True
    if verb == "is-active":
        return (run / "tunnel").is_file() if units[-1] == "nba-tunnel.service" else active(units[-1])
    if verb == "stop":
        for unit in units:
            stop(unit)
        return True
    if verb == "restart":
        for unit in units:
            stop(unit)
    if verb in {"start", "restart"}:
        return all(start(unit) for unit in units)
    return False


def aws(args):
    if args[:2] == ["ssm", "get-parameter"]:
        param = args[args.index("--name") + 1].rsplit("/", 1)[1]
        print(json.dumps((root / "params" / param).read_text()))
        return True
    if args[:2] == ["cloudwatch", "put-metric-data"]:
        with (run / "metrics").open("a") as log:
            log.write(args[args.index("--metric-name") + 1] + "\n")
        return not (run / "fail-metric").is_file()
    if args[:2] == ["s3", "cp"]:
        command = [os.environ["SIM_AWS"], "--endpoint-url", os.environ["SIM_ENDPOINT"], *args]
        return subprocess.run(command).returncode == 0
    return False


def main():
    command = Path(sys.argv[0]).name
    args = sys.argv[1:]
    if command == "systemctl":
        return systemctl(args)
    if command == "aws":
        return aws(args[4:])
    if command == "lsblk":
        print("259:2" if "MAJ:MIN" in args else str(root / "device") + " vol123")
    elif command == "blkid":
        print("ext4" if "TYPE" in args else "simulated-uuid")
    elif command == "findmnt":
        print("simulated-uuid 259:3" if (run / "wrong-mount").exists() else "simulated-uuid 259:2")
    elif command == "mountpoint":
        return not (run / "unmounted").exists()
    elif command == "wipefs":
        print("Simulated signature read failure", file=sys.stderr)
        return False
    elif command == "mkfs.ext4":
        (run / "formatted").touch()
        return False
    elif command == "curl":
        if args[-1].endswith(":20241/ready"):
            ready = (run / "tunnel").is_file() and not (run / "tunnel-pending").exists()
            print("200" if ready else "503", end="")
            return True
        os.execv(os.environ["SIM_CURL"], [os.environ["SIM_CURL"], *args])
    elif command == "journalctl":
        for log in run.glob("*.service.log"):
            print(log.read_text()[-4000:], file=sys.stderr)
    elif command == "rpm":
        pass
    else:
        return False
    return True


if __name__ == "__main__":
    sys.exit(0 if main() else 1)
