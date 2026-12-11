#!/usr/bin/env bash
set -euo pipefail
bundle=$1
platform=${PLATFORM:-linux/arm64}
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p -- "$(dirname "$bundle")"
docker buildx build --platform "$platform" --output "type=local,dest=$work/release" -f infra/Dockerfile .
tar -czf "$work/release.tgz" -C "$work/release" .
cp -- "$work/release.tgz" "$bundle"
printf 'Built %s release at %s\n' "$platform" "$bundle"
