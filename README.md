# UTMUN 2027 NBA Simulation

The NBA Simulation for the UTMUN 2027 NBA Committee. It handles the simulation logic of the committee's teams: their rosters, their drafts, their games, and the standings.

## Layout

| Folder | What it is |
|---|---|
| `frontend/` | The web app: React, TypeScript, Tailwind (Vite). |
| `backend/` | The OCaml server (Dream). `lib/sim.ml` holds the simulation logic; `migrate/` applies the database migrations. |
| `prisma/` | The SQLite schema and migrations (Prisma). The backend applies them at start. |
| `infra/terraform/` | AWS: one small EC2, and an S3 bucket of database snapshots. |

## Getting started

`mise.toml` pins every tool. With [mise](https://mise.jdx.dev) installed:

```sh
mise trust
mise install      # Node, opam, Terraform, tflint, AWS CLI, gh
mise run setup    # OCaml 5.3.0 in a local switch (_opam/), then make install
make help         # list the commands
make dev          # backend on :8080, frontend on :5173
```

After each session, `make db-dump` downloads a snapshot of the database into `local/dumps/`.
