#!/usr/bin/env bash
set -euo pipefail

status=0
for file in "$@"; do
  [[ -f $file && ! -L $file ]] || continue
  LC_ALL=C grep -Iq '^' -- "$file" || continue

  if LC_ALL=C grep -qE $'[[:blank:]\r]$' -- "$file"; then
    printf 'File %q has trailing whitespace.\n' "$file"
    status=1
  fi

  case $(tail -c 2 -- "$file" | od -An -tx1 | tr -d ' \n') in
    0a0a)
      printf 'File %q has more than one final newline.\n' "$file"
      status=1
      ;;
    *0a) ;;
    *)
      printf 'File %q is missing its final newline.\n' "$file"
      status=1
      ;;
  esac
done
exit "$status"
