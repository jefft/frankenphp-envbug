#!/usr/bin/env bash
# Reproduce: FrankenPHP env propagation is broken in CGI mode (PHP 8.4.22).
#
# Three variants tested:
#   1. env directive in php {} block         → 100% failure
#   2. env directive in frankenphp {} global → 100% failure
#   3. Shell-level env vars (FOO=hello …)    → ~50% failure (intermittent)
#
# Root cause: in non-worker (CGI) mode, FrankenPHP spawns threads that
# inconsistently inherit env vars.  The Caddyfile 'env' directive appears
# never to take effect at all.
#
# Workaround: detect test-mode from REQUEST_URI (always available from the
# HTTP request) and set env vars via putenv() in PHP before they're read.

set -euo pipefail

PORT=9099
FRANKENPHP=/run/system-manager/sw/bin/frankenphp
DIR="$(cd "$(dirname "$0")" && pwd)"
REQUESTS=30

run_test() {
    local label="$1" config="$2" env_cmd="${3:-}"
    echo "=== $label ==="
    pkill -f "frankenphp.*$PORT" 2>/dev/null || true
    sleep 0.5
    rm -f ~/.config/caddy/autosave.json
    eval "cd '$DIR' && $env_cmd $FRANKENPHP run --config '$config' >/dev/null 2>&1 &"
    sleep 3
    local ok=0 fail=0
    for ((i=1; i<=REQUESTS; i++)); do
        local resp
        resp=$(curl -s "http://127.0.0.1:$PORT/index.php")
        if echo "$resp" | grep -q "FOO: 'hello'"; then
            ok=$((ok+1))
        else
            # Only print first 3 failures to keep output compact
            if [ $fail -lt 3 ]; then echo "  req $i: $resp"; fi
            fail=$((fail+1))
        fi
    done
    echo "  OK: $ok / $REQUESTS, FAIL: $fail"
    pkill -f "frankenphp.*$PORT" 2>/dev/null || true
    sleep 0.5
}

run_test "env in php {} block"     "$DIR/Caddyfile-php.caddyfile"
run_test "env in frankenphp {}"    "$DIR/Caddyfile-global.caddyfile"
run_test "shell env vars"          "$DIR/Caddyfile-shell.caddyfile" "FOO=hello"
