#!/usr/bin/env bash
set -euo pipefail
host=${DEV_HOST:-127.0.0.1}
export PORT=${PORT:-8080}
export DEV_PORT=${DEV_PORT:-5173}
for port in "$PORT" "$DEV_PORT"; do
    if [[ ! $port =~ ^[1-9][0-9]{0,4}$ ]] || (( port > 65535 )); then echo "Invalid development port." >&2; exit 1; fi
done
if [[ $host != 127.0.0.1 ]]; then
    [[ ${DEV_ALLOW_NETWORK:-} == 1 && ${ADMIN_TOKEN:-} =~ ^[a-zA-Z0-9._~-]{32,}$ ]] || {
        echo 'Network development requires DEV_ALLOW_NETWORK=1 and a separate admin token of at least 32 URL-safe characters.' >&2
        exit 1
    }
fi
case ${1:-both} in
    backend)
        cd backend
        export BIND_ADDRESS=127.0.0.1
        exec opam exec -- dune exec --watch ./src/bin/main.exe
        ;;
    frontend)
        export NODE_OPTIONS="${NODE_OPTIONS:+$NODE_OPTIONS }--dns-result-order=ipv4first"
        cd frontend
        exec ./node_modules/.bin/vite --host "$host" --port "$DEV_PORT" --strictPort
        ;;
    both)
        set -m
        "$0" backend &
        backend=$!
        "$0" frontend &
        frontend=$!
        cleanup() {
            kill -- "-$backend" "-$frontend" 2>/dev/null || true
            wait "$backend" "$frontend" 2>/dev/null || true
        }
        trap cleanup EXIT
        trap 'exit 130' INT
        trap 'exit 143' TERM
        wait -n "$backend" "$frontend"
        ;;
    *) exit 2 ;;
esac
