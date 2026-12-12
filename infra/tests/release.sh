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
            if curl --max-time 2 -fsS http://127.0.0.1:8080/api/health > /tmp/health 2>/dev/null; then break; fi
            kill -0 "$app" 2>/dev/null || exit 1
            sleep 1
        done
        [[ $(cat /tmp/health) == "{\"status\":\"ok\"}" ]]
        [[ $(curl --max-time 5 -sS -o /tmp/teams -w "%{http_code}" http://127.0.0.1:8080/api/teams) == 503 ]]
        grep -q "\"code\":\"UNAVAILABLE\"" /tmp/teams
        curl --max-time 5 -fsS http://127.0.0.1:8080/ >/tmp/index
        asset=$(sed -nE '\''s@.*src="(/assets/[A-Za-z0-9_.-]+\.js)".*@\1@p'\'' /tmp/index)
        [[ $(curl --max-time 5 -fsS -o /dev/null -w "%{content_type}" "http://127.0.0.1:8080$asset") == *javascript* ]]
        code=$(printf "Authorization: Bearer %s\n" "$ADMIN_TOKEN" |
            curl --max-time 45 -fsS -H @- http://127.0.0.1:8080/api/admin/dump -o /tmp/dump.db -w "%{http_code}")
        [[ $code == 200 && -s /tmp/dump.db ]]
        [[ $(sqlite3 -readonly -bail /tmp/dump.db "PRAGMA quick_check; SELECT count(*) FROM Team;") == "$(printf "ok\n0")" ]]
        history=$(sqlite3 -readonly -bail /tmp/dump.db "SELECT migration_name FROM _prisma_migrations WHERE finished_at IS NOT NULL ORDER BY migration_name")
        [[ $history == "$(for dir in /release/migrations/*/; do basename "$dir"; done)" ]]
        /release/cloudflared --version
        /release/litestream version
    '
