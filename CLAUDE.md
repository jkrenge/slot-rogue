# Slot Rogue — Playdate Game

A roguelike slot machine game for the Playdate handheld console.

## Environment
- SDK: ~/Developer/PlaydateSDK (set PLAYDATE_SDK_PATH)
- Compiler: pdc (in $PLAYDATE_SDK_PATH/bin)
- Simulator: $PLAYDATE_SDK_PATH/bin/Playdate Simulator.app

## Build
```bash
pdc source/ game.pdx
```
Errors go to stdout. Exit code 0 = success.

## Run in Simulator (macOS)
```bash
# Interactive run
open game.pdx

# Automated test run — pass scenario via argv, reads stdout, game exits when done
"$PLAYDATE_SDK_PATH/bin/Playdate Simulator.app/Contents/MacOS/Playdate Simulator" \
    game.pdx <scenarioName>
```

## Test Harness (source/test_runner.lua)
- Pass test scenario name as argv[2] at launch
- Game prints `RESULT:<json>` lines to stdout
- Game calls playdate.simulator.exit() when assertions complete
- Screenshots written to game data folder via playdate.simulator.writeToFile()

## Project Structure
```
slot-rogue/
  source/
    main.lua          # Entry point — checks argv[2] for test mode
    test_runner.lua   # In-game test harness
    game/             # Game modules
    images/           # PNG assets
    sounds/           # WAV/MP3 assets
  game.pdx/           # Compiled output (gitignored)
  playdate-test.sh    # Shell runner for Claude Code
  CLAUDE.md
```

## Lua Conventions
- All game modules in source/game/
- Use import "game/module" (not require)
- 400×240 display, 1-bit (black/white only)
- Target 30fps; use playdate.graphics.sprite system
- Crank: playdate.getCrankPosition() → 0–360 degrees
- playdate.isSimulator → true in Simulator, false on device

## Live Debug Protocol (Tier 2 — Simulator console or serial)
When running interactively, type in the Simulator Lua console:
- `!msg goto:<sceneName>` — jump to a scene
- `!msg set:<key>=<value>` — set a debug variable
- `!msg dump` — print game state as JSON to stdout

## Key Pitfalls
- `import` runs code only once globally — don't use for hot-reloading
- No `require` — always use `import`
- Simulator is 3–5× faster than hardware — validate on device before release
- 1-bit display: only black/white (use dither patterns for grays)
- Avoid Lua table allocation in playdate.update() — triggers GC spikes
- stdout capture reliable on macOS; use file fallback on Linux
