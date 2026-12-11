# The commands of the repository. Run `mise run setup` once first: mise
# provides every tool (Node, opam/dune, Terraform, tflint, AWS CLI).

SHELL := bash
.SHELLFLAGS := -eu -o pipefail -c

TF := terraform -chdir=infra/terraform
# The tf-* targets read the deploy settings from infra/terraform/.env.local.
TF_ENV := source infra/terraform/.env.local &&
OPAM := opam exec --
PRISMA := cd prisma && npm exec -- prisma

# One SQLite file, shared by Prisma (migrations) and the backend (queries).
DB_PATH_ORIGIN := $(origin DB_PATH)
export DB_PATH ?= $(CURDIR)/prisma/dev.db
export MIGRATIONS_DIR := $(CURDIR)/prisma/migrations
export DATABASE_URL := file:$(DB_PATH)
# Dev-only token for /api/admin/dump; production sets its own.
export ADMIN_TOKEN ?= dev
# Where make db-dump downloads from.
APP_URL ?= http://localhost:8080

.DEFAULT_GOAL := help
.PHONY: help install install-frontend install-prisma install-backend install-terraform dev dev-frontend dev-backend build check check-frontend check-backend check-terraform fmt clean db-migrate db-status db-new db-seed db-fresh schema-check seed-check db-studio db-dump tf-init tf-plan tf-apply tf-output

help:
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make \033[36m<target>\033[0m\n"} /^[a-zA-Z_-]+:.*?##/ { printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2 } /^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) } ' $(MAKEFILE_LIST)

##@ Setup
install: install-frontend install-prisma install-backend install-terraform ## Install every project dependency

install-frontend:
	npm --prefix frontend ci

install-prisma:
	npm --prefix prisma ci

install-backend:
	$(OPAM) opam install ./backend --deps-only -y

install-terraform:
	$(TF) init -backend=false -lockfile=readonly
	cd infra/terraform && tflint --init

##@ Run
dev: ## Run the backend and the frontend, until Ctrl-C
	$(MAKE) -j2 dev-backend dev-frontend

dev-frontend: ## Run the Vite dev server on :5173 (proxies /api to :8080)
	npm --prefix frontend run dev

dev-backend: ## Run the backend on :8080 (applies the migrations at start), rebuilding on change
	cd backend && $(OPAM) dune exec --watch ./bin/main.exe

##@ Build and check
build: ## Build the frontend (frontend/dist) and the backend
	npm --prefix frontend run build
	cd backend && $(OPAM) dune build

check: check-frontend check-backend check-terraform ## Run type, build, format, Terraform and seed checks
	@scratch=$$(mktemp -d /tmp/nba-seed-check.XXXXXXXX); \
		trap 'rm -rf -- "$$scratch"' EXIT; \
		$(MAKE) db-fresh DB_PATH="$$scratch/league.db" SEED_CHECK_MODE=partial TEAM=

check-frontend:
	npm --prefix frontend run typecheck

check-backend:
	cd backend && $(OPAM) dune build @all @fmt
	cd backend && $(OPAM) dune test

check-terraform:
	$(TF) fmt -check -recursive
	$(TF) validate
	cd infra/terraform && tflint

fmt: ## Format the backend and the Terraform
	cd backend && $(OPAM) dune fmt || true
	$(TF) fmt -recursive

clean: ## Remove build outputs
	rm -rf frontend/dist backend/_build

##@ Database (SQLite at $DB_PATH, default prisma/dev.db)
db-migrate: ## Apply the pending migrations with Prisma (the backend also does at start)
	$(PRISMA) migrate deploy

db-status: ## List the migrations that the database has and lacks
	$(PRISMA) migrate status

db-new: ## Make a migration from schema.prisma changes: make db-new NAME=add_players
	$(PRISMA) migrate dev --name $(NAME)

db-seed: ## Apply the SQL seeds to the migrated local database
	node --disable-warning=ExperimentalWarning prisma/seed/seed.mjs apply

db-fresh: ## Migrate, seed and check a new scratch DB (replaces an explicit scratch DB_PATH)
	@path="$$DB_PATH"; \
		if [[ "$(DB_PATH_ORIGIN)" == undefined ]]; then \
			scratch=$$(mktemp -d /tmp/nba-seed.XXXXXXXX); \
			trap 'rm -rf -- "$$scratch"' EXIT; \
			path="$$scratch/league.db"; \
		fi; \
		[[ "$$path" == /* && "$$path" == *.db ]] || { echo 'Use an absolute scratch DB_PATH ending in .db' >&2; exit 1; }; \
		dir=$$(realpath -- "$$(dirname -- "$$path")"); \
		sessions=$$(realpath -m -- ../local/conversations); \
		case "$$dir" in \
			/tmp|/tmp/*|"$$sessions"/*) ;; \
			*) temp=$$(realpath -- "$${RUNNER_TEMP:-$${TMPDIR:-/tmp}}"); \
			   [[ "$$temp" != / && ( "$$dir" == "$$temp" || "$$dir" == "$$temp/"* ) ]] || \
			   { echo 'Use a scratch DB_PATH under a temporary directory or your local/conversations session' >&2; exit 1; } ;; \
		esac; \
		path="$$dir/$$(basename -- "$$path")"; \
		[[ "$$path" != "$(CURDIR)/prisma/dev.db" ]] || { echo 'Use a scratch DB_PATH' >&2; exit 1; }; \
		for suffix in '' -wal -shm -journal; do \
			file="$$path$$suffix"; \
			if [[ -L "$$file" || ( -e "$$file" && ! -f "$$file" ) ]]; then \
				echo "Expected a regular scratch DB file: $$file" >&2; exit 1; \
			fi; \
		done; \
		rm -f -- "$$path" "$$path-wal" "$$path-shm" "$$path-journal"; \
		$(MAKE) db-migrate DB_PATH="$$path"; \
		$(MAKE) db-seed DB_PATH="$$path"; \
		$(MAKE) schema-check seed-check DB_PATH="$$path"

schema-check: ## Compare the live SQLite constraints with the checked-in snapshot
	node --disable-warning=ExperimentalWarning prisma/check-constraints.mjs

seed-check: ## Validate present seeds (partial) or all required seeds (full)
	node --disable-warning=ExperimentalWarning prisma/seed/seed.mjs check

db-studio: ## Browse and edit the data in Prisma Studio (:5555)
	$(PRISMA) studio --port 5555 --browser none

db-dump: ## Download a snapshot from APP_URL into local/dumps/ (set APP_URL, ADMIN_TOKEN)
	mkdir -p local/dumps
	cd local/dumps && curl -fsS -OJ -H "Authorization: Bearer $$ADMIN_TOKEN" "$(APP_URL)/api/admin/dump"
	@ls -lt local/dumps | head -2

##@ Infra (needs infra/terraform/.env.local, see .env.example)
tf-init: ## Point Terraform at the S3 state
	$(TF_ENV) $(TF) init -reconfigure \
	  -backend-config="bucket=$$TF_STATE_BUCKET" \
	  -backend-config="key=$$TF_STATE_KEY" \
	  -backend-config="region=$$TF_STATE_REGION" \
	  -backend-config="encrypt=true" \
	  -backend-config="use_lockfile=true"

tf-plan: ## Plan into infra/terraform/release.tfplan
	$(TF_ENV) $(TF) plan -out=release.tfplan

tf-apply: ## Apply infra/terraform/release.tfplan (read the plan first)
	$(TF_ENV) $(TF) apply release.tfplan

tf-output: ## Print the stack outputs (instance id, public IP)
	$(TF_ENV) $(TF) output
