#!/usr/bin/env bash
set -euo pipefail
unset PYTHONOPTIMIZE
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
if [[ $# == 0 ]]; then
    if [[ ${ROLLOUT_SKIP_FRONTEND_TESTS:-false} == true ]]; then
        npm --prefix frontend run build
    else
        make check-frontend
    fi
    (cd backend && opam exec -- dune build bin/main.exe)
    make db-fresh DB_PATH="$scratch/league.db" SEED_CHECK_MODE=full
    if [[ -z ${LITESTREAM_BINARY:-} ]]; then
        url=$(sed -nE 's@.*"(https://github.com/benbjohnson/litestream/releases/[^"]+)".*@\1@p' infra/Dockerfile)
        digest=$(sed -nE 's/^ *amd64\).*replica=([a-f0-9]{64}).*/\1/p' infra/Dockerfile)
        [[ -n $url && -n $digest ]]
        curl --max-time 120 -fsSL --retry 3 "${url/\$arch/x86_64}" -o "$scratch/litestream.tar.gz"
        printf '%s  %s\n' "$digest" "$scratch/litestream.tar.gz" | sha256sum -c
        tar -xzf "$scratch/litestream.tar.gz" -C "$scratch" litestream
        export LITESTREAM_BINARY=$scratch/litestream
    fi
    python3 -B infra/tests/test_replica.py
    python3 -B infra/tests/test_local.py
    if sudo -n true 2>/dev/null; then
        sudo -n env "PATH=/usr/bin:$PATH" "LITESTREAM_BINARY=$LITESTREAM_BINARY" "$0" "$scratch/league.db"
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
touch "$scratch/etc/fstab"
chmod 0755 "$scratch/run"
touch "$scratch/device"
export SIM_UID SIM_GID
if [[ $EUID == 0 ]]; then
    SIM_UID=$(id -u nobody)
    SIM_GID=$(id -g nobody)
    chown "$SIM_UID:$SIM_GID" "$scratch/run"
else
    SIM_UID=$(id -u)
    SIM_GID=$(id -g)
fi
export SIM_PORT
SIM_PORT=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
moto=$(docker run --rm -d -p 127.0.0.1::5000 motoserver/moto@sha256:0140f5b5ee7b7f1dd215c832736d284442c103a76df8741def7064e02d7d1c30)
cleanup() {
    if [[ -x $scratch/bin/systemctl ]]; then
        "$scratch/bin/systemctl" stop nba-tunnel.service nba-app.service nba-replica.service || true
    fi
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
    if "$SIM_CURL" --max-time 2 -sS "$SIM_ENDPOINT" >/dev/null; then break; fi
    sleep 1
done
test_s3 mb s3://nba-test
cat >"$scratch/etc/host.env" <<'ENV'
AWS_REGION=us-east-1
AWS_USE_DUALSTACK_ENDPOINT=false
AWS_EC2_METADATA_SERVICE_ENDPOINT_MODE=IPv6
BACKUP_BUCKET=nba-test
DATA_VOLUME=vol-123
SECRET_PREFIX=/nba-sim/test
METRIC_NAMESPACE=nba-sim/test
ENV
export LITESTREAM_ACCESS_KEY_ID=fixture-access LITESTREAM_SECRET_ACCESS_KEY=fixture-secret
for command in aws systemctl lsblk blkid findmnt mountpoint wipefs mkfs.ext4 curl journalctl rpm mount dnf resize2fs; do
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
    "/etc/fstab": root / "etc/fstab", "/etc/nba-sim": root / "etc", "/etc/systemd/system": root / "units",
    "/var/lib/nba-sim": root / "data", "/run/lock/nba-sim": root / "run/lock",
    "/run/nba-sim-tunnel-permit": root / "run/permit", "/run/nba-replica/control.sock": root / "run/control.sock",
    "/opt/nba-sim/releases": root / "releases", "      force-path-style:": "      endpoint: " + os.environ["SIM_ENDPOINT"] + "\n      force-path-style:",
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
if "/etc/fstab" in script.replace(str(root / "etc/fstab"), ""):
    raise SystemExit("Unsafe host filesystem reference")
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
    python3 -c 'import sys; sys.path.insert(0, "infra/scripts"); import manage; print(manage.request_digest(*sys.argv[1:]))' "$@"
}
rollout() {
    local release_path=$1 mode=$2 source=${3:-} archive=${4:-} expected=${5:-} id=${6:-}
    local request
    request=$(request_digest "${release_path##*/}" "$mode" "$source" "$archive" "$expected")
    host deploy "$release_path" "$mode" "$source" "$archive" "${id:-$(deploy_id)}" "$request" "$expected"
}
stage() {
    local path=$1 suffix=$2 prefix=$3 digest
    digest=$(sha256sum "$path" | cut -d' ' -f1)
    test_s3 cp --only-show-errors "$path" "s3://nba-test/releases/$prefix-$digest.$suffix"
    printf 'releases/%s-%s.%s\n' "$prefix" "$digest" "$suffix"
}
admin() {
    curl --max-time 15 --fail-with-body -sS -X "${3:-POST}" -H "Authorization: Bearer $token" -H 'Content-Type: application/json' -d "$2" "$origin/api/admin$1"
}
popularity() {
    curl --max-time 10 -fsS "$origin/api/status" | python3 -c 'import json, sys; assert json.load(sys.stdin)["popularity"] == int(sys.argv[1])' "$1"
}
audit_id() {
    python3 -c 'import json, sys; print(json.load(sys.stdin)["auditId"])'
}

validate() { infra/host/validate-release.sh "$release" linux/amd64; }
validate
chmod -x "$release/host/ops.sh"
assert_failure validate
chmod +x "$release/host/ops.sh"
mv "$release/cloudflared" "$release/original"
head -c 20 "$release/original" >"$release/cloudflared"
chmod +x "$release/cloudflared"
assert_failure validate
mv "$release/original" "$release/cloudflared"
mkdir "$release/migrations/extra"
assert_failure validate
touch "$release/migrations/extra/migration.sql"
assert_failure validate
rm -r "$release/migrations/extra"
chunk=$(python3 -c 'import json,sys; print(next(c["file"] for c in json.load(sys.stdin).values() if c.get("isDynamicEntry")))' <"$release/static/.vite/manifest.json")
mv "$release/static/$chunk" "$release/missing"
assert_failure validate
mv "$release/missing" "$release/static/$chunk"
touch "$scratch/run/unmounted"
assert_failure rollout "$release" init 2>"$scratch/error"
grep -q "Signature probe failed" "$scratch/error"
[[ ! -e $scratch/run/formatted && ! -e $scratch/run/probed ]]
touch "$scratch/run/probe-error"
assert_failure rollout "$release" init 2>"$scratch/error"
grep -q "Filesystem probe failed" "$scratch/error"
[[ ! -e $scratch/run/formatted ]]
rm "$scratch/run/probe-error"
touch "$scratch/run/retained"
mkdir -p "$scratch/data/datasets"
stale=$scratch/data/datasets/$(deploy_id)
mkdir "$stale"
printf '\n%s\n%s\n%064d\ninit\n' "$stale" "$(deploy_id)" 1 >"$scratch/data/rollout"
touch "$scratch/data/deploying"
assert_failure rollout "$release" keep
[[ ! -e $scratch/data/deploying && ! -e $stale && ! -e $scratch/run/formatted ]]
grep -Fq "$scratch/data ext4" "$scratch/etc/fstab"
rm "$scratch/run/retained"
touch "$scratch/run/unmounted" "$scratch/run/blank"
rollout "$release" init
[[ -f $live/isolated && ! -e $scratch/run/tunnel && -e $scratch/run/formatted ]]
source_key=$(stage "$1" db restore)
bad_key=releases/restore-$(printf '%064d' 2).db
test_s3 cp --only-show-errors "$1" "s3://nba-test/$bad_key"
assert_failure rollout "$release" snapshot "$bad_key" '' "$(epoch)"
[[ -f $live/isolated ]]
printf invalid >"$scratch/bad.tar.gz"
archive=$(stage "$scratch/bad.tar.gz" tar.gz undo)
assert_failure rollout "$release" snapshot "$source_key" "$archive" "$(epoch)"
[[ $(find "$scratch/data/datasets" -mindepth 1 -maxdepth 1 -type d | wc -l) == 1 ]]
rollout "$release" snapshot "$source_key" '' "$(epoch)"
[[ -f $scratch/run/tunnel && ! -e $scratch/run/permit ]]
grep -Fxq "$(epoch)" "$scratch/run/blocked-trial-writes"
popularity 50
mutation=$(admin /settings '{"expectedSeasonYear":2026,"salaryCap":46,"reason":"Preserved through keep release","confirmation":"CAPS"}' PATCH | audit_id)
cp -R "$release" "$good"
cp "$release/static/$chunk" "$release/static/assets/previous-fixture.js"
rollout "$good" keep
curl --max-time 5 -fsS "$origin/assets/previous-fixture.js" | cmp - "$release/static/$chunk"
curl --max-time 10 -fsS -H "Authorization: Bearer $token" "$origin/api/admin/settings" |
    python3 -c 'import json, sys; assert json.load(sys.stdin)["salaryCap"] == 46'
admin "/audit/$mutation/undo" '{}' >/dev/null
curl --max-time 10 -fsS -H "Authorization: Bearer $token" "$origin/api/admin/settings" |
    python3 -c 'import json, sys; assert json.load(sys.stdin)["salaryCap"] == 45'

mutation=$(admin /snapshots '{"reason":"Preserved through checkpoint restore"}' | audit_id)
admin /popularity '{"value":60,"reason":"Fixture change after checkpoint"}' >/dev/null
touch "$scratch/run/wrong-mount"
assert_failure host backup
rm "$scratch/run/wrong-mount"
backup=$(host backup | awk '/^Uploaded/ {print $2}')
[[ ! -f $scratch/run/metrics ]]
assert_failure aws --cli-connect-timeout 5 --cli-read-timeout 60 s3api put-object --bucket nba-test --key "$backup" --body "$1" --if-none-match '*'
assert_failure aws --cli-connect-timeout 5 --cli-read-timeout 60 ssm get-parameter --name /other/admin-token --with-decryption --query Parameter.Value --output json
assert_failure aws --cli-connect-timeout 5 --cli-read-timeout 60 ssm get-parameter --name /nba-sim/test/admin-token --query Parameter.Value --output json
touch "$scratch/run/fail-metric"
host nightly
rm "$scratch/run/fail-metric"
[[ $(cat "$scratch/run/metrics") == SnapshotUploaded ]]
host probe
[[ $(tail -n 1 "$scratch/run/metrics") == ReplicaSyncSucceeded ]]
touch "$scratch/run/fail-storage"
assert_failure host probe
rm "$scratch/run/fail-storage"
[[ $(wc -l < "$scratch/run/metrics") == 2 ]]
AWS_ENDPOINT_URL="$SIM_ENDPOINT" PATH="${PATH#*:}" python3 - "$scratch/recovery.db" "$backup" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, "infra/scripts")
import manage
manage.restore(Path(sys.argv[1]), sys.argv[2], {"backup_bucket": "nba-test", "aws_region": "us-east-1"})
PY
source_key=$(stage "$scratch/recovery.db" db restore)
archive=$(stage "$scratch/recovery.db.undo.tar.gz" tar.gz undo)
before=$(epoch)
printf '%s' "$rotated" >"$scratch/params/admin-token"
cp -R "$good" "$bad"
touch "$bad/fail-tunnel"
: >"$scratch/run/connector"
assert_failure rollout "$bad" keep
[[ $(grep -c " start$" "$scratch/run/connector") == 2 && ! -e $live/recovery ]]
grep -Fxq "$before 200" "$scratch/run/connector"
[[ $(epoch) == "$before" && -f $scratch/run/tunnel && ! -e $scratch/data/rollout ]]
admin /snapshots '{"reason":"Previous credentials still work"}' >/dev/null
cp -R "$good" "$scratch/slow-connector"
touch "$scratch/slow-connector/delay-ready"
: >"$scratch/run/connector"
assert_failure rollout "$scratch/slow-connector" keep
[[ $(grep -c " 503$" "$scratch/run/connector") == 3 ]]
grep -Fxq "$before 200" "$scratch/run/connector"
[[ $(epoch) == "$before" && -f $scratch/run/tunnel && ! -e $scratch/data/rollout ]]
touch "$scratch/run/fail-all"
assert_failure rollout "$good" keep
[[ -f $scratch/data/deploying && -f $scratch/data/rollout ]]
rm "$scratch/run/fail-all"
restore_id=$(deploy_id)
rollout "$good" snapshot "$source_key" "$archive" "$before" "$restore_id"
[[ $(curl --max-time 5 -so /dev/null -w '%{http_code}' -H "Authorization: Bearer $token" "$origin/api/admin/settings") == 401 ]]
token=$rotated
popularity 60
revision=$(curl -fsS -H "Authorization: Bearer $token" "$origin/api/admin/snapshots/$mutation" |
    python3 -c 'import json, sys; print(json.load(sys.stdin)["revision"])')
admin "/snapshots/$mutation/rollback" '{"confirmation":"ROLLBACK","reason":"Recovered Undo from S3","revision":'"$revision"'}' >/dev/null
popularity 50
after=$(epoch)
printf '%s\n' "$scratch/data/datasets/$before" "$(readlink "$live")" "$restore_id" \
    "$(request_digest "${good##*/}" snapshot "$source_key" "$archive" "$before")" snapshot >"$scratch/data/rollout"
touch "$scratch/data/deploying"
systemctl stop nba-tunnel.service nba-app.service nba-replica.service
rm "$scratch/data/deploying"
assert_failure systemctl start nba-tunnel.service
touch "$scratch/run/permit"
assert_failure systemctl start nba-tunnel.service
rm "$scratch/run/permit"
touch "$scratch/data/deploying"
mv "$live/credentials/admin-token" "$live/credentials/admin-token.pending"
printf '%s' synthetic-trial-token-that-was-never-published >"$live/credentials/admin-token"
rollout "$good" snapshot "$source_key" "$archive" "$before" "$restore_id"
[[ $(epoch) == "$after" && -f $scratch/run/tunnel && ! -e $scratch/data/rollout ]]
admin /snapshots '{"reason":"The committed credential was activated after the reboot"}' >/dev/null
popularity 50
assert_failure rollout "$good" snapshot "$source_key" "$archive" "$before"

assert_failure rollout "$good" keep '' '' "$before"
assert_failure rollout "$good" keep '' '' '' "$restore_id" 2>"$scratch/error"
grep -q 'already belongs' "$scratch/error"
admin /popularity '{"value":51,"reason":"Earlier epoch"}' >/dev/null
host probe
replica_epoch=$(epoch)
rollout "$good" keep
admin /popularity '{"value":52,"reason":"Later epoch"}' >/dev/null
popularity 52
rollout "$good" replica "$replica_epoch" '' "$(epoch)"
popularity 51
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
    "$(request_digest interrupted keep "" "" "")" keep >"$scratch/data/rollout"
touch "$scratch/data/deploying"
assert_failure rollout "$rescuer" keep
[[ -f $scratch/data/rollout && -f $scratch/data/deploying ]]
rollout "$rescuer" snapshot "$source_key" "$archive" "$before"
[[ $(epoch) != "$before" && -f $scratch/run/tunnel && ! -e $scratch/data/rollout ]]
popularity 60
printf 'Rollout, connector rollback, verified S3 restore, and League Office recovery passed.\n'
