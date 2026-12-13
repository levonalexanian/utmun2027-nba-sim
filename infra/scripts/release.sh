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
staged=
trap 'rm -rf -- "$work"; if [[ -n $staged ]]; then rm -f -- "$staged"; fi' EXIT
staged=$(mktemp "$directory/.nba-release-XXXXXXXX")
docker buildx build --platform "$platform" --output "type=local,dest=$work/release" -f infra/Dockerfile .
chmod 0755 "$work/release"
infra/host/validate-release.sh "$work/release" "$platform"
tar -czf "$staged" -C "$work/release" .
mv -Tf -- "$staged" "$bundle"
printf 'Built %s release at %s\n' "$platform" "$bundle"
