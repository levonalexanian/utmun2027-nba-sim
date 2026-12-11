#!/usr/bin/env bash
set -euo pipefail
cd "${1:-backend}"
direct=$(opam show --just-file --field=depends --raw ./nba_sim.opam)
locked=$(opam show --just-file --field=depends --raw ./nba_sim.opam.locked)
locked_names=$(awk -F'"' '/^"/ {print $2}' <<<"$locked")
while IFS= read -r name; do
    if ! grep -Fxq "$name" <<<"$locked_names"; then
        printf 'Direct dependency %s is missing from nba_sim.opam.locked. Refresh the lock.\n' "$name" >&2
        exit 1
    fi
done < <(awk -F'"' '/^"/ && $0 !~ /\{with-doc\}$/ {print $2}' <<<"$direct")
