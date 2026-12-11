#!/usr/bin/env bash
set -euo pipefail
umask 077
export AWS_PAGER=
export AWS_RETRY_MODE=standard
export AWS_MAX_ATTEMPTS=4
set -a
source /etc/nba-sim/host.env
set +a

store=/var/lib/nba-sim
live=$store/live
exec 9>/run/lock/nba-sim
flock 9
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
chmod 0711 "$work"
install -d -m 0700 -o nba-sim -g nba-sim "$work/copies"

aws_cli() {
    aws --cli-connect-timeout 5 --cli-read-timeout 60 "$@"
}

mount_data() {
    local device uuid attempt fstab
    install -d -m 0755 "$store"
    for ((attempt = 0; attempt < 45; attempt++)); do
        device=$(lsblk -dnro PATH,SERIAL | awk -v serial="${DATA_VOLUME//-/}" '$2 == serial {print $1}')
        [[ -b $device ]] && break
        sleep 2
    done
    [[ -b $device ]]
    if ! mountpoint -q "$store"; then
        if [[ -z $(wipefs --noheadings -o TYPE "$device") ]]; then
            mkfs.ext4 -q "$device"
        fi
        [[ $(blkid -s TYPE -o value "$device") == ext4 ]]
        uuid=$(blkid -s UUID -o value "$device")
        fstab=$(mktemp /etc/fstab.nba-XXXXXXXX)
        awk -v target="$store" '$2 != target' /etc/fstab >"$fstab"
        printf 'UUID=%s %s ext4 defaults,nofail 0 2\n' "$uuid" "$store" >>"$fstab"
        chmod --reference=/etc/fstab "$fstab"
        mv -Tf -- "$fstab" /etc/fstab
        systemctl daemon-reload
        mount "$store"
    fi
    [[ $(findmnt -n -o UUID -M "$store") == "$(blkid -s UUID -o value "$device")" ]]
    rpm -q sqlite libev openssl-libs util-linux >/dev/null || dnf install -y sqlite libev openssl-libs util-linux
    install -d -m 0755 "$store/datasets"
}

sqlite_as_app() {
    setpriv --reuid=nba-sim --regid=nba-sim --init-groups sqlite3 -batch -bail "$@"
}

valid_snapshot() {
    [[ -s $1 && $(sqlite3 -batch -bail -readonly "file:$1?immutable=1" 'PRAGMA quick_check;') == ok ]]
}

copy_db() {
    sqlite_as_app -readonly "$1" ".timeout 5000" ".backup '$2'" && valid_snapshot "$2"
}

snapshot() {
    local label=$1 file=$work/copies/checkpoint.db key
    mountpoint -q "$store"
    [[ -s $live/db/nba.db ]]
    rm -f -- "$file"
    copy_db "$live/db/nba.db" "$file"
    key="snapshots/$(date -u +%Y%m%dT%H%M%S%NZ)-$(cat /proc/sys/kernel/random/uuid)-$label.db"
    aws_cli s3 cp --only-show-errors "$file" "s3://$BACKUP_BUCKET/$key"
    printf 'Uploaded %s\n' "$key"
    if [[ $label == nightly ]]; then
        aws_cli cloudwatch put-metric-data --namespace "$METRIC_NAMESPACE" --metric-name SnapshotUploaded --value 1
    fi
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
      endpoint: https://s3.dualstack.$AWS_REGION.amazonaws.com
      force-path-style: true
      sync-interval: 5s
YAML
}

switch_live() {
    rm -f -- "$store/.live-next" &&
        ln -s -- "$1" "$store/.live-next" &&
        mv -Tf -- "$store/.live-next" "$live"
}

install_units() {
    install -m 0644 "$1"/host/nba-* /etc/systemd/system/ && systemctl daemon-reload
}

read_secret() {
    local name=$1
    aws_cli ssm get-parameter --name "$SECRET_PREFIX/$name" --with-decryption \
        --query Parameter.Value --output text >"$work/$name"
    [[ -s $work/$name ]]
}

wait_for_app() {
    local attempt
    for ((attempt = 0; attempt < 20; attempt++)); do
        if curl -fsS --max-time 2 http://127.0.0.1:8080/api/teams >/dev/null 2>&1 &&
            curl -fsS --max-time 2 http://127.0.0.1:8080/ >/dev/null 2>&1; then
            return 0
        fi
        sleep 1
    done
    journalctl -u nba-app.service -n 20 --no-pager >&2
    return 1
}

stop_if_installed() {
    local unit=$1
    if [[ -f /etc/systemd/system/$unit ]]; then systemctl stop "$unit"; fi
}

rollback() {
    local result=$?
    trap - EXIT
    set +e
    if (( result != 0 )); then
        stop_if_installed nba-tunnel.service
        stop_if_installed nba-app.service
        stop_if_installed nba-replica.service
        if [[ -n $previous ]]; then
            if switch_live "$previous" && [[ -x $previous/release/nba-sim ]] &&
                install_units "$previous/release" &&
                systemctl start nba-replica.service nba-app.service && wait_for_app; then
                rm -f -- "$store/deploying"
                systemctl start nba-tunnel.service
                printf 'Previous dataset and release restarted.\n' >&2
            fi
        else
            rm -f -- "$live"
        fi
    fi
    rm -rf -- "$work"
    exit "$result"
}

deploy() {
    local release=$1 mode=$2 source=${3:-} epoch candidate name
    mount_data
    read_secret admin-token
    read_secret tunnel-token
    previous=$(readlink "$live" || true)
    if [[ -f $store/deploying ]]; then
        read -r previous <"$store/deploying"
    fi
    [[ -z $previous || $previous == "$store/datasets/"* ]]
    if [[ -n $previous && ! -s $previous/db/nba.db ]]; then
        case $mode in
            snapshot|replica) previous= ;;
            *) echo 'The recorded database is missing. Restore a backup.' >&2; return 1 ;;
        esac
    fi
    case $mode in
        keep) [[ -n $previous ]] || { echo 'No previous database. Use INIT_DB=1 or restore a backup.' >&2; return 1; } ;;
        init) [[ -z $previous ]] || { echo 'A database already exists.' >&2; return 1; } ;;
        snapshot)
            [[ $source =~ ^releases/restore-[a-f0-9]{64}\.db$ ]]
            aws_cli s3 cp --only-show-errors "s3://$BACKUP_BUCKET/$source" "$work/restore.db"
            valid_snapshot "$work/restore.db"
            ;;
        replica)
            [[ $source =~ ^[a-f0-9-]{36}$ && $previous != "$store/datasets/$source" ]]
            replica_config "$work/missing.db" "$source" >"$work/restore.yml"
            "$release/litestream" restore -config "$work/restore.yml" -o "$work/restore.db" "$work/missing.db"
            valid_snapshot "$work/restore.db"
            ;;
        *) return 2 ;;
    esac
    epoch=$(cat /proc/sys/kernel/random/uuid)
    candidate=$store/datasets/$epoch
    install -d -m 0755 "$candidate"
    install -d -m 0700 -o nba-sim -g nba-sim "$candidate/db"
    ln -s -- "$release" "$candidate/release"
    replica_config "$candidate/db/nba.db" "$epoch" >"$candidate/litestream.yml"
    chmod 0644 "$candidate/litestream.yml"

    printf '%s\n' "$previous" >"$store/.deploying-next"
    mv -Tf -- "$store/.deploying-next" "$store/deploying"
    trap rollback EXIT
    stop_if_installed nba-tunnel.service
    stop_if_installed nba-app.service
    stop_if_installed nba-replica.service
    if [[ -n $previous ]]; then
        switch_live "$previous"
        if [[ $(sqlite_as_app -readonly "$previous/db/nba.db" 'PRAGMA quick_check;') == ok ]]; then
            snapshot predeploy
        elif [[ $mode == snapshot || $mode == replica ]]; then
            printf 'Preserving the unreadable previous database on disk at %s.\n' "$previous" >&2
        else
            return 1
        fi
    fi
    case $mode in
        keep) copy_db "$previous/db/nba.db" "$candidate/db/nba.db" ;;
        init) sqlite_as_app "$candidate/db/nba.db" 'PRAGMA user_version=0;' ;;
        snapshot|replica) install -m 0600 -o nba-sim -g nba-sim "$work/restore.db" "$candidate/db/nba.db" ;;
    esac
    for name in admin-token tunnel-token; do
        install -m 0600 "$work/$name" "/etc/nba-sim/$name.next"
        mv -Tf -- "/etc/nba-sim/$name.next" "/etc/nba-sim/$name"
    done
    install_units "$release"
    switch_live "$candidate"
    systemctl start nba-replica.service nba-app.service
    wait_for_app
    "$release/litestream" sync -wait -socket /run/nba-replica/control.sock "$candidate/db/nba.db"
    "$release/litestream" restore -config "$candidate/litestream.yml" -o "$work/replica.db" "$candidate/db/nba.db"
    valid_snapshot "$work/replica.db"
    snapshot rollout
    systemctl enable nba-replica.service nba-app.service nba-tunnel.service nba-backup.timer
    systemctl start nba-backup.timer
    rm -f -- "$store/deploying"
    trap 'rm -rf -- "$work"' EXIT
    printf 'Active replica epoch %s\n' "$epoch"
    systemctl start nba-tunnel.service
}

case ${1:-} in
    deploy) deploy "$2" "$3" "${4:-}" ;;
    backup) snapshot nightly ;;
    *) exit 2 ;;
esac
