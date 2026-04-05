#!/bin/bash
# playdate-test.sh — Run a test scenario in the Playdate Simulator
#
# Usage: ./playdate-test.sh [scenarioName]
# Default scenario: smoke

set -e

SCENARIO="${1:-smoke}"
SDK="${PLAYDATE_SDK_PATH:-$HOME/Developer/PlaydateSDK}"
SIM="$SDK/bin/Playdate Simulator.app/Contents/MacOS/Playdate Simulator"

if [ ! -f "$SIM" ]; then
    echo "ERROR: Playdate Simulator not found at $SIM"
    echo "Set PLAYDATE_SDK_PATH to your SDK location"
    exit 1
fi

# 1. Compile
echo "=== BUILDING ==="
"$SDK/bin/pdc" source/ game.pdx

# 2. Run test scenario, capture stdout, wait for exit
echo "=== RUNNING: $SCENARIO ==="
"$SIM" game.pdx "$SCENARIO" 2>&1 | tee /tmp/playdate-run.log

# 3. Parse results from log
echo "=== RESULTS ==="
if grep -q '^RESULT:' /tmp/playdate-run.log; then
    grep '^RESULT:' /tmp/playdate-run.log
else
    echo "No RESULT line found in output"
    exit 1
fi
