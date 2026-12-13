# Demo recordings

The regular season recording covers days 1–8, the catalog, all ten leaderboards through rank 100, and selected profiles. The draft scenes share an opening board and a delta for pick one. The postseason recording includes every game linked from the bracket through day 214. Unrecorded routes return a demo 404.

## Refresh locally

Use the sanitized `day-214.db` from the project archive at `../local/conversations/01a26af8-f552-7130-b51e-2f006df4ce38/`. Ask the maintainer for that file if the local archive is unavailable. The checkpoint has no snapshot references. The capture checks the released 2026 Milwaukee–Clippers final before changing the separate opening league. Use fresh scratch copies for each run.

Run this from the repository root in Bash with two unused loopback ports. Set `TMPDIR` to your project-level scratch directory first.

```bash
(
  set -eu
  scratch=$(mktemp -d "${TMPDIR:?Set TMPDIR to the project scratch directory}/nba-record.XXXXXXXX")
  cp ../local/conversations/01a26af8-f552-7130-b51e-2f006df4ce38/day-214.db "$scratch/playoffs.db"
  echo "041289ae30d646fbb14f26c8aff203234315831a615f11c65f67dbfeceb15cc7  $scratch/playoffs.db" | sha256sum -c -
  make build-backend
  make db-fresh DB_PATH="$scratch/opening.db" SEED_CHECK_MODE=full
  export ADMIN_TOKEN=$(node -p 'crypto.randomUUID()')
  export BIND_ADDRESS=127.0.0.1 MIGRATIONS_DIR="$PWD/backend/migrations"
  start_league() {
    DB_PATH="$scratch/$1.db" SNAPSHOT_DIR="$scratch/$1-snapshots" PORT="$2" \
      ./backend/_build/default/src/bin/main.exe >"$scratch/$1.log" 2>&1 &
  }
  start_league opening 18739
  opening=$!
  start_league playoffs 18740
  playoffs=$!
  trap 'kill "$opening" "$playoffs" 2>/dev/null || true' EXIT
  for port in 18739 18740; do
    curl --retry 5 --retry-connrefused -fsS "http://127.0.0.1:$port/api/health"
  done
  kill -0 "$opening" "$playoffs"
  CAPTURE_ADMIN_TOKEN="$ADMIN_TOKEN" node frontend/src/api/fixtures/capture.mjs \
    http://127.0.0.1:18739 http://127.0.0.1:18740
  npm --prefix frontend test
)
```

The opening run assigns each pair of source teams to Las Vegas and Seattle in a fixed order regardless of the toss. It drafts both rounds, plays one week and records a popularity change. All three recordings must load and pass validation before any output is replaced.
