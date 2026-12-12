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
for file in static/index.html host/ops.sh host/checkpoint.py host/validate-release.sh \
    host/nba-app.service host/nba-replica.service host/nba-tunnel.service \
    host/nba-backup.service host/nba-backup.timer host/nba-replica-probe.service host/nba-replica-probe.timer; do
    [[ -f $release/$file && -s $release/$file ]] || { printf 'Release is missing %s.\n' "$file" >&2; exit 1; }
done
[[ -x $release/host/ops.sh ]] || { echo 'host/ops.sh must be executable.' >&2; exit 1; }
shopt -s nullglob
migrations=("$release"/migrations/*/)
(( ${#migrations[@]} > 0 )) || { echo 'Release is missing database migrations.' >&2; exit 1; }
for directory in "${migrations[@]}"; do
    sql=${directory}migration.sql
    [[ -f $sql && -s $sql && -r $sql ]] || { printf 'Invalid migration %s\n' "$sql" >&2; exit 1; }
done
python3 - "$release" "$elf_machine" <<'PY'
import json
import os
from pathlib import Path
import struct
import sys

release = Path(sys.argv[1])
machine = int.from_bytes(bytes.fromhex(sys.argv[2]), "little")


def executable(path):
    if not path.is_file() or not os.access(path, os.X_OK):
        return False
    with path.open("rb") as binary:
        size = path.stat().st_size
        if size < 64:
            return False
        ident, kind, arch, version, entry, offset, _, _, header, stride, count, *_ = struct.unpack(
            "<16sHHIQQQI6H", binary.read(64)
        )
        if (ident[:7] != b"\x7fELF\x02\x01\x01" or arch != machine or version != 1
                or kind not in (2, 3) or header != 64 or stride != 56
                or offset < header or offset + stride * count > size):
            return False
        binary.seek(offset)
        loaded = False
        for _ in range(count):
            segment, flags, start, address, _, length, memory, _ = struct.unpack("<II6Q", binary.read(stride))
            if start + length > size or (segment == 1 and memory < length):
                return False
            if segment == 1 and flags & 1 and address <= entry < address + length:
                loaded = True
        return loaded


for name in ("nba-sim", "litestream", "cloudflared"):
    if not executable(release / name):
        sys.exit(f"Invalid release executable: {name}")
static = release / "static"
manifest = json.loads((static / ".vite/manifest.json").read_text())
if manifest["index.html"]["file"] not in (static / "index.html").read_text():
    sys.exit("Index does not match build manifest")
for chunk in manifest.values():
    for dependency in chunk.get("imports", []) + chunk.get("dynamicImports", []):
        if dependency not in manifest:
            sys.exit(f"Missing manifest entry: {dependency}")
    for name in [chunk["file"], *chunk.get("css", []), *chunk.get("assets", [])]:
        asset = static / name
        if not asset.is_file() or not asset.stat().st_size:
            sys.exit(f"Missing bundled asset: {name}")
PY
