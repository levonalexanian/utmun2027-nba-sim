SHELL := bash
.SHELLFLAGS := -eu -o pipefail -c

TF := terraform -chdir=infra/terraform
TF_STATE := terraform -chdir=infra/state
INFRA_ENV ?= $(abspath ../local/secrets/nba-infra.env)
TF_ENV := source "$(INFRA_ENV)";
TF_PLAN ?= $(abspath ../local/secrets/$(notdir $(CURDIR))-nba-infra.tfplan)
TF_STATE_PLAN ?= $(abspath ../local/secrets/$(notdir $(CURDIR))-nba-state-bootstrap.tfplan)
TF_REQUIRE_STATE := : "$${TF_VAR_aws_account_id:?}" "$${TF_STATE_BUCKET:?}" "$${TF_STATE_REGION:?}" "$${TF_STATE_KEY:?}";
TF_BOOTSTRAP_VARS := -var="state_key=$$TF_STATE_KEY" -var="bucket=$$TF_STATE_BUCKET" -var="region=$$TF_STATE_REGION" -var="aws_account_id=$$TF_VAR_aws_account_id"
ARTIFACT_DIR ?= $(abspath ../local/$(if $(CODEX_THREAD_ID),conversations/$(CODEX_THREAD_ID),releases))
BUNDLE ?= $(ARTIFACT_DIR)/nba-sim-$(if $(PLATFORM),$(notdir $(PLATFORM)),arm64).tar.gz
BACKUP ?= latest
OUT ?= $(abspath ../local/secrets/restores/nba-restore.db)
export DUMP_DIR ?= $(abspath ../local/secrets/dumps)
export INIT_DB RESTORE_DB RESTORE_REPLICA PLATFORM DEPLOY_ID EXPECTED_EPOCH
OPAM := opam exec --
SUBMAKE := $(MAKE)
PRISMA := cd prisma && ./node_modules/.bin/prisma

DB_PATH_ORIGIN := $(origin DB_PATH)
export DB_PATH ?= $(CURDIR)/prisma/dev.db
export MIGRATIONS_DIR := $(CURDIR)/prisma/migrations
override export DATABASE_URL := file:$(DB_PATH)
export ADMIN_TOKEN ?= dev
export APP_URL ?= http://127.0.0.1:8080
export SEED_CHECK_MODE ?= partial
override export NAME := $(value NAME)
export DEV_HOST ?= 127.0.0.1
TFLINT_CONFIG := $(abspath infra/.tflint.hcl)

.DEFAULT_GOAL := help
.PHONY: help install install-app install-frontend install-prisma install-backend install-terraform
.PHONY: dev dev-frontend dev-backend build build-backend check check-frontend check-backend check-api check-terraform fmt clean
.PHONY: engine-db-smoke engine-calibration e2e e2e-build e2e-run
.PHONY: db-migrate db-status db-new db-seed db-fresh schema-check seed-check db-studio db-dump
.PHONY: tf-init tf-plan tf-apply tf-output tf-validate tf-state-init tf-state-plan tf-state-apply
.PHONY: check-alerts release configure-secrets deploy backup restore configure-host resize-data

help:
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make \033[36m<target>\033[0m\n"} /^[a-zA-Z0-9_-]+:.*?##/ { printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2 } /^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) } ' $(MAKEFILE_LIST)

##@ Setup
install-app: install-frontend install-prisma install-backend ## Install local app dependencies

install: install-app install-terraform ## Install every project dependency

install-frontend: ## Install frontend dependencies
	npm --prefix frontend ci

install-prisma: ## Install Prisma dependencies
	npm --prefix prisma ci

install-backend: ## Install backend dependencies
	opam install ./backend --locked --deps-only --with-test $(if $(filter 1,$(INSTALL_EDITOR_TOOLS)),--with-dev-setup) -y

install-terraform: ## Install Terraform providers and lint plugins
	$(TF) init -backend=false -lockfile=readonly
	$(TF_STATE) init -backend=false -lockfile=readonly
	cd infra/terraform && tflint --config "$(TFLINT_CONFIG)" --init
	cd infra/state && tflint --config "$(TFLINT_CONFIG)" --init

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
check: check-prisma check-frontend check-backend check-terraform check-api ## Run tests, build, format, Terraform, seed and API HTTP checks

check-prisma: ## Run migration and seed unit tests
	node --disable-warning=ExperimentalWarning --test prisma/test/*.test.mjs prisma/seed/*.test.mjs
	python3 -B prisma/seed/players/test_rotation.py

.PHONY: check-rotation
check: check-rotation
check-rotation: ## Test opening rotation rules with offline fixtures
	python3 -B prisma/seed/players/test_rotation.py

check-api: build-backend ## Verify migrations, startup and the HTTP API on a scratch database
	@unset PORT; source backend/bin/scratch-db.sh; \
		scratch=$$(scratch_directory nba-api-check); \
		trap 'rm -rf -- "$$scratch"' EXIT; \
		bash backend/bin/test/scratch-db.sh "$$scratch"; \
		$(SUBMAKE) db-fresh DB_PATH="$$scratch/league.db" TEAM=; \
		node --disable-warning=ExperimentalWarning backend/bin/test/startup.mjs "$$scratch" backend/_build/default/bin/main.exe; \
		$(SUBMAKE) db-status DB_PATH="$$scratch/league.db"; \
		$(SUBMAKE) db-status DB_PATH="$$scratch/backend.db"; \
		node --disable-warning=ExperimentalWarning backend/api/test/audit.mjs "$$scratch/league.db" backend/_build/default/bin/main.exe; \
		node --disable-warning=ExperimentalWarning backend/api/test/integration.mjs "$$scratch/league.db" backend/_build/default/bin/main.exe

e2e: e2e-build ## Exercise the full conference in Chromium against a seeded production build
	$(MAKE) e2e-run

e2e-build:
	VITE_API_MODE=http npm --prefix frontend run build
	cd backend && $(OPAM) dune build --profile release bin/main.exe

e2e-run:
	@source backend/bin/scratch-db.sh; \
		scratch=$$(scratch_directory nba-e2e); \
		trap 'rm -rf -- "$$scratch"' EXIT; \
		results="$${E2E_RESULTS_DIR:-}"; \
		if [[ -z "$$results" ]]; then results=$$(scratch_directory nba-browser); fi; \
		mkdir -p -- "$$results"; \
		results=$$(realpath -e -- "$$results"); \
		$(SUBMAKE) db-fresh DB_PATH="$$scratch/league.db" SEED_CHECK_MODE=full TEAM=; \
		cp -- "$$scratch/league.db" "$$scratch/opening.db"; \
		echo "E2E diagnostics: $$results"; \
	args=(); \
	if [[ -n "$${E2E_SHARD:-}" ]]; then args+=("--shard=$$E2E_SHARD" --grep-invert @conference); fi; \
	if [[ -n "$${E2E_CONFERENCE_YEAR:-}" ]]; then args+=(--grep @conference); fi; \
		E2E_RUN_DIR="$$scratch" E2E_RESULTS_DIR="$$results" E2E_ADMIN_TOKEN=nba-playwright-scratch-database-only \
		npm --prefix frontend run e2e -- "$${args[@]}"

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
	cd backend && $(OPAM) dune exec engine/test/database_test.exe -- "$(CURDIR)/prisma"

engine-calibration: ## Run an engine season with the real rosters
	cd backend && $(OPAM) dune exec engine/test/calibration_test.exe -- "$(CURDIR)/prisma"

check-terraform: tf-validate ## Validate Terraform, lint and test both stacks
	$(TF_STATE) test
	$(TF) test

fmt: ## Format the backend and the Terraform
	cd backend && { $(OPAM) dune fmt || $(OPAM) dune build @fmt; }
	terraform -chdir=infra fmt -recursive

clean: ## Remove build outputs
	rm -rf frontend/dist backend/_build

.PHONY: check-prisma validate-db-path require-prisma
validate-db-path:
	@[[ "$$DB_PATH" == /* && "$$DB_PATH" != *[?#%]* ]] || { echo 'Use an absolute DB_PATH without URL delimiters (question marks, #, %).' >&2; exit 1; }

require-prisma:
	@test -x prisma/node_modules/.bin/prisma || { echo 'Run make install-prisma first.' >&2; exit 1; }

dev dev-backend db-seed db-fresh db-migrate db-new db-status db-studio schema-check seed-check: | validate-db-path
db-migrate db-new db-status db-studio schema-check: | require-prisma

##@ Database (SQLite at $DB_PATH, default prisma/dev.db)
db-migrate: ## Apply the pending migrations with Prisma (the backend also does at start)
	node --disable-warning=ExperimentalWarning prisma/migration-preflight.mjs
	$(PRISMA) migrate deploy

db-status: ## Check migration status and report pending or divergent history
	$(PRISMA) migrate status

db-new: ## Make a migration with NAME=add_players and an explicit scratch DB_PATH
	@source backend/bin/scratch-db.sh; \
		usage='Usage: scratch=$$(mktemp -d) && make db-new NAME=add_players DB_PATH="$$scratch/league.db"'; \
		if [[ ! "$${NAME:-}" =~ ^[a-z][a-z0-9_]*$$ || "$(DB_PATH_ORIGIN)" == undefined ]]; then \
			echo "$$usage" >&2; exit 1; \
		fi; \
		if ! path=$$(validate_scratch_db "$$DB_PATH"); then \
			echo "$$usage" >&2; exit 1; \
		fi; \
		export DATABASE_URL="file:$$path"; \
		$(PRISMA) migrate dev --name "$$NAME"

db-seed: ## Apply the SQL seeds to the migrated local database
	node --disable-warning=ExperimentalWarning prisma/seed/seed.mjs apply

db-fresh: ## Migrate, seed and check a new scratch DB (requires a closed DB_PATH without sidecars)
	@source backend/bin/scratch-db.sh; \
		path="$$DB_PATH"; \
		if [[ "$(DB_PATH_ORIGIN)" == undefined ]]; then \
			scratch=$$(scratch_directory nba-seed); \
			trap 'rm -rf -- "$$scratch"' EXIT; \
			path="$$scratch/league.db"; \
		fi; \
		path=$$(validate_scratch_db "$$path"); \
		infra/scripts/scratch-db.py "$$path"

schema-check: ## Compare the live SQLite schema with Prisma and the constraint snapshot
	node --disable-warning=ExperimentalWarning prisma/check-constraints.mjs
	$(PRISMA) migrate diff --from-config-datasource --to-schema schema.prisma --exit-code

seed-check: ## Validate present seeds (partial) or all required seeds (full)
	node --disable-warning=ExperimentalWarning prisma/seed/seed.mjs check
ifeq ($(SEED_CHECK_MODE),full)
	python3 prisma/seed/players/check-data.py "$$DB_PATH" --database-only
endif

db-studio: ## Browse and edit the data in Prisma Studio (:5555)
	export DATABASE_URL=$$(node -p 'require("node:url").pathToFileURL(process.env.DB_PATH).href'); $(PRISMA) studio --port 5555 --browser none

db-dump: ## Download an API snapshot into the private dump directory (override with DUMP_DIR)
	python3 infra/scripts/dump.py "$(DUMP_DIR)"

##@ Infrastructure

tf-validate: ## Check Terraform without cloud credentials (run install-terraform first)
	terraform -chdir=infra fmt -check -recursive
	$(TF) validate
	$(TF_STATE) validate
	cd infra/terraform && tflint --config "$(TFLINT_CONFIG)"
	cd infra/state && tflint --config "$(TFLINT_CONFIG)"

tf-state-init: ## Initialize the separate state bucket bootstrap stack
	$(TF_ENV) $(TF_STATE) init -reconfigure -backend-config="path=$(abspath ../local/secrets/nba-state-bootstrap.tfstate)"

tf-state-plan: ## Plan the state bucket bootstrap
	$(TF_ENV) $(TF_REQUIRE_STATE) $(TF_STATE) plan $(TF_BOOTSTRAP_VARS) -out="$(TF_STATE_PLAN)"

tf-state-apply: ## Apply the reviewed state bucket bootstrap plan
	$(TF_ENV) $(TF_STATE) apply "$(TF_STATE_PLAN)"

tf-init: ## Point Terraform at the S3 state
	$(TF_ENV) $(TF_REQUIRE_STATE) $(TF) init -reconfigure \
	  -backend-config="bucket=$$TF_STATE_BUCKET" \
	  -backend-config="key=$$TF_STATE_KEY" \
	  -backend-config="region=$$TF_STATE_REGION" \
	  -backend-config="allowed_account_ids=[\"$$TF_VAR_aws_account_id\"]" \
	  -backend-config="encrypt=true" \
	  -backend-config="use_lockfile=true"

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

check-alerts: ## Run nightly backup and replica probes and verify their CloudWatch alarms after SNS confirmation
	$(TF_ENV) python3 infra/scripts/manage.py check-alerts

backup: ## Trigger an immediate verified S3 snapshot through SSM
	$(TF_ENV) python3 infra/scripts/manage.py backup

restore: ## Download and verify BACKUP (latest or an S3 key) into OUT
	$(TF_ENV) python3 infra/scripts/manage.py restore "$(BACKUP)" "$(OUT)"

configure-host: ## Apply Terraform host settings to the running instance through SSM
	$(TF_ENV) python3 infra/scripts/manage.py configure-host

resize-data: ## Grow the mounted ext4 filesystem after the EBS volume was enlarged
	$(TF_ENV) python3 infra/scripts/manage.py resize
