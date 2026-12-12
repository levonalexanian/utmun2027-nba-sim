#!/usr/bin/env bash
set -euo pipefail
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export RUNNER_TEMP="$scratch" EVENT=push PUSH_BEFORE=0000000000000000000000000000000000000000
export PUSH_REF=refs/heads/topic DEFAULT_BRANCH=main
yq '.jobs.trufflehog.steps[-1].run' .github/workflows/secrets.yml > "$scratch/scan"
cat > "$scratch/trufflehog" <<'SCAN'
#!/usr/bin/env bash
if [[ $1 == git ]]; then
    echo "$*" > "$RUNNER_TEMP/args"
else
    cat > "$RUNNER_TEMP/input"
    echo '{"DetectorName":"test","Verified":false,"Raw":"private"}'
    exit "${SCAN_EXIT:-0}"
fi
SCAN
chmod +x "$scratch/trufflehog"
cd "$scratch"
git init --quiet -b main repo
cd repo
git config user.name Test
git config user.email test@example.org
git commit -qm initial --allow-empty
git update-ref refs/remotes/origin/main HEAD
git checkout -qb topic
git commit -qm topic --allow-empty
bash -eo pipefail ../scan
grep -q -- "--since-commit $(git rev-parse main)" ../args
git checkout -q main
git commit -qm main --allow-empty
git merge -q --no-commit --no-ff topic
echo '++ merge resolution' > example
git add example
git commit -qm merge
bash -eo pipefail ../scan > ../result
grep -Fxq '++ merge resolution' ../input
jq -e 'has("DetectorName") and (has("Raw") | not)' ../result >/dev/null
if SCAN_EXIT=183 bash -eo pipefail ../scan > ../result; then exit 1; fi
git checkout -q --orphan unrelated
git commit -qm orphan
bash -eo pipefail ../scan
if grep -q -- --since-commit ../args; then exit 1; fi
if DEFAULT_BRANCH=missing bash -eo pipefail ../scan 2>/dev/null; then exit 1; fi
