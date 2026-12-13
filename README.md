# UTMUN 2027 NBA Simulation

The UTMUN 2027 NBA Committee simulation serves league state and League Office workflows through its [HTTP API](docs/api.md). The [simulation engine](docs/simulation.md) runs the committee's seasons, drafts, and games. The [browser app](frontend/README.md) gives delegates read-only league pages at `/`, the dais controls at `/office`, and the room a projector view at `/screen/standings`.

## Layout

| Folder | What it is |
|---|---|
| `frontend/` | The React, TypeScript, and Tailwind web app, built with Vite. |
| `backend/` | The OCaml server. `api/` handles HTTP, `engine/` runs the simulation, and `migrate/` applies Prisma migrations at startup. |
| `prisma/` | The SQLite [schema and migrations](prisma/README.md) and the [opening seed data](prisma/seed/README.md). |
| `infra/` | Cloudflare Tunnel and caching, a small AWS Graviton origin, and continuous SQLite replication and nightly S3 backups. |

## Getting started

`mise.toml` pins the project tools, including Node.js 26 LTS for the frontend and database tooling. On Ubuntu, install the native dependencies before running [mise](https://mise.jdx.dev). The same packages are listed in the [workspace setup script](.cursor/install.sh).

```sh
sudo apt-get update
sudo apt-get install bash bubblewrap psmisc build-essential ca-certificates curl git m4 make pkg-config unzip xz-utils \
  libev-dev libgmp-dev libsqlite3-dev libssl-dev sqlite3
```

On Fedora 43, install the corresponding development packages. Keep `curl-minimal` if it is already installed, omitting `curl` below.

```sh
sudo dnf install bubblewrap psmisc gcc gcc-c++ glibc-devel make m4 patch diffutils findutils which git curl \
  ca-certificates pkgconf-pkg-config tar gzip bzip2 xz unzip libev-devel gmp-devel sqlite-devel openssl-devel sqlite
```

From the repository root on either system, activate the pinned tools in Bash. In other shells, prefix Make commands with `mise exec --`.

```sh
mise trust
mise install
eval "$(mise activate bash --shims)"
mise run setup
make db-migrate
make db-seed
make dev
```

For app-only development, use `mise run setup app` to skip the Terraform plugin downloads.

`mise run setup` creates an OCaml 5.3.0 switch in `_opam/` and installs the locked backend dependencies and project tools. Use `make help` to list commands. With `make dev` running, open `http://127.0.0.1:5173` and run `curl --fail http://127.0.0.1:5173/api/status`. A fresh league returns HTTP 200 with `seasonYear: 2026` and phase `EXPANSION_DRAFT`.

The loopback development token defaults to `dev`. To expose Vite on a test network, set `DEV_ALLOW_NETWORK=1`, `DEV_HOST=0.0.0.0`, and a disposable `ADMIN_TOKEN` of at least 32 characters from `A–Z`, `a–z`, `0–9`, or `._~-` (for example, generate one with `openssl rand -hex 32`). Network development serves public reads only, over plain HTTP. Use a trusted isolated network and keep production credentials out of development. Use loopback for League Office. Set `PORT` and `DEV_PORT` to override the backend and Vite ports.

Run `make check` for the full suite. `make check-frontend` runs ESLint with zero warnings, checks Prettier formatting, runs the tests, and type-checks the production build. Run `npm --prefix frontend run format` to apply Prettier's changes.

`make check-backend` includes `dune build @fmt`. Dune treats enabled OCaml warnings as errors in every profile, including release. The build excludes the following warnings.

- 4 allows intentional fallback branches to keep handling variants when they gain constructors.
- 40 allows type-directed selection of constructors and record fields from another module.
- 41 allows inferred choices where multiple types have the same field or constructor name.
- 42 omits compatibility warnings for type-directed disambiguation on OCaml versions older than the pinned compiler.
- 44 allows local opens to shadow identifiers, such as operators in database expressions.
- 45 allows local opens to expose overlapping constructor and field names.
- 70 allows executable, test and internal modules to omit a separate interface file.

Keep savepoints local to their migration file. The backend owns the outer transaction and rejects SQL that tries to start, commit, or roll back that transaction. It validates migration history and checks foreign keys before committing an upgrade.

`make db-dump` writes a private admin dump under project-level `local/secrets/dumps/`. Set `DUMP_DIR` to choose another destination. Export the target's `ADMIN_TOKEN` from its private credential file before running `make db-dump APP_URL=https://nba.example.org`. Remote URLs require HTTPS. Loopback URLs can use HTTP.

The [repository ruleset](.github/rulesets/ci-passed.json) specifies merge commits, a pull request, and successful CI, TruffleHog and CodeQL jobs against current main. Wait for the named jobs to run on a PR before requiring them. A successful analysis job does not itself enforce an alert severity threshold. An administrator can import it from **Settings → Rules → Rulesets → New ruleset → Import a ruleset** on first setup. When the JSON changes, update the existing active ruleset through settings or the Rulesets API. Check its live configuration without changing it with the following commands. [GitHub ruleset management](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/managing-rulesets-for-a-repository)

```sh
ruleset_id=$(gh api 'repos/{owner}/{repo}/rulesets' --jq '.[] | select(.name == "ci-passed") | .id')
gh api "repos/{owner}/{repo}/rulesets/$ruleset_id" |
  jq -e --slurpfile expected .github/rulesets/ci-passed.json '
    def policy:
      {name, enforcement, target, bypass_actors, conditions, rules}
      | .rules |= (sort_by(.type) | map(
          if .type == "required_status_checks" then
            .parameters |= (.do_not_enforce_on_create //= false | .required_status_checks |= sort_by(.context))
          else . end));
    policy == ($expected[0] | policy)'
```

Run `mise run lint-workflows` to test the CI policy locally. Update the Node version in `mise.toml` and the pinned frontend image in `infra/Dockerfile` together.

## Hosting

The production origin serves the Vite build and API through Cloudflare. Run `make install-terraform` to initialize providers and plugins before running the credential-free `make tf-validate`. For the first deployment, prepare the full opening database with private season seeds and pass it as `RESTORE_DB` with `EXPECTED_EPOCH=none` on an empty origin. Follow the [provisioning runbook](docs/infra.md#provision-and-deploy).

For subsequent deployments, `make release && make deploy` builds and rolls out an ARM64 bundle. `make backup` takes an immediate S3 snapshot, and `make restore BACKUP=snapshots/EXACT-KEY.db OUT=/absolute/project/local/secrets/recovered.db` downloads and verifies a chosen backup locally. See the [recovery runbook](docs/infra.md#backup-and-recovery).
