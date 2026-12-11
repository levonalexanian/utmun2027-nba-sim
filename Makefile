# The commands of the repository. Run `mise run setup` once first: mise
# provides every tool (Node, opam/dune, Terraform, tflint, AWS CLI).

SHELL := bash
.SHELLFLAGS := -eu -o pipefail -c

TF := terraform -chdir=infra/terraform
TF_STATE := terraform -chdir=infra/state
INFRA_ENV ?= $(abspath ../local/secrets/nba-infra.env)
TF_ENV := source "$(INFRA_ENV)" &&
TF_BOOTSTRAP_VARS := -var="bucket=$$TF_STATE_BUCKET" -var="region=$$TF_STATE_REGION" -var="aws_account_id=$$TF_VAR_aws_account_id"
ARTIFACT_DIR ?= $(abspath ../local/$(if $(CODEX_THREAD_ID),conversations/$(CODEX_THREAD_ID),releases))
BUNDLE ?= $(ARTIFACT_DIR)/nba-sim-arm64.tar.gz
BACKUP ?= latest
OUT ?= $(ARTIFACT_DIR)/nba-restore.db
export INIT_DB RESTORE_DB RESTORE_REPLICA PLATFORM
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
.PHONY: help install install-frontend install-prisma install-backend install-terraform
.PHONY: dev dev-frontend dev-backend build check check-frontend check-backend check-terraform fmt clean
.PHONY: engine-db-smoke engine-calibration
.PHONY: db-migrate db-status db-new db-seed db-fresh schema-check seed-check db-studio db-dump
.PHONY: tf-init tf-plan tf-apply tf-output tf-validate tf-state-init tf-state-plan tf-state-apply
.PHONY: release configure-secrets deploy backup restore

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
	$(TF_STATE) init -backend=false -lockfile=readonly
	cd infra/terraform && tflint --init
	cd infra/state && tflint --init

##@ Run
dev: ## Run the backend and the frontend, until Ctrl-C
	$(MAKE) -j2 dev-backend dev-frontend

dev-frontend: ## Run the Vite dev server on :5173 (proxies /api to :8080)
	npm --prefix frontend run dev -- --host 127.0.0.1

dev-backend: ## Run the backend on :8080 (applies the migrations at start), rebuilding on change
	cd backend && $(OPAM) dune exec --watch ./bin/main.exe

##@ Build and check
build: ## Build the frontend (frontend/dist) and the backend
	npm --prefix frontend run build
	cd backend && $(OPAM) dune build

check: check-frontend check-backend check-terraform ## Run type, build, format, Terraform and seed checks
	@scratch=$$(mktemp -d /tmp/nba-seed-check.XXXXXXXX); \
		trap 'rm -rf -- "$$scratch"' EXIT; \
		$(MAKE) db-fresh DB_PATH="$$scratch/league.db" SEED_CHECK_MODE=partial TEAM=; \
		node --disable-warning=ExperimentalWarning backend/api/test/integration.mjs "$$scratch/league.db" backend/_build/default/bin/main.exe

check-frontend:
	npm --prefix frontend run typecheck

check-backend:
	cd backend && $(OPAM) dune build @all @fmt
	cd backend && $(OPAM) dune test
	$(MAKE) engine-db-smoke engine-calibration

engine-db-smoke: prisma/seed/00_league.sql $(wildcard prisma/migrations/*/migration.sql) ## Run the engine SQLite smoke suite
	cd backend && $(OPAM) dune exec engine/test/database_test.exe -- "$(CURDIR)/prisma"

engine-calibration: $(wildcard prisma/seed/*.mjs prisma/seed/*.sql prisma/seed/*.tsv prisma/seed/*/*.sql prisma/migrations/*/migration.sql) ## Run an engine season with the real rosters
	cd backend && $(OPAM) dune exec engine/test/calibration_test.exe -- "$(CURDIR)/prisma"

check-terraform: tf-validate

fmt: ## Format the backend and the Terraform
	cd backend && $(OPAM) dune fmt || true
	terraform -chdir=infra fmt -recursive

clean: ## Remove build outputs
	rm -rf frontend/dist backend/_build

##@ Database (SQLite at $DB_PATH, default prisma/dev.db)
db-migrate: ## Apply the pending migrations with Prisma (the backend also does at start)
	node --disable-warning=ExperimentalWarning prisma/migration-preflight.mjs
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

schema-check: ## Compare the live SQLite schema with Prisma and the constraint snapshot
	node --disable-warning=ExperimentalWarning prisma/check-constraints.mjs
	$(PRISMA) migrate diff --from-config-datasource --to-schema schema.prisma --exit-code

seed-check: ## Validate present seeds (partial) or all required seeds (full)
	node --disable-warning=ExperimentalWarning prisma/seed/seed.mjs check

db-studio: ## Browse and edit the data in Prisma Studio (:5555)
	$(PRISMA) studio --port 5555 --browser none

db-dump: ## Download an API snapshot from APP_URL using ADMIN_TOKEN
	mkdir -p "$(ARTIFACT_DIR)"
	cd "$(ARTIFACT_DIR)" && curl -fsS -OJ -H "Authorization: Bearer $$ADMIN_TOKEN" "$(APP_URL)/api/admin/dump"

##@ Infrastructure

tf-validate: ## Check Terraform formatting, validation and lint without credentials
	terraform -chdir=infra fmt -check -recursive
	$(TF) validate
	$(TF_STATE) validate
	cd infra/terraform && tflint
	cd infra/state && tflint

tf-state-init: ## Initialize the separate state bucket bootstrap stack
	$(TF_ENV) $(TF_STATE) init -reconfigure -backend-config="path=$(abspath ../local/secrets/nba-state-bootstrap.tfstate)"

tf-state-plan: ## Plan the state bucket bootstrap
	$(TF_ENV) $(TF_STATE) plan $(TF_BOOTSTRAP_VARS) -out="$(abspath ../local/secrets/nba-state-bootstrap.tfplan)"

tf-state-apply: ## Apply the reviewed state bucket bootstrap plan
	$(TF_ENV) $(TF_STATE) apply "$(abspath ../local/secrets/nba-state-bootstrap.tfplan)"

tf-init: ## Point Terraform at the S3 state
	$(TF_ENV) $(TF) init -reconfigure \
	  -backend-config="bucket=$$TF_STATE_BUCKET" \
	  -backend-config="key=$$TF_STATE_KEY" \
	  -backend-config="region=$$TF_STATE_REGION" \
	  -backend-config="encrypt=true" \
	  -backend-config="use_lockfile=true"

tf-plan: ## Plan the app stack into project-level local/secrets
	$(TF_ENV) $(TF) plan -out="$(abspath ../local/secrets/nba-infra.tfplan)"

tf-apply: ## Apply the reviewed app stack plan
	$(TF_ENV) $(TF) apply "$(abspath ../local/secrets/nba-infra.tfplan)"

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
