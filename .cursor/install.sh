#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

as_root() {
  if [[ $(id -u) == 0 ]]; then "$@"; else sudo "$@"; fi
}

as_root apt-get update
as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  bash bubblewrap psmisc build-essential ca-certificates curl git m4 make pkg-config unzip xz-utils \
  libev-dev libgmp-dev libsqlite3-dev libssl-dev sqlite3

source infra/toolchain/mise.env
export PATH="/usr/local/bin:$PATH"
download=
mise_bin=$(command -v mise || true)
if [[ -z $mise_bin || $("$mise_bin" --version) != "$MISE_VERSION "* ]]; then
  case $(uname -m) in
    x86_64) arch=x64 checksum=$MISE_SHA256_X64 ;;
    aarch64) arch=arm64 checksum=$MISE_SHA256_ARM64 ;;
    *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;;
  esac
  download=$(mktemp)
  trap 'rm -f -- "$download"' EXIT
  curl -fsSLo "$download" "https://github.com/jdx/mise/releases/download/v$MISE_VERSION/mise-v$MISE_VERSION-linux-$arch"
  printf '%s  %s\n' "$checksum" "$download" | sha256sum -c -
  mise_bin=/usr/local/bin/mise
  as_root install -m 0755 "$download" "$mise_bin"
fi
[[ $("$mise_bin" --version) == "$MISE_VERSION "* ]]

bashrc=$(realpath -m -- "$HOME/.bashrc")
staged=$(mktemp "$(dirname "$bashrc")/.bashrc.nba-XXXXXXXX")
trap 'rm -f -- "$staged"; if [[ -n $download ]]; then rm -f -- "$download"; fi' EXIT
managed='# NBA simulation mise shims'
# shellcheck disable=SC2016
printf 'eval "$(%q activate bash --shims)" %s\n' "$mise_bin" "$managed" >"$staged"
if [[ -f $bashrc ]]; then
  awk -v marker="$managed" 'substr($0, length($0) - length(marker) + 1) != marker &&
    $0 != "eval \"$(mise activate bash --shims)\""' "$bashrc" >>"$staged"
  chmod --reference="$bashrc" "$staged"
fi
mv -T -- "$staged" "$bashrc"
"$mise_bin" trust --quiet
"$mise_bin" install
"$mise_bin" run setup
