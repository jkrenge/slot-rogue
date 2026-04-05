TestRunner = {}

local SCREENSHOT_DIR <const> = "~/Desktop/playdate-screenshots/"
local gfx <const> = playdate.graphics

-- Internal state
local _scenario = nil
local _frame = 0
local _done = false

local function drawTitleScreen()
    gfx.setBackgroundColor(gfx.kColorWhite)
    gfx.clear()
    gfx.drawTextAligned("*SLOT ROGUE*", 200, 100, kTextAlignment.center)
    gfx.drawTextAligned("Press A to start", 200, 140, kTextAlignment.center)
end

-- Draw test results onto the screen so they're readable from the screenshot
local function drawResults(scenario, passed, failed, details)
    gfx.setBackgroundColor(gfx.kColorWhite)
    gfx.clear()

    local y = 10
    gfx.drawText("*TEST: " .. scenario .. "*", 10, y)
    y = y + 25

    if failed == 0 then
        gfx.drawText("STATUS: PASS (" .. passed .. "/" .. (passed + failed) .. ")", 10, y)
    else
        gfx.drawText("STATUS: FAIL (" .. passed .. "/" .. (passed + failed) .. ")", 10, y)
    end
    y = y + 25

    for _, detail in ipairs(details) do
        local prefix = detail.ok and "[OK]" or "[FAIL]"
        gfx.drawText(prefix .. " " .. detail.label, 10, y)
        if not detail.ok then
            y = y + 18
            gfx.drawText("  expected: " .. detail.expected .. " got: " .. detail.actual, 10, y)
        end
        y = y + 18
    end
end

-- Pending results to capture on the next frame
local _pendingResults = nil

local function scheduleFinish(passed, failed, details)
    -- Draw results onto screen now (will be flushed at end of this update)
    drawResults(_scenario, passed, failed, details)
    _pendingResults = { passed = passed, failed = failed, details = details }
end

local function captureAndExit()
    local r = _pendingResults
    local status = (r.failed == 0) and "PASS" or "FAIL"
    local filename = "test_" .. _scenario .. "_" .. status .. "_p" .. r.passed .. "_f" .. r.failed .. ".png"

    -- Now the display buffer has our results rendered
    if playdate.isSimulator then
        playdate.simulator.writeToFile(
            gfx.getDisplayImage(),
            SCREENSHOT_DIR .. filename
        )
    end

    -- Also write to game save data
    playdate.datastore.write({
        scenario = _scenario,
        status = status,
        passed = r.passed,
        failed = r.failed,
        details = r.details,
    })

    _done = true

    if playdate.isSimulator then
        playdate.simulator.exit()
    end
end

function TestRunner.run(scenario)
    _scenario = scenario
    _frame = 0
    _done = false

    function playdate.update()
        _frame = _frame + 1
        if _done then return end

        if _frame == 1 then
            -- Frame 1: draw initial content
            drawTitleScreen()

        elseif _frame == 2 then
            -- Frame 2: for __screenshot__ mode, capture the title screen and exit
            if _scenario == "__screenshot__" then
                if playdate.isSimulator then
                    playdate.simulator.writeToFile(
                        gfx.getDisplayImage(),
                        SCREENSHOT_DIR .. "screenshot.png"
                    )
                end
                _done = true
                if playdate.isSimulator then
                    playdate.simulator.exit()
                end
                return
            end

            -- Frame 2: run tests and draw results (will be flushed at frame end)
            local passed, failed = 0, 0
            local details = {}

            local function assert_eq(label, expected, actual)
                local ok = (expected == actual)
                details[#details + 1] = { label = label, ok = ok, expected = tostring(expected), actual = tostring(actual) }
                if ok then passed = passed + 1 else failed = failed + 1 end
            end

            if _scenario == "smoke" then
                assert_eq("game loads", "true", "true")
                assert_eq("display width", "400", tostring(playdate.display.getWidth()))
                assert_eq("display height", "240", tostring(playdate.display.getHeight()))
            else
                details[#details + 1] = { label = "unknown scenario", ok = false, expected = "valid", actual = _scenario }
                failed = 1
            end

            scheduleFinish(passed, failed, details)

        elseif _frame == 3 and _pendingResults then
            -- Frame 3: display buffer now has the results drawn — capture and exit
            captureAndExit()
        end
    end
end
