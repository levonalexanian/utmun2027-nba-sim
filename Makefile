SHELL := bash
.SHELLFLAGS := -eu -o pipefail -c

TF := terraform -chdir=infra/terraform
INFRA_ENV ?= $(abspath ../local/secrets/nba-infra.env)
TF_ENV := source "$(INFRA_ENV)";
TF_STATE_FILE ?= $(abspath ../local/secrets/nba-infra.tfstate)
TF_PLAN ?= $(abspath ../local/secrets/$(notdir $(CURDIR))-nba-infra.tfplan)
ARTIFACT_DIR ?= $(abspath ../local/releases)
BUNDLE ?= $(ARTIFACT_DIR)/nba-sim-$(if $(PLATFORM),$(notdir $(PLATFORM)),arm64).tar.gz
BACKUP ?= latest
OUT ?= $(abspath ../local/secrets/restores/nba-restore.db)
export DUMP_DIR ?= $(abspath ../local/secrets/dumps)
export INIT_DB RESTORE_DB RESTORE_REPLICA PLATFORM DEPLOY_ID EXPECTED_EPOCH
OPAM := opam exec --
SUBMAKE := $(MAKE)
NBA_SIM := backend/_build/default/src/bin/main.exe
NBA_SEED := backend/_build/default/src/bin/nba_seed.exe

DB_PATH_ORIGIN := $(origin DB_PATH)
export DB_PATH ?= $(CURDIR)/backend/dev.db
export MIGRATIONS_DIR := $(CURDIR)/backend/migrations
export ADMIN_TOKEN ?= dev
export APP_URL ?= http://127.0.0.1:8080
export SEED_CHECK_MODE ?= partial
export SEED_DIR := $(CURDIR)/backend/seed
override export NAME := $(value NAME)
export DEV_HOST ?= 127.0.0.1

.DEFAULT_GOAL := help
.PHONY: help install install-app install-frontend install-backend install-terraform
.PHONY: dev dev-frontend dev-backend build build-backend check check-frontend check-backend check-api fmt clean
.PHONY: engine-db-smoke engine-calibration
.PHONY: db-migrate db-status db-new db-seed db-fresh seed-check seed-sources seed-rotation db-shell db-dump
.PHONY: tf-init tf-plan tf-apply tf-output tf-validate
.PHONY: release configure-secrets deploy backup restore configure-host resize-data

help:
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make \033[36m<target>\033[0m\n"} /^[a-zA-Z0-9_-]+:.*?##/ { printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2 } /^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) } ' $(MAKEFILE_LIST)

##@ Setup
install-app: install-frontend install-backend ## Install local app dependencies

install: install-app install-terraform ## Install every project dependency

install-frontend: ## Install frontend dependencies
	npm --prefix frontend ci

install-backend: ## Install backend dependencies
	opam install ./backend --locked --deps-only --with-test $(if $(filter 1,$(INSTALL_EDITOR_TOOLS)),--with-dev-setup) -y

install-terraform: ## Install the Terraform providers
	$(TF) init -backend=false -lockfile=readonly

##@ Run
dev: ## Run the backend and the frontend, until Ctrl-C
	infra/scripts/dev.sh

dev-frontend: ## Run Vite on DEV_PORT (default 5173), proxying to PORT
	infra/scripts/dev.sh frontend

dev-backend: ## Run the backend on PORT (default 8080) (applies the migrations at start), rebuilding on change
	infra/scripts/dev.sh backend

##@ Build and check
build: build-backend ## Build the frontend (frontend/dist) and the backend
	npm --prefix frontend run build

build-backend:
	cd backend && $(OPAM) dune build @all

check: SEED_CHECK_MODE = full
check: check-frontend check-backend check-api tf-validate ## Run tests, build, format, Terraform, seed and API HTTP checks

check-api: build-backend ## Verify migrations, startup and the HTTP API on a scratch database
	@unset PORT; source backend/scripts/scratch-db.sh; \
		scratch=$$(scratch_directory nba-api-check); \
		trap 'rm -rf -- "$$scratch"' EXIT; \
		bash backend/test/startup/scratch-db.sh "$$scratch"; \
		$(SUBMAKE) db-fresh DB_PATH="$$scratch/league.db" TEAM=; \
		node --disable-warning=ExperimentalWarning backend/test/startup/startup.mjs "$$scratch" backend/_build/default/src/bin/main.exe; \
		$(SUBMAKE) db-status DB_PATH="$$scratch/league.db"; \
		$(SUBMAKE) db-status DB_PATH="$$scratch/backend.db"; \
		node --disable-warning=ExperimentalWarning backend/test/api/audit.mjs "$$scratch/league.db" backend/_build/default/src/bin/main.exe; \
		node --disable-warning=ExperimentalWarning backend/test/api/integration.mjs "$$scratch/league.db" backend/_build/default/src/bin/main.exe

check-frontend: ## Lint, check formatting, test, typecheck and build the frontend
	npm --prefix frontend run lint
	npm --prefix frontend run format:check
	npm --prefix frontend test
	npm --prefix frontend run build

check-backend: build-backend ## Build, format-check and test the backend
	cd backend && $(OPAM) dune build @fmt
	cd backend && $(OPAM) dune test
	$(MAKE) engine-db-smoke
	$(MAKE) engine-calibration

engine-db-smoke: ## Run the engine SQLite smoke suite
	cd backend && $(OPAM) dune exec test/engine/database_test.exe -- "$(CURDIR)/backend"

engine-calibration: ## Run an engine season with the real rosters
	cd backend && $(OPAM) dune exec test/engine/calibration_test.exe -- "$(CURDIR)/backend"

fmt: ## Format the backend and the Terraform
	cd backend && { $(OPAM) dune fmt || $(OPAM) dune build @fmt; }
	terraform -chdir=infra fmt -recursive

clean: ## Remove build outputs
	rm -rf frontend/dist backend/_build

.PHONY: validate-db-path
validate-db-path:
	@[[ "$$DB_PATH" == /* && "$$DB_PATH" != *[?#%]* ]] || { echo 'Use an absolute DB_PATH without URL delimiters (question marks, #, %).' >&2; exit 1; }

dev dev-backend db-seed db-fresh db-migrate db-status db-shell seed-check: | validate-db-path

##@ Database (SQLite at $DB_PATH, default backend/dev.db)
db-migrate: build-backend ## Apply the pending migrations (the backend also does at start)
	$(NBA_SIM) migrate

db-status: build-backend ## Report pending migrations and reject divergent history
	$(NBA_SIM) migrate-status

db-new: ## Start a hand-written migration with NAME=add_players
	@[[ "$${NAME:-}" =~ ^[a-z][a-z0-9_]*$$ ]] || { echo 'Usage: make db-new NAME=add_players' >&2; exit 1; }
	@dir=backend/migrations/$$(date -u +%Y%m%d%H%M%S)_$$NAME; mkdir -p "$$dir"; touch "$$dir/migration.sql"; echo "Write $$dir/migration.sql"

db-seed: build-backend ## Apply the SQL seeds to the migrated local database
	$(NBA_SEED) apply

db-fresh: ## Migrate, seed and check a new scratch DB (requires a closed DB_PATH without sidecars)
	@source backend/scripts/scratch-db.sh; \
		path="$$DB_PATH"; \
		if [[ "$(DB_PATH_ORIGIN)" == undefined ]]; then \
			scratch=$$(scratch_directory nba-seed); \
			trap 'rm -rf -- "$$scratch"' EXIT; \
			path="$$scratch/league.db"; \
		fi; \
		path=$$(validate_scratch_db "$$path"); \
		infra/scripts/scratch-db.py "$$path"

seed-check: build-backend ## Validate present seeds (partial) or all required seeds and the data audit (full)
	$(NBA_SEED) check

seed-sources: build-backend ## Print the regenerated sources.tsv
	@$(NBA_SEED) sources

seed-rotation: build-backend ## Verify opening rotations against ROTATION_SOURCES (per100.csv, box_scores.csv)
	$(NBA_SEED) rotation --check --source-dir "$(ROTATION_SOURCES)"

db-shell: ## Open the database in the sqlite3 shell
	sqlite3 "$$DB_PATH"

db-dump: ## Download an API snapshot into the private dump directory (override with DUMP_DIR)
	python3 infra/scripts/dump.py "$(DUMP_DIR)"

##@ Infrastructure

tf-validate: ## Check Terraform formatting and configuration without cloud credentials
	$(TF) init -backend=false -lockfile=readonly >/dev/null
	terraform -chdir=infra fmt -check -recursive
	$(TF) validate

tf-init: ## Point Terraform at the local state file in project-level local/secrets
	$(TF_ENV) $(TF) init -reconfigure -backend-config="path=$(TF_STATE_FILE)"

tf-plan: ## Plan the app stack into project-level local/secrets
	$(TF_ENV) $(TF) plan -out="$(TF_PLAN)"

tf-apply: ## Apply the reviewed app stack plan
	$(TF_ENV) $(TF) apply "$(TF_PLAN)"

tf-output: ## Print the stack outputs
	$(TF_ENV) $(TF) output

release: ## Build the ARM64 bundle locally using Docker Buildx (set BUNDLE to override)
	infra/scripts/release.sh "$(BUNDLE)"

configure-secrets: ## Write the admin and Cloudflare connector tokens to Parameter Store
	$(TF_ENV) python3 infra/scripts/manage.py secrets

deploy: ## Deploy BUNDLE through SSM (use make release first)
	$(TF_ENV) python3 infra/scripts/manage.py deploy "$(BUNDLE)"


backup: ## Trigger an immediate verified S3 snapshot through SSM
	$(TF_ENV) python3 infra/scripts/manage.py backup

restore: ## Download and verify BACKUP (latest or an S3 key) into OUT
	$(TF_ENV) python3 infra/scripts/manage.py restore "$(BACKUP)" "$(OUT)"

configure-host: ## Apply Terraform host settings to the running instance through SSM
	$(TF_ENV) python3 infra/scripts/manage.py configure-host

resize-data: ## Grow the mounted ext4 filesystem after the EBS volume was enlarged
	$(TF_ENV) python3 infra/scripts/manage.py resize
