#!/usr/bin/env bash
set -euo pipefail
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
if [[ $# == 0 ]]; then
    make check-frontend
    (cd backend && opam exec -- dune build bin/main.exe)
    make db-fresh DB_PATH="$scratch/league.db" SEED_CHECK_MODE=full
    if [[ -z ${LITESTREAM_BINARY:-} ]]; then
        curl -fsSL --retry 3 https://github.com/benbjohnson/litestream/releases/download/v0.5.20/litestream-0.5.20-linux-x86_64.tar.gz -o "$scratch/litestream.tar.gz"
        printf '%s  %s\n' 4e1688865b0b3e064de9ca3c6b4145389c4835b05c416e584f034b9c3bf424f6 "$scratch/litestream.tar.gz" | sha256sum -c
        tar -xzf "$scratch/litestream.tar.gz" -C "$scratch" litestream
        export LITESTREAM_BINARY=$scratch/litestream
    fi
    if sudo -n true 2>/dev/null; then
        sudo -n env "PATH=$PATH" "LITESTREAM_BINARY=$LITESTREAM_BINARY" "$0" "$scratch/league.db"
    else
        "$0" "$scratch/league.db"
    fi
    exit
fi

export SIM_ROOT=$scratch SIM_CURL SIM_AWS
SIM_CURL=$(command -v curl)
SIM_AWS=$(command -v aws)
chmod 0755 "$scratch"
mkdir -p "$scratch"/{bin,etc,units,run,data,params}
chmod 0755 "$scratch/run"
touch "$scratch/device"
export SIM_UID SIM_GID SIM_USER SIM_GROUP
if [[ $EUID == 0 ]]; then
    SIM_USER=nobody
    SIM_UID=$(id -u "$SIM_USER")
    SIM_GID=$(id -g "$SIM_USER")
    SIM_GROUP=$(id -gn "$SIM_USER")
else
    SIM_USER=$(id -un)
    SIM_UID=$(id -u)
    SIM_GID=$(id -g)
    SIM_GROUP=$(id -gn)
fi
if [[ $EUID == 0 ]]; then
    chown "$SIM_UID:$SIM_GID" "$scratch/run"
fi
export SIM_PORT
SIM_PORT=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
moto=$(docker run --rm -d -p 127.0.0.1::5000 motoserver/moto@sha256:0140f5b5ee7b7f1dd215c832736d284442c103a76df8741def7064e02d7d1c30)
cleanup() {
    systemctl stop nba-tunnel.service nba-app.service nba-replica.service || true
    docker rm -f "$moto" >/dev/null || true
    rm -rf -- "$scratch"
}
trap cleanup EXIT
export SIM_ENDPOINT
SIM_ENDPOINT=http://$(docker port "$moto" 5000/tcp)
export AWS_ACCESS_KEY_ID=fixture-access AWS_SECRET_ACCESS_KEY=fixture-secret AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1 AWS_CONFIG_FILE=/dev/null AWS_SHARED_CREDENTIALS_FILE=/dev/null AWS_PAGER=
unset AWS_PROFILE AWS_DEFAULT_PROFILE AWS_SESSION_TOKEN
test_s3() { "$SIM_AWS" --endpoint-url "$SIM_ENDPOINT" s3 "$@"; }
for _ in {1..20}; do
    if "$SIM_CURL" -sS "$SIM_ENDPOINT" >/dev/null; then break; fi
    sleep 1
done
test_s3 mb s3://nba-test
cat >"$scratch/etc/host.env" <<'ENV'
AWS_REGION=us-east-1
BACKUP_BUCKET=nba-test
DATA_VOLUME=vol-123
SECRET_PREFIX=/nba-sim/test
METRIC_NAMESPACE=nba-sim/test
ENV
export LITESTREAM_ACCESS_KEY_ID=fixture-access LITESTREAM_SECRET_ACCESS_KEY=fixture-secret
for command in aws systemctl lsblk blkid findmnt mountpoint wipefs mkfs.ext4 curl journalctl rpm; do
    { printf '#!/usr/bin/env python3\n'; cat infra/tests/rollout-commands.py; } >"$scratch/bin/$command"
    chmod 0755 "$scratch/bin/$command"
done
export PATH="$scratch/bin:$PATH"
python3 - <<'PY'
import os
from pathlib import Path
root = Path(os.environ["SIM_ROOT"])
script = Path("infra/host/ops.sh").read_text()
for old, new in {
    "/etc/nba-sim": root / "etc", "/etc/systemd/system": root / "units",
    "/var/lib/nba-sim": root / "data", "/run/lock/nba-sim": root / "run/lock",
    "/run/nba-sim-tunnel-permit": root / "run/permit", "/run/nba-replica/control.sock": root / "run/control.sock",
    "/opt/nba-sim/releases": root / "releases", "https://s3.dualstack.$AWS_REGION.amazonaws.com": os.environ["SIM_ENDPOINT"],
    ":8080": ":" + os.environ["SIM_PORT"], "linux/arm64": "linux/amd64",
    "-b $device": "-f $device", "attempt < 15": "attempt < 3",
    "-o nba-sim -g nba-sim": "-o " + os.environ["SIM_UID"] + " -g " + os.environ["SIM_GID"],
    "nba-sim:nba-sim": os.environ["SIM_UID"] + ":" + os.environ["SIM_GID"],
    "--reuid=nba-sim --regid=nba-sim --init-groups":
        "--reuid=" + os.environ["SIM_UID"] + " --regid=" + os.environ["SIM_GID"] + " --clear-groups",
}.items():
    script = script.replace(old, str(new))
if os.getuid() != 0:
    script = script.replace("setpriv --reuid=" + os.environ["SIM_UID"] +
                            " --regid=" + os.environ["SIM_GID"] + " --clear-groups ", "")
(root / "ops.sh").write_text(script)
PY
cp infra/host/checkpoint.py "$scratch/"
release=$scratch/releases/$(printf '%064d' 1)
good=$scratch/releases/$(printf '%064d' 2)
bad=$scratch/releases/$(printf '%064d' 3)
mkdir -p "$release"
cp backend/_build/default/bin/main.exe "$release/nba-sim"
cp "$LITESTREAM_BINARY" "$release/litestream"
cp "/usr/bin/true" "$release/cloudflared"
cp -R frontend/dist "$release/static"
cp -R prisma/migrations "$release/migrations"
cp -R infra/host "$release/host"
printf '%s\n' linux/amd64 >"$release/platform"
chmod -R a+rX "$scratch/releases"
token=rollout-fixture-admin-token-aaaaaaaa
rotated=rollout-fixture-admin-token-bbbbbbbb
printf '%s' "$token" >"$scratch/params/admin-token"
printf '%s' connector-fixture >"$scratch/params/tunnel-token"
live=$scratch/data/live
origin=http://127.0.0.1:$SIM_PORT
deploy_id() { cat /proc/sys/kernel/random/uuid; }
epoch() { basename "$(readlink "$live")"; }
assert_failure() {
    local status=0
    (set -e; "$@") || status=$?
    if (( status == 0 )); then printf 'Unexpected success: %s\n' "${1##*/}" >&2; return 1; fi
}
host() { bash "$scratch/ops.sh" "$@"; }
request_digest() {
    printf '%s\n' "$@" | sha256sum | cut -d' ' -f1
}
rollout() {
    local release_path=$1 mode=$2 source=${3:-} archive=${4:-} expected=${5:-} id=${6:-}
    local request
    request=$(request_digest "$release_path" "$mode" "$source" "$archive" "$expected")
    host deploy "$release_path" "$mode" "$source" "$archive" "${id:-$(deploy_id)}" "$request" "$expected"
}
stage() {
    local path=$1 suffix=$2 prefix=$3 digest
    digest=$(sha256sum "$path" | cut -d' ' -f1)
    test_s3 cp --only-show-errors "$path" "s3://nba-test/releases/$prefix-$digest.$suffix"
    printf 'releases/%s-%s.%s\n' "$prefix" "$digest" "$suffix"
}
admin() {
    curl --fail-with-body -sS -X "${3:-POST}" -H "Authorization: Bearer $token" -H 'Content-Type: application/json' -d "$2" "$origin/api/admin$1"
}
popularity() {
    curl -fsS "$origin/api/status" | python3 -c 'import json, sys; assert json.load(sys.stdin)["popularity"] == int(sys.argv[1])' "$1"
}
audit_id() {
    python3 -c 'import json, sys; print(json.load(sys.stdin)["auditId"])'
}

touch "$scratch/run/unmounted"
assert_failure rollout "$release" init
[[ ! -e $scratch/run/formatted ]]
rm "$scratch/run/unmounted"
mkdir -p "$scratch/data/datasets"
stale=$scratch/data/datasets/$(deploy_id)
mkdir "$stale"
printf '\n%s\n%s\n%064d\ninit\n' "$stale" "$(deploy_id)" 1 >"$scratch/data/rollout"
touch "$scratch/data/deploying"
assert_failure rollout "$release" keep
[[ ! -e $scratch/data/deploying && ! -e $stale ]]
rollout "$release" init
[[ -f $live/isolated && ! -e $scratch/run/tunnel ]]
source_key=$(stage "$1" db restore)
bad_key=releases/restore-$(printf '%064d' 2).db
test_s3 cp --only-show-errors "$1" "s3://nba-test/$bad_key"
assert_failure rollout "$release" snapshot "$bad_key" '' "$(epoch)"
[[ -f $live/isolated ]]
rollout "$release" snapshot "$source_key" '' "$(epoch)"
[[ -f $scratch/run/tunnel && -s $scratch/run/blocked-trial-writes ]]
popularity 50
mutation=$(admin /settings '{"expectedSeasonYear":2026,"salaryCap":46,"reason":"Preserved through keep release","confirmation":"CAPS"}' PATCH | audit_id)
cp -R "$release" "$good"
rollout "$good" keep
curl -fsS -H "Authorization: Bearer $token" "$origin/api/admin/settings" |
    python3 -c 'import json, sys; assert json.load(sys.stdin)["salaryCap"] == 46'
admin "/audit/$mutation/undo" '{}' >/dev/null
curl -fsS -H "Authorization: Bearer $token" "$origin/api/admin/settings" |
    python3 -c 'import json, sys; assert json.load(sys.stdin)["salaryCap"] == 45'

mutation=$(admin /snapshots '{"reason":"Preserved through checkpoint restore"}' | audit_id)
admin /popularity '{"value":60,"reason":"Fixture change after checkpoint"}' >/dev/null
touch "$scratch/run/wrong-mount"
assert_failure host backup
rm "$scratch/run/wrong-mount"
backup=$(host backup | awk '/^Uploaded/ {print $2}')
[[ ! -f $scratch/run/metrics ]]
touch "$scratch/run/fail-metric"
host nightly
rm "$scratch/run/fail-metric"
[[ $(cat "$scratch/run/metrics") == SnapshotUploaded ]]
host probe
[[ $(tail -n 1 "$scratch/run/metrics") == ReplicaSyncSucceeded ]]
test_s3 cp --only-show-errors "s3://nba-test/$backup" "$scratch/recovery.db"
test_s3 cp --only-show-errors "s3://nba-test/$backup.undo.tar.gz" "$scratch/recovery.undo.tar.gz"
source_key=$(stage "$scratch/recovery.db" db restore)
archive=$(stage "$scratch/recovery.undo.tar.gz" tar.gz undo)
before=$(epoch)
printf '%s' "$rotated" >"$scratch/params/admin-token"
cp -R "$good" "$bad"
touch "$bad/fail-tunnel"
assert_failure rollout "$bad" keep
[[ $(epoch) == "$before" && -f $scratch/run/tunnel && ! -e $scratch/data/rollout ]]
admin /snapshots '{"reason":"Previous credentials still work"}' >/dev/null
cp -R "$good" "$scratch/slow-connector"
touch "$scratch/slow-connector/delay-ready"
assert_failure rollout "$scratch/slow-connector" keep
[[ $(epoch) == "$before" && -f $scratch/run/tunnel && ! -e $scratch/data/rollout ]]
touch "$scratch/run/fail-all"
assert_failure rollout "$good" keep
[[ -f $scratch/data/deploying && -f $scratch/data/rollout ]]
rm "$scratch/run/fail-all"
restore_id=$(deploy_id)
rollout "$good" snapshot "$source_key" "$archive" "$before" "$restore_id"
token=$rotated
popularity 60
admin "/snapshots/$mutation/rollback" '{"confirmation":"ROLLBACK","reason":"Recovered Undo from S3"}' >/dev/null
popularity 50
after=$(epoch)
printf '%s\n' "$scratch/data/datasets/$before" "$(readlink "$live")" "$restore_id" \
    "$(request_digest "$good" snapshot "$source_key" "$archive" "$before")" snapshot >"$scratch/data/rollout"
touch "$scratch/data/deploying"
systemctl stop nba-tunnel.service nba-app.service nba-replica.service
mv "$live/credentials/admin-token" "$live/credentials/admin-token.pending"
printf '%s' synthetic-trial-token-that-was-never-published >"$live/credentials/admin-token"
rollout "$good" snapshot "$source_key" "$archive" "$before" "$restore_id"
[[ $(epoch) == "$after" && -f $scratch/run/tunnel && ! -e $scratch/data/rollout ]]
admin /snapshots '{"reason":"The committed credential was activated after the reboot"}' >/dev/null
popularity 50
assert_failure rollout "$good" snapshot "$source_key" "$archive" "$before"

replica_epoch=$(epoch)
rollout "$good" keep
rollout "$good" replica "$replica_epoch" '' "$(epoch)"
popularity 50
python3 - "$live/db/nba.db" <<'PY'
import sqlite3, sys
with sqlite3.connect(sys.argv[1]) as db:
    assert db.execute("SELECT count(*) FROM LeagueTransaction WHERE snapshotFile IS NOT NULL").fetchone() == (0,)
PY
[[ $(find "$scratch/data/datasets" -mindepth 1 -maxdepth 1 -type d | wc -l) == 2 ]]

before=$(epoch)
rescuer=$scratch/releases/$(printf '%064d' 4)
cp -R "$good" "$rescuer"
touch "$good/fail-tunnel"
systemctl stop nba-tunnel.service
printf '%s\n' "$(readlink "$live")" "$scratch/data/datasets/$(deploy_id)" "$(deploy_id)" \
    "$(request_digest interrupted)" keep >"$scratch/data/rollout"
touch "$scratch/data/deploying"
assert_failure rollout "$rescuer" keep
[[ -f $scratch/data/rollout && -f $scratch/data/deploying ]]
rollout "$rescuer" snapshot "$source_key" "$archive" "$before"
[[ $(epoch) != "$before" && -f $scratch/run/tunnel && ! -e $scratch/data/rollout ]]
popularity 60
printf 'Rollout, connector rollback, verified S3 restore, and League Office recovery passed.\n'
