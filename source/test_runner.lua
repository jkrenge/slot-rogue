local json = playdate.datastore

TestRunner = {}

function TestRunner.run(scenario)
    local results = { scenario = scenario, passed = 0, failed = 0, tests = {} }

    local function assert_eq(label, expected, actual)
        local ok = (expected == actual)
        results.tests[#results.tests + 1] = {
            label = label,
            ok = ok,
            expected = expected,
            actual = actual
        }
        if ok then
            results.passed = results.passed + 1
        else
            results.failed = results.failed + 1
        end
    end

    local function assert_true(label, value)
        assert_eq(label, true, value)
    end

    -- Run the chosen scenario
    if scenario == "smoke" then
        assert_true("game loads", true)
        assert_eq("display width", 400, playdate.display.getWidth())
        assert_eq("display height", 240, playdate.display.getHeight())
    else
        results.tests[#results.tests + 1] = {
            label = "unknown scenario: " .. scenario,
            ok = false,
            expected = "valid scenario",
            actual = scenario
        }
        results.failed = results.failed + 1
    end

    -- Emit machine-readable result line to stdout
    print("RESULT:" .. playdate.datastore.writeToString(results))

    -- Screenshot for visual verification
    if playdate.simulator then
        playdate.simulator.writeToFile(
            playdate.graphics.getDisplayImage(),
            "test_" .. scenario .. ".png"
        )
    end

    -- Exit cleanly
    if playdate.simulator then
        playdate.simulator.exit()
    end
end
