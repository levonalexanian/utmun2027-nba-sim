#!/usr/bin/env bash
set -euo pipefail

release=$1
platform=$2
case $platform in
    linux/arm64) elf_machine=b700 ;;
    linux/amd64) elf_machine=3e00 ;;
    *) printf 'Unsupported release platform: %s\n' "$platform" >&2; exit 1 ;;
esac
if [[ $(cat "$release/platform") != "$platform" ]]; then
    printf 'Release must declare %s.\n' "$platform" >&2
    exit 1
fi
for binary in nba-sim cloudflared litestream; do
    path=$release/$binary
    if [[ ! -f $path || ! -x $path ||
        $(od -An -tx1 -N6 "$path" | tr -d ' \n') != 7f454c460201 ||
        $(od -An -tx1 -j18 -N2 "$path" | tr -d ' \n') != "$elf_machine" ]]; then
        printf 'Release %s is missing or is not a %s ELF executable.\n' "$binary" "$platform" >&2
        exit 1
    fi
done
for file in static/index.html host/ops.sh host/checkpoint.py host/validate-release.sh \
    host/nba-app.service host/nba-replica.service host/nba-tunnel.service \
    host/nba-backup.service host/nba-backup.timer host/nba-replica-probe.service host/nba-replica-probe.timer; do
    [[ -s $release/$file ]] || { printf 'Release is missing %s.\n' "$file" >&2; exit 1; }
done
shopt -s nullglob
migrations=("$release"/migrations/*/migration.sql)
(( ${#migrations[@]} > 0 )) || { echo 'Release is missing database migrations.' >&2; exit 1; }
