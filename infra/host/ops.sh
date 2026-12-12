#!/usr/bin/env bash
set -euo pipefail
umask 077
export AWS_PAGER=
export AWS_RETRY_MODE=standard
export AWS_MAX_ATTEMPTS=4
store=/var/lib/nba-sim
live=$store/live
gate=$store/deploying
journal=$store/rollout
permit=/run/nba-sim-tunnel-permit
uuid_pattern='^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$'
checkpoint=$(dirname -- "${BASH_SOURCE[0]}")/checkpoint.py
if [[ ${NBA_ROLLOUT_LOCK_HELD:-} != 1 ]]; then
    exec 9>/run/lock/nba-sim
    if [[ ${1:-} == probe ]]; then flock -n 9 || exit 0; else flock 9; fi
fi
set -a
# shellcheck source=/dev/null
source /etc/nba-sim/host.env
set +a

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
chmod 0711 "$work"
install -d -m 0700 -o nba-sim -g nba-sim "$work/copies"

fail() {
    printf '%s\n' "$*" >&2
    return 1
}

aws_cli() {
    aws --cli-connect-timeout 5 --cli-read-timeout 60 "$@"
}

data_device() {
    lsblk -dnro PATH,SERIAL | awk -v serial="${DATA_VOLUME//-/}" '$2 == serial { print $1 }'
}

volume_uuid() {
    local device=$1 uuid
    [[ $(blkid -s TYPE -o value "$device") == ext4 ]] || fail "Expected ext4 on $device." || return
    uuid=$(blkid -s UUID -o value "$device") && [[ -n $uuid ]] || fail "Missing filesystem UUID on $device." || return
    printf '%s\n' "$uuid"
}

verify_mount() {
    local device=$1 uuid mounted number
    uuid=$(volume_uuid "$device") || return
    number=$(lsblk -dnro MAJ:MIN "$device") || return
    mounted=$(findmnt -nr -o UUID,MAJ:MIN -M "$store") || return
    [[ -n $number && $mounted == "$uuid $number" ]] || fail "The mounted filesystem does not match $DATA_VOLUME."
}

mount_data() {
    local device attempt uuid signatures fstab
    install -d -m 0755 "$store"
    for ((attempt = 0; attempt < 45; attempt++)); do
        device=$(data_device)
        [[ -b $device ]] && break
        sleep 2
    done
    [[ -b $device ]] || fail "Cannot find block device for $DATA_VOLUME."
    if ! mountpoint -q "$store"; then
        signatures=$(wipefs --noheadings -o TYPE "$device") || fail "Signature probe failed for $device."
        if [[ -z $signatures ]]; then
            if blkid -p "$device" >/dev/null 2>&1; then
                fail "Unexpected filesystem signature on $device."
            else
                [[ $? == 2 ]] || fail "Filesystem probe failed for $device."
            fi
            mkfs.ext4 -q "$device"
        fi
        uuid=$(volume_uuid "$device")
        fstab=$(mktemp /etc/fstab.nba-XXXXXXXX)
        awk -v target="$store" '$2 != target' /etc/fstab >"$fstab"
        printf 'UUID=%s %s ext4 defaults,nofail 0 2\n' "$uuid" "$store" >>"$fstab"
        chmod --reference=/etc/fstab "$fstab"
        mv -Tf -- "$fstab" /etc/fstab
        systemctl daemon-reload
        mount "$store"
    fi
    verify_mount "$device"
    rpm -q sqlite libev openssl-libs util-linux >/dev/null || dnf install -y sqlite libev openssl-libs util-linux
    install -d -m 0755 "$store/datasets"
    install -d -m 0700 "$store/completed"
}

sqlite_as_app() {
    setpriv --reuid=nba-sim --regid=nba-sim --init-groups sqlite3 -batch -bail "$@"
}

valid_snapshot() {
    [[ -s $1 ]] && python3 "$checkpoint" verify "$1"
}

copy_db() {
    [[ -s $1 ]] && sqlite_as_app -readonly "$1" ".timeout 5000" ".backup '$2'" && valid_snapshot "$2"
}

metric() {
    aws_cli cloudwatch put-metric-data --namespace "$METRIC_NAMESPACE" --metric-name "$1" --value 1
}

upload_snapshot() {
    aws_cli s3api put-object --bucket "$BACKUP_BUCKET" --key "$1" --body "$2" --if-none-match '*' >/dev/null
}

snapshot() {
    local label=$1 dataset=$2 file=$work/copies/checkpoint.db archive=$work/checkpoint.undo.tar.gz key
    verify_mount "$(data_device)" &&
        rm -f -- "$file" "$archive" &&
        copy_db "$dataset/db/nba.db" "$file" &&
        python3 "$checkpoint" pack "$file" "$archive" "$dataset/undo" "$dataset/db/.nba-snapshots" || return
    local kind=$label
    if [[ -f $dataset/isolated ]]; then kind=isolated; fi
    key="snapshots/$(date -u +%Y%m%dT%H%M%S%NZ)-$(cat /proc/sys/kernel/random/uuid)-$kind.db"
    if [[ -s $archive ]]; then
        upload_snapshot "$key.undo.tar.gz" "$archive" || return
    fi
    upload_snapshot "$key" "$file" || return
    printf 'Uploaded %s\n' "$key"
    case $label in
        predeploy|failed) persist "$dataset/recovery" "$key" || return ;;
        nightly) metric SnapshotUploaded || echo 'Snapshot uploaded. The nightly CloudWatch heartbeat failed.' >&2 ;;
    esac
}

replica_config() {
    local database=$1 epoch=$2
    cat <<YAML
snapshot:
  interval: 24h
  retention: 168h
socket:
  enabled: true
  path: /run/nba-replica/control.sock
dbs:
  - path: $database
    replica:
      type: s3
      bucket: $BACKUP_BUCKET
      path: replica/$epoch
      region: $AWS_REGION
      force-path-style: true
      sync-interval: 5s
YAML
}

persist() {
    local path=$1
    shift
    printf '%s\n' "$@" >"$path.next" && mv -Tf -- "$path.next" "$path" && sync -f -- "$path"
}

remove_record() {
    rm -f -- "$@" && sync -f -- "$store"
}

switch_link() {
    local target=$1 link=$2
    rm -f -- "$link.next" &&
        ln -s -- "$target" "$link.next" &&
        mv -Tf -- "$link.next" "$link" &&
        sync -f -- "$store"
}

install_units() {
    install -m 0644 "$1"/host/nba-* /etc/systemd/system/ && systemctl daemon-reload
}

read_secret() {
    local name=$1 value
    value=$(aws_cli ssm get-parameter --name "$SECRET_PREFIX/$name" --with-decryption \
        --query Parameter.Value --output json) || return
    python3 -c '
import json, re, sys
name = sys.argv[1]
value = json.load(sys.stdin)
if not isinstance(value, str) or not value or not value.isascii() or any(c.isspace() or ord(c) < 33 or ord(c) == 127 for c in value):
    sys.exit(f"Invalid {name} in Parameter Store.")
if name == "admin-token" and not re.fullmatch(r"[A-Za-z0-9._~-]{32,}", value):
    sys.exit("Invalid admin-token in Parameter Store.")
sys.stdout.write(value)
' "$name" <<<"$value" >"$work/$name"
}

wait_for_app() {
    local readiness=$1 attempt asset response origin=http://127.0.0.1:8080
    for ((attempt = 0; attempt < 20; attempt++)); do
        if curl -fsS --max-time 2 "$origin/api/health" >/dev/null 2>&1 &&
            curl -fsS --max-time 2 "$origin/" >"$work/index" 2>/dev/null; then
            if [[ $readiness == isolated ]] ||
                { curl -fsS --max-time 2 "$origin/api/teams" >"$work/teams" 2>/dev/null &&
                  python3 -c 'import json, sys; assert len(json.load(sys.stdin)["teams"]) == 32' <"$work/teams" 2>/dev/null &&
                  curl -fsS --max-time 2 "$origin/api/status" | python3 -c 'import json, sys; assert isinstance(json.load(sys.stdin)["seasonYear"], int)' ; }; then
                asset=$(sed -nE 's@.*src="(/assets/[A-Za-z0-9_.-]+\.js)".*@\1@p' "$work/index" | head -n 1)
                if [[ -n $asset ]] &&
                    response=$(curl -fsS --max-time 2 -o /dev/null -w '%{http_code} %{content_type}' "$origin$asset") &&
                    [[ $response =~ ^200\ (text|application)/(x-)?javascript ]]; then
                    return 0
                fi
            fi
        fi
        sleep 1
    done
    journalctl -u nba-app.service -n 20 --no-pager >&2
    fail 'Origin readiness failed (league or bundled assets).'
}

wait_for_replica() {
    local dataset=$1 timeout_seconds=$2 deadline=$((SECONDS + $2)) left
    while (( SECONDS < deadline )); do
        left=$((deadline - SECONDS))
        if systemctl is-active --quiet nba-replica.service &&
            timeout --kill-after=2 "$left" "$dataset/release/litestream" sync -wait -socket /run/nba-replica/control.sock "$dataset/db/nba.db" >"$work/sync.log" 2>&1; then
            return 0
        fi
        sleep 1
    done
    printf 'Replica flush did not succeed within %s seconds.\n' "$timeout_seconds" >&2
    if [[ -f $work/sync.log ]]; then cat "$work/sync.log" >&2; fi
    journalctl -u nba-replica.service -n 20 --no-pager >&2
    return 1
}

wait_for_tunnel() {
    local attempt
    for ((attempt = 0; attempt < 15; attempt++)); do
        if systemctl is-active --quiet nba-tunnel.service &&
            [[ $(curl -fsS --max-time 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:20241/ready) == 200 ]]; then
            return 0
        fi
        sleep 1
    done
    journalctl -u nba-tunnel.service -n 20 --no-pager >&2
    return 1
}

start_tunnel() {
    if [[ -f $live/isolated ]]; then return 0; fi
    touch "$permit" &&
        remove_record "$gate" &&
        systemctl start nba-tunnel.service &&
        wait_for_tunnel
}

stop_if_installed() {
    local unit=$1
    if [[ -f /etc/systemd/system/$unit ]]; then systemctl stop "$unit"; fi
}

mounted_live() {
    verify_mount "$(data_device)" && readlink "$live"
}

dataset_path() {
    [[ $1 == "$store/datasets/"* && ${1##*/} =~ $uuid_pattern && ${1%/*} == "$store/datasets" ]]
}

repair_dataset() {
    local dataset=$1
    dataset_path "$dataset" && verify_mount "$(data_device)" &&
        remove_record "$dataset/recovery" &&
        install -d -m 0700 -o nba-sim -g nba-sim "$dataset/undo" &&
        chown -hR nba-sim:nba-sim "$dataset/db" "$dataset/undo" &&
        replica_config "$dataset/db/nba.db" "${dataset##*/}" >"$dataset/litestream.yml.next" &&
        chmod 0644 "$dataset/litestream.yml.next" &&
        mv -Tf -- "$dataset/litestream.yml.next" "$dataset/litestream.yml"
}

start_origin() {
    local dataset=$1 readiness=production
    if [[ -f $dataset/isolated ]]; then readiness=isolated; fi
    repair_dataset "$dataset" &&
        install_units "$dataset/release" &&
        systemctl start nba-replica.service nba-app.service &&
        wait_for_app "$readiness"
}

publish_admin_token() {
    local credentials=$1/credentials
    if [[ -f $credentials/admin-token.pending ]]; then
        mv -Tf -- "$credentials/admin-token.pending" "$credentials/admin-token" &&
            sync -f -- "$credentials"
    fi
}

keep_maintenance() {
    local marker=$1
    persist "$gate" "$marker" &&
        rm -f -- "$permit" &&
        stop_if_installed nba-tunnel.service
}

recover() {
    local previous candidate id request mode gate_value=maintenance
    local -a record
    if [[ -f $journal ]]; then
        mapfile -t record <"$journal" || return
        (( ${#record[@]} == 5 )) || fail 'Invalid rollout record.' || return
        previous=${record[0]} candidate=${record[1]} id=${record[2]} request=${record[3]} mode=${record[4]}
        dataset_path "$candidate" && [[ $id =~ $uuid_pattern && $request =~ ^[a-f0-9]{64}$ ]] || return
        if [[ -f $store/completed/$id ]]; then
            [[ $(readlink "$live") == "$candidate" ]] || fail 'Completed rollout has an unexpected live dataset.' || return
            keep_maintenance maintenance && stop_if_installed nba-app.service && stop_if_installed nba-replica.service || return
            if ! publish_admin_token "$candidate" || ! start_origin "$candidate" || ! verify_dump "$candidate/credentials/admin-token" || ! start_tunnel; then
                keep_maintenance maintenance || return
                printf 'Could not restart the completed rollout. Maintenance remains enabled.\n' >&2
                return 3
            fi
            remove_record "$gate" "$journal" && rm -f -- "$permit"
            return
        fi
    elif [[ -f $gate ]]; then
        read -r previous <"$gate" || return
        candidate=
        mode=initial
        gate_value=$previous
    else
        return 0
    fi

    [[ -z $previous ]] || dataset_path "$previous" || fail 'Invalid rollback dataset.' || return
    if ! { keep_maintenance "$gate_value" &&
        stop_if_installed nba-app.service &&
        stop_if_installed nba-replica.service; }; then
        fail 'Rollback could not stop the active services. Maintenance remains enabled.'
        return 1
    fi
    if [[ -n $candidate && -s $candidate/db/nba.db ]]; then
        snapshot failed "$candidate" || echo 'Could not verify an off-instance copy of the failed candidate. Retaining the local dataset.' >&2
    elif [[ -n $candidate ]]; then
        rm -rf -- "$candidate" || return
    fi
    if [[ -n $previous ]]; then
        switch_link "$previous" "$live" || return
        if ! start_origin "$previous"; then
            printf 'Rollback could not start the previous origin. Maintenance remains enabled.\n' >&2
            return 3
        fi
        if ! start_tunnel; then
            keep_maintenance "$gate_value" || return
            printf 'Rollback could not start the previous connector. Maintenance remains enabled.\n' >&2
            return 3
        fi
        printf 'Previous dataset and release restarted.\n' >&2
    else
        remove_record "$live" || return
        printf 'Interrupted first %s deploy. Retry with the original INIT_DB, RESTORE_DB or RESTORE_REPLICA option.\n' "$mode" >&2
    fi
    remove_record "$gate" "$journal" && rm -f -- "$permit"
}

rollback() {
    local result=$?
    trap - EXIT
    if (( result != 0 )); then recover || echo 'Rollback needs operator attention. The rollout record was retained.' >&2; fi
    rm -rf -- "$work"
    exit "$result"
}

verify_dump() {
    local token_file=$1 code
    code=$( { printf 'Authorization: Bearer '; cat "$token_file"; printf '\n'; } |
        curl -fsS --max-time 45 -H @- -o "$work/http-dump.db" -w '%{http_code}' http://127.0.0.1:8080/api/admin/dump) || return
    [[ $code == 200 ]] && valid_snapshot "$work/http-dump.db"
}

prune_generations() {
    local active=$1 previous=$2 dataset release referenced retained
    [[ ! -e $journal && ! -e $gate ]] || return 0
    for dataset in "$store"/datasets/*; do
        dataset_path "$dataset" || continue
        [[ $dataset != "$active" && $dataset != "$previous" && -s $dataset/recovery ]] || continue
        rm -rf -- "$dataset" || return
    done
    for release in /opt/nba-sim/releases/*; do
        [[ $release =~ ^/opt/nba-sim/releases/[a-f0-9]{64}$ ]] || continue
        referenced=false
        for retained in "$store"/datasets/*; do
            if [[ $(readlink "$retained/release" 2>/dev/null || true) == "$release" ]]; then referenced=true; fi
        done
        if [[ $referenced == false ]]; then rm -rf -- "$release" || return; fi
    done
}

deploy() {
    local release=$1 mode=$2 source=$3 undo_key=$4 id=$5 request=$6 expected=$7
    local previous epoch candidate origin_fingerprint replica_fingerprint recovery_status readiness=production
    [[ $id =~ $uuid_pattern && $request =~ ^[a-f0-9]{64}$ ]]
    bash "$release/host/validate-release.sh" "$release" linux/arm64
    mount_data
    recovery_status=0
    recover || recovery_status=$?
    if (( recovery_status != 0 )); then
        if (( recovery_status != 3 )) || [[ $mode != snapshot && $mode != replica ]] ||
            [[ -f $store/completed/$id ]]; then
            return "$recovery_status"
        fi
        printf 'Previous service readiness failed. Checking the explicit restore before replacing the rollout record.\n' >&2
    fi
    if [[ -f $store/completed/$id ]]; then
        mapfile -t receipt <"$store/completed/$id"
        [[ ${receipt[0]} == "$request" ]] || fail 'DEPLOY_ID already belongs to a different deployment.'
        printf 'Deploy %s already completed. Active replica epoch at completion %s\n' "$id" "${receipt[1]}"
        return
    fi
    previous=$(readlink "$live" || true)
    [[ -z $previous ]] || dataset_path "$previous"
    epoch=${previous##*/}
    if [[ -n $expected || $mode == snapshot || $mode == replica ]]; then
        [[ ${epoch:-none} == "$expected" ]] ||
            fail "Restore was refused because the live epoch is ${epoch:-none}, expected $expected."
    fi
    case $mode in
        keep)
            [[ -n $previous ]] || fail 'No previous database. Retry with the original INIT_DB, RESTORE_DB or RESTORE_REPLICA option.'
            [[ -s $previous/db/nba.db ]] || fail 'The live database is missing. Restore a verified backup.'
            if [[ -f $previous/isolated ]]; then readiness=isolated; fi
            ;;
        init)
            [[ -z $previous ]] || fail 'A database already exists.'
            readiness=isolated
            ;;
        snapshot)
            [[ $source =~ ^releases/restore-([a-f0-9]{64})\.db$ ]]
            local digest=${BASH_REMATCH[1]}
            aws_cli s3 cp --only-show-errors "s3://$BACKUP_BUCKET/$source" "$work/restore.db"
            printf '%s  %s\n' "$digest" "$work/restore.db" | sha256sum -c
            valid_snapshot "$work/restore.db"
            if [[ -n $undo_key ]]; then
                [[ $undo_key =~ ^releases/undo-([a-f0-9]{64})\.tar\.gz$ ]]
                digest=${BASH_REMATCH[1]}
                aws_cli s3 cp --only-show-errors "s3://$BACKUP_BUCKET/$undo_key" "$work/restore.undo.tar.gz"
                printf '%s  %s\n' "$digest" "$work/restore.undo.tar.gz" | sha256sum -c
            fi
            ;;
        replica)
            [[ $source =~ $uuid_pattern && $epoch != "$source" ]]
            replica_config "$work/missing.db" "$source" >"$work/restore.yml"
            "$release/litestream" restore -config "$work/restore.yml" -o "$work/restore.db" "$work/missing.db"
            valid_snapshot "$work/restore.db"
            ;;
        *) return 2 ;;
    esac
    read_secret admin-token
    read_secret tunnel-token
    epoch=$(cat /proc/sys/kernel/random/uuid)
    candidate=$store/datasets/$epoch
    staged=$candidate
    trap 'rm -rf -- "$work"; if [[ ! -f $journal ]] || ! grep -Fxq -- "$staged" "$journal"; then rm -rf -- "$staged"; fi' EXIT
    install -d -m 0755 "$candidate"
    install -d -m 0700 -o nba-sim -g nba-sim "$candidate/db" "$candidate/undo"
    install -d -m 0700 "$candidate/credentials"
    install -m 0600 "$work/admin-token" "$candidate/credentials/admin-token.pending"
    install -m 0600 "$work/tunnel-token" "$candidate/credentials/tunnel-token"
    od -An -tx1 -N32 /dev/urandom | tr -d ' \n' >"$candidate/credentials/admin-token"
    ln -s -- "$release" "$candidate/release"
    replica_config "$candidate/db/nba.db" "$epoch" >"$candidate/litestream.yml"
    chmod 0644 "$candidate/litestream.yml"
    if [[ $readiness == isolated ]]; then touch "$candidate/isolated"; fi

    if [[ $mode == snapshot || $mode == replica ]]; then
        install -m 0600 "$work/restore.db" "$candidate/db/nba.db"
        python3 "$checkpoint" install "$candidate/db/nba.db" "$candidate/undo" "$work/restore.undo.tar.gz"
    fi

    persist "$journal" "$previous" "$candidate" "$id" "$request" "$mode"
    trap rollback EXIT
    persist "$gate" maintenance
    stop_if_installed nba-tunnel.service
    stop_if_installed nba-app.service
    if [[ -n $previous ]]; then
        if ! wait_for_replica "$previous" 15; then
            echo 'Prior replica flush could not be confirmed. A verified predeploy checkpoint is required for a readable database.' >&2
        fi
    fi
    stop_if_installed nba-replica.service
    if [[ -n $previous ]]; then
        repair_dataset "$previous"
        if [[ -s $previous/db/nba.db ]] &&
            [[ $(sqlite_as_app -readonly "$previous/db/nba.db" "PRAGMA quick_check; PRAGMA foreign_key_check; SELECT name FROM sqlite_master WHERE type='table' AND name='Team';") == $'ok\nTeam' ]]; then
            snapshot predeploy "$previous"
        elif [[ $mode == snapshot || $mode == replica ]]; then
            printf 'Preserving the unreadable previous database on disk at %s.\n' "$previous" >&2
        else
            fail 'The previous database is unreadable.'
        fi
    fi
    case $mode in
        keep)
            copy_db "$previous/db/nba.db" "$candidate/db/nba.db"
            python3 "$checkpoint" install "$candidate/db/nba.db" "$candidate/undo" "$work/unavailable.tar.gz" \
                "$previous/undo" "$previous/db/.nba-snapshots"
            ;;
        init) sqlite_as_app "$candidate/db/nba.db" 'PRAGMA user_version=0;' ;;
    esac
    chown -R nba-sim:nba-sim "$candidate/db" "$candidate/undo"
    cp -R "$release/static" "$candidate/static"
    if [[ -n $previous && -d $previous/release/static/assets ]]; then
        cp -Rn "$previous/release/static/assets/." "$candidate/static/assets/"
    fi
    chmod -R a+rX "$candidate/static"
    install_units "$release"
    switch_link "$candidate" "$live"
    systemctl start nba-replica.service nba-app.service
    wait_for_app "$readiness"
    setpriv --reuid=nba-sim --regid=nba-sim --init-groups python3 "$checkpoint" prune "$candidate/db/nba.db" "$candidate/undo"
    wait_for_replica "$candidate" 50
    "$release/litestream" restore -config "$candidate/litestream.yml" -o "$work/replica.db" "$candidate/db/nba.db"
    valid_snapshot "$work/replica.db"
    copy_db "$candidate/db/nba.db" "$work/copies/live.db"
    origin_fingerprint=$(python3 "$checkpoint" fingerprint "$work/copies/live.db")
    replica_fingerprint=$(python3 "$checkpoint" fingerprint "$work/replica.db")
    [[ $origin_fingerprint == "$replica_fingerprint" ]] ||
        fail 'Restored replica does not match the candidate league.'
    verify_dump "$candidate/credentials/admin-token"
    snapshot rollout "$candidate"
    systemctl enable nba-replica.service nba-app.service nba-tunnel.service nba-backup.timer nba-replica-probe.timer
    systemctl start nba-backup.timer nba-replica-probe.timer
    systemctl stop nba-app.service
    start_tunnel
    keep_maintenance maintenance
    persist "$store/completed/$id" "$request" "$epoch"
    publish_admin_token "$candidate"
    systemctl restart nba-app.service
    wait_for_app "$readiness"
    verify_dump "$candidate/credentials/admin-token"
    if [[ $readiness == production ]]; then snapshot committed "$candidate"; fi
    start_tunnel
    remove_record "$gate" "$journal"
    rm -f -- "$permit"
    trap 'rm -rf -- "$work"' EXIT
    if [[ -n $previous ]]; then
        if ! switch_link "$previous" "$store/previous" || ! prune_generations "$candidate" "$previous"; then
            echo 'Deployment succeeded. Local generation retention needs attention.' >&2
        fi
    fi
    printf 'Active replica epoch %s\n' "$epoch"
}

case ${1:-} in
    deploy) shift; deploy "$@" ;;
    backup|nightly)
        [[ ! -f $journal && ! -f $gate ]] || fail 'A rollout needs recovery before taking a backup.'
        dataset=$(mounted_live)
        snapshot "${1/backup/manual}" "$dataset"
        ;;
    probe)
        [[ ! -f $journal && ! -f $gate ]] || exit 0
        dataset=$(mounted_live)
        wait_for_replica "$dataset" 35
        probe_key="replica/probes/${dataset##*/}"
        aws_cli s3api put-object --bucket "$BACKUP_BUCKET" --key "$probe_key" --body "$dataset/litestream.yml" >/dev/null
        aws_cli s3api get-object --bucket "$BACKUP_BUCKET" --key "$probe_key" "$work/probe" >/dev/null
        cmp "$dataset/litestream.yml" "$work/probe"
        metric ReplicaSyncSucceeded
        ;;
    resize)
        device=$(data_device)
        verify_mount "$device"
        resize2fs "$device"
        verify_mount "$device"
        df -hT "$store"
        ;;
    *) exit 2 ;;
esac
