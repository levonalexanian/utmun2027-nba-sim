#!/usr/bin/env bash
set -euo pipefail
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
if [[ $# == 0 ]]; then
    PLATFORM=linux/arm64 infra/scripts/release.sh "$scratch/release.tgz"
fi
mkdir "$scratch/release"
tar -xzf "${1:-$scratch/release.tgz}" -C "$scratch/release"
chmod 0755 "$scratch/release"
infra/host/validate-release.sh "$scratch/release" linux/arm64
docker run --rm --platform linux/arm64 -v "$scratch/release:/release:ro,Z" \
    amazonlinux:2023@sha256:386e13524bda53c8d004bb94298afa46ed683b5af2ffbda75f73912de14d6fb9 bash -euo pipefail -c '
        dnf install -y libev sqlite shadow-utils util-linux >/dev/null
        useradd --system --no-create-home nba-sim
        export DB_PATH=/tmp/smoke.db MIGRATIONS_DIR=/release/migrations STATIC_DIR=/release/static
        export BIND_ADDRESS=127.0.0.1 APP_ENV=production REQUEST_LOG=0
        export ADMIN_TOKEN=isolated-smoke-token-for-ci-only
        runuser -u nba-sim -- /release/nba-sim >/tmp/app.log 2>&1 &
        app=$!
        trap '\''kill "$app" 2>/dev/null || true; cat /tmp/app.log'\'' EXIT
        for attempt in {1..30}; do
            if curl -fsS http://127.0.0.1:8080/api/teams > /tmp/teams 2>/dev/null; then break; fi
            kill -0 "$app" 2>/dev/null || exit 1
            sleep 1
        done
        [[ $(cat /tmp/teams) == "{\"teams\":[]}" ]]
        curl -fsS http://127.0.0.1:8080/ >/tmp/index
        asset=$(sed -nE '\''s@.*src="(/assets/[A-Za-z0-9_.-]+\.js)".*@\1@p'\'' /tmp/index)
        [[ $(curl -fsS -o /dev/null -w "%{content_type}" "http://127.0.0.1:8080$asset") == *javascript* ]]
        printf "Authorization: Bearer %s\n" "$ADMIN_TOKEN" |
            curl -fsS -H @- http://127.0.0.1:8080/api/admin/dump -o /tmp/dump.db
        [[ $(sqlite3 /tmp/dump.db "PRAGMA quick_check;") == ok ]]
        /release/cloudflared --version
        /release/litestream version
    '
