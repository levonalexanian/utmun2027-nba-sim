#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

as_root() {
  if [[ $(id -u) == 0 ]]; then "$@"; else sudo "$@"; fi
}

# opam builds OCaml from source, and Dream links against libev, OpenSSL, GMP, and SQLite.
as_root apt-get update
as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  bash build-essential ca-certificates curl git m4 make pkg-config unzip xz-utils \
  libev-dev libgmp-dev libsqlite3-dev libssl-dev sqlite3

mise_version=2026.12.4
if ! command -v mise >/dev/null || [[ $(mise --version) != "$mise_version "* ]]; then
  case $(uname -m) in
    x86_64) file=mise-v$mise_version-linux-x64 sha256=afd33f0ecd6682a1760541af388d3b3edb005b7b225193af87221cba0bc45128 ;;
    aarch64) file=mise-v$mise_version-linux-arm64 sha256=ddf0f92897d024ee839a6c06358df6a7a2563cf04f33f7fd4d27618dfa525a46 ;;
    *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
  esac
  tmp=$(mktemp)
  trap 'rm -f "$tmp"' EXIT
  curl -fsSLo "$tmp" "https://github.com/jdx/mise/releases/download/v$mise_version/$file"
  echo "$sha256  $tmp" | sha256sum -c -
  as_root install -m 755 "$tmp" /usr/local/bin/mise
fi

# Shims go before .bashrc's noninteractive early return, so agent shells see the tools.
if ! grep -q 'mise activate bash' "$HOME/.bashrc" 2>/dev/null; then
  # shellcheck disable=SC2016
  { echo 'eval "$(mise activate bash --shims)"'; cat "$HOME/.bashrc" 2>/dev/null || true; } > "$HOME/.bashrc.mise"
  mv "$HOME/.bashrc.mise" "$HOME/.bashrc"
fi
mise trust --quiet
mise install
mise run setup
