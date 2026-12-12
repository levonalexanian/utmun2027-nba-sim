#!/usr/bin/env bash
set -euo pipefail
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export HOME="$scratch" PATH="$scratch:$PATH" download="$scratch/caller"
touch "$download"
for tool in sudo apt-get; do
    ln -s /usr/bin/true "$scratch/$tool"
done
source infra/toolchain/mise.env
mise() {
    printf '%s test\n' "$MISE_VERSION"
}
export MISE_VERSION
export -f mise
bash .cursor/install.sh
test -f "$download"
grep -Fq 'activate bash --shims' "$HOME/.bashrc"
