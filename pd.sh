#!/bin/bash
# pd.sh — Playdate development manager
#
# Usage:
#   ./pd.sh build                  Compile source/ → game.pdx
#   ./pd.sh test [scenario]        Build + run test + check results (default: smoke)
#   ./pd.sh screenshot [name]      Build + capture screenshot of current state
#   ./pd.sh open                   Build + open in Simulator interactively
#   ./pd.sh stop                   Kill the Simulator
#   ./pd.sh clean                  Remove game.pdx
#
# Output:
#   Screenshots go to ~/Desktop/playdate-screenshots/
#   Test results are encoded in screenshot filenames:
#     test_<scenario>_PASS_p<n>_f0.png  — all passed
#     test_<scenario>_FAIL_p<n>_f<m>.png — some failed
#   The screenshot image itself shows detailed test results.

set -euo pipefail

SDK="${PLAYDATE_SDK_PATH:-/Users/julian/Developer/PlaydateSDK}"
PDC="$SDK/bin/pdc"
SIM="$SDK/bin/Playdate Simulator.app/Contents/MacOS/Playdate Simulator"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
SOURCE_DIR="$PROJECT_DIR/source"
PDX="$PROJECT_DIR/game.pdx"
SCREENSHOT_DIR="$HOME/Desktop/playdate-screenshots"

SIM_TIMEOUT=15

mkdir -p "$SCREENSHOT_DIR"

# ── Helpers ─────────────────────────────────────────────

check_sdk() {
    if [ ! -f "$PDC" ]; then
        echo "ERROR: pdc not found at $PDC"
        echo "Set PLAYDATE_SDK_PATH to your Playdate SDK directory"
        exit 1
    fi
}

do_build() {
    echo "Building..."
    if "$PDC" "$SOURCE_DIR" "$PDX" 2>&1; then
        echo "Build OK"
    else
        echo "BUILD FAILED"
        return 1
    fi
}

kill_simulator() {
    pkill -f "Playdate Simulator" 2>/dev/null || true
    sleep 0.5
}

# Run Simulator with scenario, wait for it to exit or timeout
run_and_wait() {
    local scenario="${1:-}"
    local args=("$PDX")
    if [ -n "$scenario" ]; then
        args+=("$scenario")
    fi

    "$SIM" "${args[@]}" 2>&1 &
    local pid=$!

    local elapsed=0
    while kill -0 $pid 2>/dev/null; do
        sleep 1
        elapsed=$((elapsed + 1))
        if [ $elapsed -ge $SIM_TIMEOUT ]; then
            echo "Simulator timeout (${SIM_TIMEOUT}s), killing"
            kill $pid 2>/dev/null || true
            sleep 1
            kill -9 $pid 2>/dev/null || true
            return 1
        fi
    done
    return 0
}

# ── Commands ────────────────────────────────────────────

cmd_build() {
    check_sdk
    do_build
}

cmd_test() {
    check_sdk
    kill_simulator
    do_build || return 1

    local scenario="${1:-smoke}"
    echo "Testing: $scenario"

    # Clear previous test screenshots for this scenario
    rm -f "$SCREENSHOT_DIR/test_${scenario}_"*.png

    if ! run_and_wait "$scenario"; then
        echo "FAIL: Simulator did not exit cleanly"
        return 1
    fi

    # Find the result screenshot (filename encodes pass/fail)
    local result_file
    result_file=$(ls "$SCREENSHOT_DIR/test_${scenario}_"*.png 2>/dev/null | head -1)

    if [ -z "$result_file" ]; then
        echo "FAIL: No result screenshot found"
        return 1
    fi

    local basename
    basename=$(basename "$result_file" .png)
    echo "Result: $basename"
    echo "Screenshot: $result_file"

    # Parse status from filename: test_<scenario>_<STATUS>_p<n>_f<m>
    if echo "$basename" | grep -q "_PASS_"; then
        echo "ALL TESTS PASSED"
        return 0
    else
        echo "TESTS FAILED"
        return 1
    fi
}

cmd_screenshot() {
    check_sdk
    kill_simulator
    do_build || return 1

    local name="${1:-screenshot}"
    echo "Capturing screenshot..."

    # Clear previous
    rm -f "$SCREENSHOT_DIR/${name}.png"
    rm -f "$SCREENSHOT_DIR/screenshot.png"

    if ! run_and_wait "__screenshot__"; then
        echo "FAIL: Simulator did not exit cleanly"
        return 1
    fi

    # The __screenshot__ scenario writes to screenshot.png
    local src="$SCREENSHOT_DIR/screenshot.png"
    local dst="$SCREENSHOT_DIR/${name}.png"

    if [ ! -f "$src" ]; then
        echo "FAIL: No screenshot captured"
        return 1
    fi

    if [ "$name" != "screenshot" ]; then
        mv "$src" "$dst"
    else
        dst="$src"
    fi

    echo "Screenshot: $dst"
}

cmd_open() {
    check_sdk
    kill_simulator
    do_build || return 1
    echo "Opening in Simulator..."
    open "$PDX"
}

cmd_stop() {
    kill_simulator
    echo "Simulator stopped"
}

cmd_clean() {
    rm -rf "$PDX"
    echo "Cleaned"
}

# ── Main ────────────────────────────────────────────────

CMD="${1:-help}"
shift || true

case "$CMD" in
    build)      cmd_build "$@" ;;
    test)       cmd_test "$@" ;;
    screenshot) cmd_screenshot "$@" ;;
    open)       cmd_open "$@" ;;
    stop)       cmd_stop "$@" ;;
    clean)      cmd_clean "$@" ;;
    help|*)
        echo "pd.sh — Playdate development manager"
        echo ""
        echo "Commands:"
        echo "  build                Compile source/ → game.pdx"
        echo "  test [scenario]      Build + run test (default: smoke)"
        echo "  screenshot [name]    Build + capture screenshot"
        echo "  open                 Build + open Simulator interactively"
        echo "  stop                 Kill the Simulator"
        echo "  clean                Remove game.pdx"
        echo ""
        echo "Screenshots: ~/Desktop/playdate-screenshots/"
        ;;
esac
