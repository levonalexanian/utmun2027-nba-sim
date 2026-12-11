import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import sqlite3
import subprocess
import sys
import tempfile
import time
import urllib.request


def command(*args, payload=None):
    return subprocess.run(args, input=payload, text=True, stdout=subprocess.PIPE, check=True).stdout


def aws(*args, payload=None):
    return command("aws", "--no-cli-pager", "--region", os.environ["TF_VAR_aws_region"],
                   *args, payload=payload).strip()


def terraform_outputs():
    outputs = json.loads(command("terraform", "-chdir=infra/terraform", "output", "-json"))
    return {key: item["value"] for key, item in outputs.items()}


def verify_account():
    actual = aws("sts", "get-caller-identity", "--query", "Account", "--output", "text")
    if actual != os.environ["TF_VAR_aws_account_id"]:
        raise SystemExit("The active AWS account does not match TF_VAR_aws_account_id.")


def set_secrets(tunnel):
    project = os.getenv("TF_VAR_project_name", "nba-sim")
    environment = os.getenv("TF_VAR_environment", "prod")
    account = os.environ["TF_VAR_cloudflare_account_id"]
    endpoint = f"https://api.cloudflare.com/client/v4/accounts/{account}/cfd_tunnel/{tunnel}/token"
    request = urllib.request.Request(endpoint, headers={
        "Authorization": "Bearer " + os.environ["CLOUDFLARE_API_TOKEN"],
    })
    admin_token = Path(os.environ["ADMIN_TOKEN_FILE"]).read_text().strip()
    if not re.fullmatch(r"[A-Za-z0-9._~-]{32,}", admin_token):
        raise SystemExit("Use an admin token of at least 32 URL-safe characters.")
    with urllib.request.urlopen(request, timeout=20) as response:
        tunnel_token = json.load(response)["result"]
    for key, value in (("admin-token", admin_token), ("tunnel-token", tunnel_token)):
        payload = json.dumps({"Name": f"/{project}/{environment}/{key}", "Value": value,
                              "Type": "SecureString", "Overwrite": True})
        aws("ssm", "put-parameter", "--cli-input-json", "file:///dev/stdin", payload=payload)
        print(f"Stored {key} in Parameter Store.")


def run_on_host(instance, script):
    parameters = json.dumps({"commands": [script], "executionTimeout": ["900"]})
    run_id = aws("ssm", "send-command", "--instance-ids", instance,
                 "--document-name", "AWS-RunShellScript", "--timeout-seconds", "180",
                 "--parameters", parameters, "--query", "Command.CommandId", "--output", "text")
    print(f"SSM command {run_id}", flush=True)
    args = ("ssm", "get-command-invocation", "--command-id", run_id, "--instance-id", instance, "--output", "json")
    deadline = time.monotonic() + 1100
    pending = {"Pending", "InProgress", "Delayed", "Cancelling"}
    while time.monotonic() < deadline:
        invocation = subprocess.run(
            ("aws", "--no-cli-pager", "--region", os.environ["TF_VAR_aws_region"], *args),
            capture_output=True, text=True,
        )
        if invocation.returncode == 0:
            result = json.loads(invocation.stdout)
            if result["Status"] not in pending:
                print(result["StandardOutputContent"], end="")
                print(result["StandardErrorContent"], end="", file=sys.stderr)
                if result["Status"] != "Success":
                    raise SystemExit(f"SSM command ended with {result['Status']}.")
                return
        elif "InvocationDoesNotExist" not in invocation.stderr:
            raise SystemExit(invocation.stderr)
        time.sleep(5)
    raise SystemExit(f"Local wait timed out. Query SSM command {run_id} before retrying.")


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def valid_database(path):
    path = path.resolve()
    for suffix in ("-wal", "-journal"):
        sidecar = path.with_name(path.name + suffix)
        if sidecar.is_file() and sidecar.stat().st_size:
            raise SystemExit(f"{path} has pending SQLite data in {sidecar.name}. Use a standalone backup.")
    with sqlite3.connect(path.as_uri() + "?mode=ro&immutable=1", uri=True) as db:
        if db.execute("PRAGMA quick_check;").fetchall() != [("ok",)]:
            raise SystemExit(f"SQLite quick_check failed for {path}.")
        if not db.execute("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'Team';").fetchone():
            raise SystemExit(f"The database at {path} has no Team table.")


def deploy(outputs, bundle):
    options = [("init", os.getenv("INIT_DB") == "1"), ("snapshot", os.getenv("RESTORE_DB")),
               ("replica", os.getenv("RESTORE_REPLICA"))]
    selected = [(mode, value) for mode, value in options if value]
    if len(selected) > 1:
        raise SystemExit("Choose only one of INIT_DB, RESTORE_DB, and RESTORE_REPLICA.")
    mode, source = selected[0] if selected else ("keep", "")
    source = "" if mode == "init" else source
    if mode == "replica" and not re.fullmatch(r"[a-f0-9-]{36}", source):
        raise SystemExit("RESTORE_REPLICA must be a replica epoch UUID.")
    bundle_digest = digest(bundle)
    bucket = outputs["backup_bucket"]
    if mode == "snapshot":
        path = Path(source)
        valid_database(path)
        source = "releases/restore-" + digest(path) + ".db"
        aws("s3", "cp", "--only-show-errors", str(path), f"s3://{bucket}/{source}")
    aws("s3", "cp", "--only-show-errors", str(bundle), f"s3://{bucket}/releases/{bundle_digest}.tgz")
    script = f"""#!/bin/bash
set -euo pipefail
set -a
source /etc/nba-sim/host.env
set +a
export AWS_PAGER=
release=/opt/nba-sim/releases/{bundle_digest}
if [[ ! -d $release ]]; then
    work=$(mktemp -d /opt/nba-sim/releases/.stage-XXXXXXXX)
    trap 'rm -rf -- "$work"' EXIT
    aws s3 cp --only-show-errors "s3://$BACKUP_BUCKET/releases/{bundle_digest}.tgz" "$work/bundle"
    printf '%s  %s\\n' {bundle_digest} "$work/bundle" | sha256sum -c
    mkdir "$work/release"
    tar --no-same-owner -xzf "$work/bundle" -C "$work/release"
    chmod 0755 "$work/release"
    mv -T "$work/release" "$release" || test -d "$release"
fi
bash "$release/host/ops.sh" deploy "$release" {shlex.quote(mode)} {shlex.quote(source)}
"""
    run_on_host(outputs["instance_id"], script)


def restore(output, key, bucket):
    if key == "latest":
        candidates = json.loads(aws(
            "s3api", "list-objects-v2", "--bucket", bucket, "--prefix", "snapshots/",
            "--query", "Contents[?ends_with(Key, '.db')].[LastModified, Key]", "--output", "json",
        ))
        if not candidates:
            raise SystemExit("No SQLite snapshots found.")
        _, key = max(candidates)
    if not re.fullmatch(r"snapshots/[A-Za-z0-9_.-]+\.db", key):
        raise SystemExit("BACKUP must be latest or a complete snapshots/...db key.")
    if output.exists():
        raise SystemExit(f"Restore output already exists at {output}.")
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as staging:
        candidate = Path(staging) / "restored.db"
        aws("s3", "cp", "--only-show-errors", f"s3://{bucket}/{key}", str(candidate))
        candidate.chmod(0o600)
        valid_database(candidate)
        os.link(candidate, output)
    print(f"Verified {key} and restored it to {output}.")


def main():
    os.environ.setdefault("TF_VAR_aws_region", "us-west-2")
    verify_account()
    outputs = terraform_outputs()
    match sys.argv[1:]:
        case ["secrets"]:
            set_secrets(outputs["tunnel_id"])
        case ["deploy", bundle]:
            deploy(outputs, Path(bundle))
        case ["backup"]:
            run_on_host(outputs["instance_id"], "systemctl start nba-backup.service && journalctl -u nba-backup.service -n 8 --no-pager")
        case ["restore", key, output]:
            restore(Path(output), key, outputs["backup_bucket"])
        case _:
            raise SystemExit("Expected secrets, deploy BUNDLE, backup, or restore BACKUP OUT.")


if __name__ == "__main__":
    main()
