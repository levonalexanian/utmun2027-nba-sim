#!/usr/bin/env bash
set -euo pipefail
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mise exec aqua:koalaman/shellcheck@0.12.0 -- shellcheck -x .cursor/install.sh infra/host/*.sh infra/scripts/*.sh infra/tests/*.sh
python3 -B infra/tests/test_operations.py

template=$(realpath infra/terraform/user-data.sh.tftpl)
cat >"$scratch/main.tf" <<EOF_TF
output "user_data" {
  value = templatefile("$template", {
    aws_region = "us-west-2"
    host_env = "AWS_REGION='us-west-2'\nBACKUP_BUCKET='nba-smoke'\nDATA_VOLUME='vol-0123'\nSECRET_PREFIX='/nba-sim/test'\nMETRIC_NAMESPACE='nba-sim/test'"
  })
}
EOF_TF
terraform -chdir="$scratch" init -backend=false >/dev/null
terraform -chdir="$scratch" apply -auto-approve -input=false >/dev/null
terraform -chdir="$scratch" output -raw user_data | bash -n

root=$scratch/root
units=$root/etc/systemd/system
mkdir -p "$units" "$root/usr/bin" "$root/usr/lib/systemd/system" "$root/var/lib/nba-sim/live/release/host"
cp infra/host/nba-* "$units/"
cp -L "$(command -v bash)" /usr/bin/test "$root/usr/bin/"
for command in nba-sim litestream cloudflared host/ops.sh; do
    install -m 0755 /dev/null "$root/var/lib/nba-sim/live/release/$command"
done
for unit in sysinit.target basic.target shutdown.target time-set.target time-sync.target timers.target \
    network.target network-online.target multi-user.target systemd-journald.socket local-fs.target \
    local-fs-pre.target systemd-remount-fs.service umount.target; do
    if [[ $unit == *.service || $unit == *.socket ]]; then
        cp "/usr/lib/systemd/system/$unit" "$root/usr/lib/systemd/system/"
    else
        printf '[Unit]\nDescription=Fixture %s\nDefaultDependencies=no\n' "$unit" >"$root/usr/lib/systemd/system/$unit"
    fi
done
systemd-analyze verify --root="$root" "$units"/nba-*
