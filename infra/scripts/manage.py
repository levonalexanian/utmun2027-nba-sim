import argparse
import contextlib
from datetime import datetime, timezone
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import sqlite3
import subprocess
import tarfile
import tempfile
import time
import urllib.error
import urllib.request
import uuid


os.sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "host"))
import checkpoint


INFRA = Path(__file__).resolve().parents[1]
UUID = re.compile(r"[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}")
TRANSIENT_SSM = re.compile(
    r"\b(?:InvocationDoesNotExist|Throttling(?:Exception)?|RequestLimitExceeded|"
    r"TooManyRequestsException|ServiceUnavailable(?:Exception)?|InternalServerError|"
    r"InternalServerException|RequestTimeout(?:Exception)?)\b|"
    r"timed out|Could not connect to the endpoint URL|Connection (?:reset|closed)",
    re.IGNORECASE,
)


class AwsError(Exception):
    pass


def aws(*args, region=None, payload=None, timeout=75):
    region = region or os.environ["TF_VAR_aws_region"]
    try:
        with contextlib.ExitStack() as stack:
            stream = None
            if payload is not None:
                stream = stack.enter_context(tempfile.TemporaryFile(
                    mode="w+", dir=Path(os.environ["ADMIN_TOKEN_FILE"]).resolve().parent,
                ))
                stream.write(payload)
                stream.seek(0)
            result = subprocess.run(
                ["aws", "--no-cli-pager", "--cli-connect-timeout", "5", "--cli-read-timeout", "45",
                 "--region", region, *args],
                stdin=stream, text=True, capture_output=True, timeout=timeout,
            )
    except subprocess.TimeoutExpired:
        raise AwsError("AWS CLI request timed out.") from None
    if result.returncode:
        raise AwsError(result.stderr.strip() or f"AWS CLI exited with status {result.returncode}.")
    return result.stdout.strip()


def terraform_outputs():
    result = subprocess.run(
        ["terraform", "-chdir=infra/terraform", "output", "-json"],
        check=True, text=True, capture_output=True, timeout=30,
    )
    return {key: item["value"] for key, item in json.loads(result.stdout).items()}


def verify_account():
    actual = aws("sts", "get-caller-identity", "--query", "Account", "--output", "text")
    if actual != os.environ["TF_VAR_aws_account_id"]:
        raise SystemExit("The active AWS account does not match TF_VAR_aws_account_id.")


class RejectRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def set_secrets(outputs):
    account = outputs["cloudflare_account_id"]
    tunnel = outputs["tunnel_id"]
    endpoint = f"https://api.cloudflare.com/client/v4/accounts/{account}/cfd_tunnel/{tunnel}/token"
    request = urllib.request.Request(endpoint)
    request.add_unredirected_header("Authorization", "Bearer " + os.environ["CLOUDFLARE_API_TOKEN"])
    admin_token = Path(os.environ["ADMIN_TOKEN_FILE"]).read_text().strip()
    if not re.fullmatch(r"[A-Za-z0-9._~-]{32,}", admin_token):
        raise SystemExit("Use an admin token of at least 32 URL-safe characters.")
    try:
        with urllib.request.build_opener(RejectRedirect).open(request, timeout=20) as response:
            body = json.load(response)
    except urllib.error.HTTPError as error:
        raise SystemExit(f"Cloudflare rejected the connector token request (HTTP {error.code}).") from None
    except (urllib.error.URLError, ValueError):
        raise SystemExit("Cloudflare did not return a valid connector token response.") from None
    if not isinstance(body, dict):
        raise SystemExit("Invalid connector token response from Cloudflare.")
    tunnel_token = body.get("result")
    if body.get("success") is not True or not isinstance(tunnel_token, str) or not re.fullmatch(r"[!-~]+", tunnel_token):
        codes = [error["code"] for error in body.get("errors", []) or []
                 if isinstance(error, dict) and isinstance(error.get("code"), int)]
        raise SystemExit(f"Cloudflare did not return a valid connector token. Provider error codes: {codes}")
    for key, value in (("admin-token", admin_token), ("tunnel-token", tunnel_token)):
        payload = json.dumps({"Name": f"{outputs['secret_prefix']}/{key}", "Value": value,
                              "Type": "SecureString", "Overwrite": True})
        try:
            aws("ssm", "put-parameter", "--cli-input-json", "file:///dev/stdin",
                region=outputs["aws_region"], payload=payload)
        except AwsError:
            raise SystemExit(f"Parameter Store rejected writing {key}. Rerun configure-secrets successfully before deploying.") from None
        print(f"Stored {key} in Parameter Store.")


def run_on_host(outputs, script):
    instance, region = outputs["instance_id"], outputs["aws_region"]
    parameters = json.dumps({"commands": [script], "executionTimeout": ["900"]})
    run_id = aws("ssm", "send-command", "--instance-ids", instance,
                 "--document-name", "AWS-RunShellScript", "--timeout-seconds", "180",
                 "--parameters", parameters, "--query", "Command.CommandId", "--output", "text", region=region)
    print(f"SSM command {run_id} (use only for get-command-invocation)", flush=True)
    args = ("ssm", "get-command-invocation", "--command-id", run_id, "--instance-id", instance, "--output", "json")
    deadline = time.monotonic() + 1100
    pending = {"Pending", "InProgress", "Delayed", "Cancelling"}
    details = "invocation not yet visible"
    while (remaining := deadline - time.monotonic()) > 0:
        try:
            result = json.loads(aws(*args, region=region, timeout=min(20, remaining)))
        except AwsError as error:
            if not TRANSIENT_SSM.search(str(error)):
                raise SystemExit(f"Unable to query SSM command {run_id}: {error}") from None
        else:
            details = result.get("StatusDetails") or result["Status"]
            if result["Status"] not in pending:
                print(result.get("StandardOutputContent", ""), end="")
                print(result.get("StandardErrorContent", ""), end="", file=os.sys.stderr)
                if result["Status"] != "Success":
                    raise SystemExit(f"SSM command {run_id} ended with {details}.")
                return
        time.sleep(min(5, max(0, deadline - time.monotonic())))
    raise SystemExit(f"SSM command {run_id} may still be running ({details}). Query it before retrying.")


def check_alerts(outputs):
    alarms = outputs["recovery_alarms"]
    if not alarms:
        raise SystemExit("Set alert_email, apply Terraform and confirm the SNS subscription first.")
    region = outputs["aws_region"]
    start = datetime.now(timezone.utc).replace(second=0, microsecond=0).isoformat()
    run_on_host(outputs, "systemctl start nba-backup.service && systemctl start nba-replica-probe.service")
    pending = set(alarms)
    deadline = time.monotonic() + 900
    while time.monotonic() < deadline:
        for name in list(pending):
            metric = alarms[name]
            values = json.loads(aws(
                "cloudwatch", "get-metric-statistics", "--namespace", metric["namespace"],
                "--metric-name", metric["metric"], "--period", "60", "--statistics", "Sum",
                "--start-time", start, "--end-time", datetime.now(timezone.utc).isoformat(),
                "--output", "json", region=region,
            ))
            if any(point["Sum"] >= 1 for point in values["Datapoints"]):
                pending.remove(name)
        if not pending:
            response = json.loads(aws("cloudwatch", "describe-alarms", "--alarm-names", *alarms,
                                      "--output", "json", region=region))
            ok = {alarm["AlarmName"] for alarm in response["MetricAlarms"] if alarm["StateValue"] == "OK"}
            if ok == set(alarms):
                print("Nightly backup and replica metrics arrived and both alarms are OK.")
                return
        time.sleep(30)
    raise SystemExit("Recovery alarm verification timed out. Inspect CloudWatch metrics and alarm states.")


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def valid_database(path):
    checkpoint.verify(path)


def check_sidecars(path):
    for suffix in ("-wal", "-journal"):
        sidecar = path.with_name(path.name + suffix)
        if sidecar.is_file() and sidecar.stat().st_size:
            raise SystemExit(f"{path} has pending SQLite data in {sidecar.name}. Use a standalone backup.")


def verify_undo(path, archive, work):
    undo = work / "undo"
    undo.mkdir()
    checkpoint.unpack(path, archive, undo)


def validate_bundle(bundle, work):
    release = work / "release"
    release.mkdir()
    with tarfile.open(bundle, "r:gz") as archive:
        for member in archive:
            if not member.isfile() and not member.isdir():
                raise SystemExit(f"Unexpected bundle member type: {member.name}")
            archive.extract(member, release, filter="data")
    subprocess.run(["bash", INFRA / "host/validate-release.sh", release, "linux/arm64"], check=True)


def host_script(outputs):
    settings = base64.b64encode((outputs["host_env"] + "\n").encode()).decode()
    return f"""#!/bin/bash
set -euo pipefail
umask 077
exec 9>/run/lock/nba-sim
flock 9
export NBA_ROLLOUT_LOCK_HELD=1 AWS_PAGER=
config=$(mktemp /etc/nba-sim/.host-env-XXXXXXXX)
trap 'rm -f -- "$config"' EXIT
printf '%s' {shlex.quote(settings)} | base64 -d >"$config"
if ! cmp -s "$config" /etc/nba-sim/host.env; then
    bash -n "$config"
    chmod 0644 "$config"
    mv -Tf -- "$config" /etc/nba-sim/host.env
    sync -f /etc/nba-sim
fi
set -a
source /etc/nba-sim/host.env
set +a
"""


def request_digest(bundle_digest, mode, source, undo_key, expected):
    fields = [bundle_digest, mode, source, undo_key, expected]
    return hashlib.sha256(json.dumps(fields).encode()).hexdigest()


def deploy(outputs, args):
    bucket, region = outputs["backup_bucket"], outputs["aws_region"]
    print(f"DEPLOY_ID={args.deploy_id} expected prior epoch {args.expected or 'any'}.", flush=True)
    with tempfile.TemporaryDirectory(prefix="nba-upload-") as scratch:
        work = Path(scratch)
        bundle = work / "bundle.tgz"
        shutil.copyfile(args.bundle, bundle)
        validate_bundle(bundle, work)
        bundle_digest = digest(bundle)
        source, undo_key = args.source, ""
        if args.mode == "snapshot":
            path = Path(source).resolve(strict=True)
            check_sidecars(path)
            candidate = work / "source.db"
            shutil.copyfile(path, candidate)
            check_sidecars(path)
            valid_database(candidate)
            source = "releases/restore-" + digest(candidate) + ".db"
            archive_path = path.with_name(path.name + ".undo.tar.gz")
            if archive_path.is_file():
                archive = work / "undo.tar.gz"
                shutil.copyfile(archive_path, archive)
                verify_undo(candidate, archive, work)
                undo_key = f"releases/undo-{digest(archive)}.tar.gz"
                aws("s3", "cp", "--only-show-errors", str(archive), f"s3://{bucket}/{undo_key}", region=region)
            aws("s3", "cp", "--only-show-errors", str(candidate), f"s3://{bucket}/{source}", region=region)
        aws("s3", "cp", "--only-show-errors", str(bundle), f"s3://{bucket}/releases/{bundle_digest}.tgz", region=region)
    request = request_digest(bundle_digest, args.mode, source, undo_key, args.expected)
    arguments = shlex.join([args.mode, source, undo_key, args.deploy_id, request, args.expected])
    script = host_script(outputs) + f"""
release=/opt/nba-sim/releases/{bundle_digest}
if [[ ! -d $release ]]; then
    work=$(mktemp -d /opt/nba-sim/releases/.stage-XXXXXXXX)
    trap 'rm -rf -- "$work"; rm -f -- "$config"' EXIT
    aws --cli-connect-timeout 5 --cli-read-timeout 60 s3 cp --only-show-errors "s3://$BACKUP_BUCKET/releases/{bundle_digest}.tgz" "$work/bundle"
    printf '%s  %s\n' {bundle_digest} "$work/bundle" | sha256sum -c
    mkdir "$work/release"
    tar --no-same-owner -xzf "$work/bundle" -C "$work/release"
    chmod -R a+rX "$work/release"
    mv -T "$work/release" "$release"
    sync -f /opt/nba-sim/releases
fi
bash "$release/host/ops.sh" deploy "$release" {arguments}
"""
    run_on_host(outputs, script)


def restore(output, key, outputs):
    bucket, region = outputs["backup_bucket"], outputs["aws_region"]
    if key == "latest":
        candidates = json.loads(aws(
            "s3api", "list-objects-v2", "--bucket", bucket, "--prefix", "snapshots/",
            "--query", "Contents[?ends_with(Key, '.db')].[LastModified, Key]", "--output", "json", region=region,
        ))
        candidates = [item for item in candidates or [] if item[1].endswith(
            ("-manual.db", "-nightly.db", "-predeploy.db", "-committed.db")
        )]
        if not candidates:
            raise SystemExit("No SQLite snapshots found.")
        _, key = max(candidates)
    if os.path.lexists(output):
        raise SystemExit(f"Restore output already exists at {output}.")
    output.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as staging:
        work = Path(staging)
        candidate = work / "restored.db"
        archive = work / "undo.tar.gz"
        aws("s3", "cp", "--only-show-errors", f"s3://{bucket}/{key}", str(candidate), region=region)
        candidate.chmod(0o600)
        valid_database(candidate)
        try:
            aws("s3api", "get-object", "--bucket", bucket, "--key", key + ".undo.tar.gz", str(archive), region=region)
        except AwsError as error:
            if "NoSuchKey" not in str(error):
                raise
        if archive.is_file():
            verify_undo(candidate, archive, work)
        checkpoint.publish(candidate, output, archive if archive.is_file() else None)
    print(f"Verified {key} and restored it to {output}.")


def parse_args():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="command", required=True)
    for name in ("secrets", "configure-host", "backup", "resize", "check-alerts"):
        commands.add_parser(name)
    commands.add_parser("deploy").add_argument("bundle", type=Path)
    restore_parser = commands.add_parser("restore")
    restore_parser.add_argument("key")
    restore_parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.command == "restore" and args.key != "latest" and not re.fullmatch(r"snapshots/[A-Za-z0-9_.-]+\.db", args.key):
        parser.error("BACKUP must be latest or a complete snapshots/...db key.")
    if args.command == "deploy":
        init = os.getenv("INIT_DB", "")
        if init not in {"", "0", "1"}:
            parser.error("INIT_DB must be 0 or 1.")
        options = [("init", "" if init != "1" else "isolated"), ("snapshot", os.getenv("RESTORE_DB", "")),
                   ("replica", os.getenv("RESTORE_REPLICA", ""))]
        selected = [(mode, source) for mode, source in options if source]
        if len(selected) > 1:
            parser.error("Choose only one of INIT_DB, RESTORE_DB, and RESTORE_REPLICA.")
        args.mode, args.source = selected[0] if selected else ("keep", "")
        if args.mode == "replica" and not UUID.fullmatch(args.source):
            parser.error("RESTORE_REPLICA must be a replica epoch UUID.")
        args.expected = os.getenv("EXPECTED_EPOCH") or ""
        if (args.expected or args.mode in {"snapshot", "replica"}) and args.expected != "none" and not UUID.fullmatch(args.expected):
            parser.error("Set EXPECTED_EPOCH to the current replica epoch, or none for an empty origin.")
        args.deploy_id = os.getenv("DEPLOY_ID") or str(uuid.uuid4())
        if not UUID.fullmatch(args.deploy_id):
            parser.error("DEPLOY_ID must be a UUID; reuse it when retrying a deployment.")
    return args


def main():
    args = parse_args()
    os.umask(0o077)
    verify_account()
    outputs = terraform_outputs()
    match args.command:
        case "check-alerts":
            check_alerts(outputs)
        case "secrets":
            set_secrets(outputs)
        case "deploy":
            deploy(outputs, args)
        case "restore":
            restore(args.output, args.key, outputs)
        case "configure-host":
            run_on_host(outputs, host_script(outputs) + "printf 'Applied host configuration.\\n'\n")
        case "backup" | "resize":
            run_on_host(outputs, host_script(outputs) + f"bash /var/lib/nba-sim/live/release/host/ops.sh {args.command}\n")


if __name__ == "__main__":
    try:
        main()
    except (AwsError, KeyError, OSError, ValueError, sqlite3.Error, tarfile.TarError, subprocess.SubprocessError) as error:
        raise SystemExit(str(error)) from None
