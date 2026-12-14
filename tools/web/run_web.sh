#!/bin/bash
# Builds the GMMediaPipe demo for HTML5 (Igor), serves it and runs the autotest in headless Edge (software WebGL).
# Laptop (Windows, Git Bash):  bash tools/web/run_web.sh [work folder]      NOBUILD=1: run the last build again
# EDGE_HOST=<ssh name>: run Edge on that Windows PC instead (a loaded laptop takes seconds per picture)
# Needs GameNetworkingSockets/tools/html5_check (build_html5.ps1, serve.py): GNS=<that repository's folder>
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GNS="${GNS:-/d/Github/GameNetworkingSockets}"
WORK="${1:-$LOCALAPPDATA/Temp/gmx_gmmediapipe_web}"
WORK="$(cygpath -u "$WORK")"
mkdir -p "$WORK"
if [ -z "${NOBUILD:-}" ]; then
    echo "== build"
    powershell -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$GNS/tools/html5_check/build_html5.ps1")" \
        -Project "$(cygpath -w "$ROOT/source/GMMediaPipe_gml/GMMediaPipe.yyp")" -Out "$(cygpath -w "$WORK")"
    [ -f "$WORK/out/game.zip" ] || { echo "BUILD FAILED"; grep -iE "error" "$WORK/build.log" | head -20; exit 1; }
    rm -rf "$WORK/site"; mkdir -p "$WORK/site"; (cd "$WORK/site" && unzip -q ../out/game.zip)
fi
PORT=$((20000 + RANDOM % 20000))
python "$GNS/tools/html5_check/serve.py" "$(cygpath -w "$WORK/site")" $PORT > "$WORK/serve.log" 2>&1 &
SERVER=$!
sleep 1
RUN="$WORK/run"; rm -rf "$RUN"
echo "== run (port $PORT, output $RUN)"
node "$ROOT/tools/web/mp_cdp.mjs" "http://127.0.0.1:$PORT/index.html?autotest=1" "$(cygpath -w "$RUN")" "$(cygpath -w "${PLAN:-$ROOT/tools/web/plan_autotest.json}")"
kill $SERVER 2>/dev/null
rm -rf "$RUN"/profile_* 2>/dev/null
grep -E "FAIL|SKIP|RESULT|info|checks|\[exception\]|\[dialog\]|\[timeout\]|\[eval\]|\[stack\]|\[scope\]|Unhandled|\[cdp-error\]" "$RUN/console.txt"
