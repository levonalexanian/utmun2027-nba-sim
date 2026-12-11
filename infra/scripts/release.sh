#!/usr/bin/env bash
set -euo pipefail
platform=${PLATFORM:-linux/arm64}
case $platform in
    linux/arm64|linux/amd64) ;;
    *) printf 'Unsupported release platform: %s\n' "$platform" >&2; exit 1 ;;
esac
bundle=${1:-${ARTIFACT_DIR:-../local/releases}/nba-sim-${platform#linux/}.tar.gz}
directory=$(dirname -- "$bundle")
mkdir -p -- "$directory"
work=$(mktemp -d)
staged=$(mktemp "$directory/.nba-release-XXXXXXXX")
trap 'rm -rf -- "$work"; rm -f -- "$staged"' EXIT
docker buildx build --platform "$platform" --output "type=local,dest=$work/release" -f infra/Dockerfile .
infra/host/validate-release.sh "$work/release" "$platform"
tar -czf "$staged" -C "$work/release" .
mv -Tf -- "$staged" "$bundle"
printf 'Built %s release at %s\n' "$platform" "$bundle"
