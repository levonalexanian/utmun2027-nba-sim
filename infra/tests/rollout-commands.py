import json
import os
from pathlib import Path
import shlex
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
    journal = store / "rollout"
    if not journal.is_file():
        return True
    _, candidate, deployment, _, _ = journal.read_text().splitlines()
    if live.resolve() != Path(candidate).resolve() or (store / "completed" / deployment).exists():
        return True
    if not (live / "credentials/admin-token.pending").is_file() or active("nba-app.service"):
        return False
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
    except urllib.error.URLError as error:
        if not isinstance(error.reason, ConnectionRefusedError):
            raise
    with (run / "blocked-trial-writes").open("a") as log:
        log.write(live.resolve().name + "\n")
    return True


def directives(unit, key):
    lines = (root / "units" / unit).read_text().splitlines()
    return [line.split("=", 1)[1].replace("/var/lib/nba-sim", str(store))
            .replace("/run/nba-sim-tunnel-permit", str(run / "permit"))
            .replace("/run/lock/nba-sim", str(run / "lock"))
            for line in lines if line.startswith(key + "=")]


def start(unit):
    if unit == "nba-tunnel.service":
        if (store / "deploying").exists() or (live / "isolated").exists():
            return False
        condition, = directives(unit, "ExecCondition")
        if subprocess.run(shlex.split(condition.removeprefix("+"))).returncode:
            return False
        with (run / "connector").open("a") as log:
            log.write(live.resolve().name + " start\n")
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
        env.update(line.split("=", 1) for line in directives(unit, "Environment"))
        if env["PORT"] != "8080" or env["TRUST_CLOUDFLARE"] != "1":
            return False
        preflight, = directives(unit, "ExecStartPre")
        if subprocess.run(shlex.split(preflight)).returncode:
            return False
        env["PORT"] = env["SIM_PORT"]
        env["CREDENTIALS_DIRECTORY"] = str(root / "run/app-credentials")
        credentials = Path(env["CREDENTIALS_DIRECTORY"])
        credentials.mkdir(exist_ok=True)
        token = credentials / "admin-token"
        credential, = directives(unit, "LoadCredential")
        key, source = credential.split(":")
        if key != token.name:
            return False
        token.write_bytes(Path(source).read_bytes())
        if os.getuid() == 0:
            uid, gid = int(os.environ["SIM_UID"]), int(os.environ["SIM_GID"])
            os.chown(credentials, uid, gid)
            os.chown(token, uid, gid)
        credentials.chmod(0o700)
        token.chmod(0o600)
        command = shlex.split(directives(unit, "ExecStart")[0])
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
        if param not in ("admin-token", "tunnel-token") or args[2:] != [
            "--name", f"/nba-sim/test/{param}", "--with-decryption", "--query", "Parameter.Value", "--output", "json",
        ]:
            return False
        print(json.dumps((root / "params" / param).read_text()))
        return True
    if args[:2] == ["cloudwatch", "put-metric-data"]:
        if args[2:4] != ["--namespace", "nba-sim/test"] or args[-2:] != ["--value", "1"]:
            return False
        with (run / "metrics").open("a") as log:
            log.write(args[args.index("--metric-name") + 1] + "\n")
        return not (run / "fail-metric").is_file()
    if args[:2] == ["s3api", "put-object"] and (run / "fail-storage").exists():
        return False
    if args[:2] == ["s3", "cp"] or args[0] == "s3api":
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
        if "-p" in args:
            (run / "probed").touch()
            sys.exit(2 if (run / "blank").exists() else 1)
        print("ext4" if "TYPE" in args else "simulated-uuid")
    elif command == "findmnt":
        print("simulated-uuid 259:3" if (run / "wrong-mount").exists() else "simulated-uuid 259:2")
    elif command == "mountpoint":
        return not (run / "unmounted").exists()
    elif command == "wipefs":
        if (run / "retained").exists():
            print("ext4")
            return True
        if (run / "blank").exists() or (run / "probe-error").exists():
            return True
        print("Simulated signature read failure", file=sys.stderr)
        return False
    elif command == "mkfs.ext4":
        (run / "formatted").touch()
        return (run / "blank").exists()
    elif command == "mount":
        if args != [str(store)]:
            return False
        (run / "unmounted").unlink()
    elif command in {"dnf", "resize2fs"}:
        return False
    elif command == "curl":
        if args[-1].endswith(":20241/ready"):
            ready = (run / "tunnel").is_file() and not (run / "tunnel-pending").exists()
            with (run / "connector").open("a") as log:
                log.write(live.resolve().name + (" 200\n" if ready else " 503\n"))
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
