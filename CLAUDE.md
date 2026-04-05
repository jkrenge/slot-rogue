# Slot Rogue — Playdate Game

A roguelike slot machine game for the Playdate handheld console.

## Environment
- SDK: /Users/julian/Developer/PlaydateSDK
- Compiler: pdc (`$PLAYDATE_SDK_PATH/bin/pdc`)
- Simulator: `$PLAYDATE_SDK_PATH/bin/Playdate Simulator.app`

## Dev Workflow — pd.sh

All development goes through `./pd.sh`:

```bash
./pd.sh build                # Compile source/ → game.pdx
./pd.sh test [scenario]      # Build + run test + check pass/fail (default: smoke)
./pd.sh screenshot [name]    # Build + capture screenshot to ~/Desktop/playdate-screenshots/
./pd.sh open                 # Build + open in Simulator interactively
./pd.sh stop                 # Kill the Simulator
./pd.sh clean                # Remove game.pdx
```

## How Testing Works

The test loop is fully automated — no GUI interaction needed:

1. `pdc` compiles `source/` → `game.pdx`
2. Simulator launches with scenario name as `argv[2]`
3. `main.lua` routes to `TestRunner.run(scenario)`
4. Test runner draws results to screen over 3 frames:
   - Frame 1: draw initial content
   - Frame 2: run assertions, draw results
   - Frame 3: capture screenshot, exit
5. Screenshot filename encodes results: `test_<scenario>_PASS_p3_f0.png`
6. `pd.sh` parses the filename to determine pass/fail

**Important**: Lua `print()` does NOT go to stdout on this SDK version. All
test output is communicated via screenshot filenames and the screenshot image
itself (which renders detailed results).

### Adding Test Scenarios

In `source/test_runner.lua`, add a new `elseif` in the frame 2 block:

```lua
elseif _scenario == "mytest" then
    assert_eq("label", "expected", tostring(actual_value))
    -- ...more assertions...
```

Then run: `./pd.sh test mytest`

## Screenshots

Screenshots are saved to `~/Desktop/playdate-screenshots/` as PNG files (400×240, 1-bit).

- `./pd.sh screenshot` → captures the title screen
- `./pd.sh test smoke` → captures test results overlay
- In code: `playdate.simulator.writeToFile(gfx.getDisplayImage(), "~/Desktop/playdate-screenshots/name.png")`

To view a screenshot from Claude Code, use the Read tool on the PNG file path.

## Project Structure

```
slot-rogue/
  source/
    main.lua          # Entry point — routes to test_runner via argv[2]
    test_runner.lua   # In-game test harness (draws results to screen)
    game/             # Game modules
    images/           # PNG assets (400×240, 1-bit)
    sounds/           # WAV/MP3 assets
    pdxinfo           # Bundle metadata (com.jkrenge.slotrogue)
  game.pdx/           # Compiled output (gitignored)
  pd.sh               # Dev manager script
  CLAUDE.md
```

## Lua Conventions

- All game modules in `source/game/`
- Use `import "game/module"` (not `require`)
- 400×240 display, 1-bit (black/white only, use dither patterns for grays)
- Target 30fps; use `playdate.graphics.sprite` system
- Crank: `playdate.getCrankPosition()` → 0–360 degrees
- JSON: `playdate.json.encode(table)` / `playdate.json.decode(string)`
- Simulator check: `playdate.isSimulator` (variable, not function — returns 1 or nil)
- Simulator-only APIs: `playdate.simulator.writeToFile()`, `playdate.simulator.exit()`

## Debug Protocol (Interactive Mode)

When running with `./pd.sh open`, the game responds to serial messages via
`playdate.serialMessageReceived()`:

- `!msg goto:<sceneName>` — jump to a scene
- `!msg set:<key>=<value>` — set a debug variable
- `!msg dump` — print game state
- `!msg screenshot` — capture screenshot

## Key Pitfalls

- `import` runs code only once globally — don't use for hot-reloading
- No `require` — always use `import`
- Simulator is 3–5× faster than hardware — validate on device before release
- 1-bit display: only black/white
- Avoid Lua table allocation in `playdate.update()` — triggers GC spikes
- `print()` goes to Simulator's internal console, NOT to stdout
- `playdate.simulator.writeToFile()` path must use `~/` prefix and `.png` extension
- Directories in writeToFile path must already exist
- `getDisplayImage()` captures the buffer from the previous frame, not current draws
