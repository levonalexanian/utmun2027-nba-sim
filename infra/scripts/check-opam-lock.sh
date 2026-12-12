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
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
{
    printf 'opam-version: "2.0"\nsynopsis: "Check the backend lock"\nmaintainer: "Local lock check"\ndepends: [\n%s\n%s\n]\nconflicts: [\n' "$direct" "$locked"
    sed -E 's/\{[^}]*\}//g' <<<"$direct" | grep -oE '"[a-zA-Z0-9_+-]+"' |
        while read -r package; do
            if ! grep -Fxq "${package//\"/}" <<<"$locked_names"; then printf '%s\n' "$package"; fi
        done
    printf ']\n'
} >"$work/lockcheck.opam"
opam install --quiet --show-actions --assume-depexts --with-test --with-dev-setup "$work/lockcheck.opam" >/dev/null
