#!/usr/bin/env bash
set -euo pipefail
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/context"/{frontend/{dist,src,public,e2e},backend/api,backend/bin,infra/host,prisma/migrations/001}
cp .dockerignore "$scratch/context/"
cd "$scratch/context"
files=(backend/dune backend/api/league_api.mli backend/bin/static_open.c frontend/src/App.tsx frontend/e2e/scenario.ts frontend/public/icon.svg
       infra/host/ops.sh infra/host/checkpoint.py prisma/migrations/001/migration.sql)
touch "${files[@]}" frontend/.npmrc frontend/dist/old.js frontend/e2e/local.db frontend/src/.env.local backend/api/private.db \
    infra/host/notes infra/host/debug.sh prisma/migrations/001/old.sql
docker buildx build --output "type=local,dest=$scratch/out" -f - . <<'DOCKER'
FROM scratch
COPY backend/ /backend/
COPY frontend/ /frontend/
COPY infra/host/ /infra/host/
COPY prisma/migrations/ /prisma/migrations/
DOCKER
diff -u <(printf '%s\n' "${files[@]}" | sort) <(find "$scratch/out" -type f -printf '%P\n' | sort)
