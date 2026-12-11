# UTMUN 2027 NBA Simulation

The NBA Simulation for the UTMUN 2027 NBA Committee. It handles the simulation logic of the committee's teams: their rosters, their drafts, their games, and the standings.

## Layout

| Folder | What it is |
|---|---|
| `frontend/` | The web app: React, TypeScript, Tailwind (Vite). |
| `backend/` | The OCaml server (Dream). `lib/sim.ml` holds the simulation logic; `migrate/` applies the database migrations. |
| `prisma/` | The SQLite schema and migrations (Prisma). The backend applies them at start. |
| `infra/` | Cloudflare Tunnel and caching, a small AWS Graviton origin, and continuous SQLite replication and nightly S3 backups. |

## Getting started

`mise.toml` pins every tool. With [mise](https://mise.jdx.dev) installed:

```sh
mise trust
mise install      # Node, Python, opam, Terraform, tflint, AWS CLI, gh
mise run setup    # OCaml 5.3.0 in a local switch (_opam/), then make install
make help         # list the commands
make dev          # backend on :8080, frontend on :5173
```

`make db-dump` downloads an admin snapshot into the project-level artifact directory. Set `APP_URL` and `ADMIN_TOKEN` for a different instance.

## Hosting

The production origin serves the Vite build and API through Cloudflare. See [hosting and operations](docs/infra.md) for the cost audit, setup, and recovery runbook. Use `make tf-validate` for offline Terraform checks. Once the stack is provisioned, `make release && make deploy` builds and rolls out an ARM64 bundle. `make backup` takes an immediate S3 snapshot and `make restore` downloads and verifies a backup locally.
