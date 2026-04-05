import "CoreLibs/object"
import "CoreLibs/graphics"
import "CoreLibs/sprites"
import "CoreLibs/timer"
import "CoreLibs/crank"

import "test_runner"

local gfx <const> = playdate.graphics

-- Route by argv if a test scenario was passed
local scenario = playdate.argv[2]
if scenario then
    -- TestRunner.run() overrides playdate.update() with its own loop
    TestRunner.run(scenario)
else
    -- Normal game init
    gfx.setBackgroundColor(gfx.kColorWhite)
    gfx.clear()
    gfx.drawTextAligned("*SLOT ROGUE*", 200, 100, kTextAlignment.center)
    gfx.drawTextAligned("Press A to start", 200, 140, kTextAlignment.center)

    function playdate.update()
        gfx.sprite.update()
        playdate.timer.updateTimers()
    end
end

-- Screenshot on demand: press B in normal mode to capture
function playdate.BButtonDown()
    if playdate.isSimulator then
        playdate.simulator.writeToFile(
            gfx.getDisplayImage(),
            "~/Desktop/playdate-screenshots/manual.png"
        )
        print("SCREENSHOT:~/Desktop/playdate-screenshots/manual.png")
    end
end

-- Debug: handle serial messages when running interactively
function playdate.serialMessageReceived(message)
    print("Received: " .. message)

    if string.find(message, "goto:") == 1 then
        local scene = string.sub(message, 6)
        print("Switching to scene: " .. scene)
    elseif message == "dump" then
        print("STATE:{}")
    elseif message == "screenshot" then
        if playdate.isSimulator then
            playdate.simulator.writeToFile(
                gfx.getDisplayImage(),
                "~/Desktop/playdate-screenshots/serial.png"
            )
            print("SCREENSHOT:~/Desktop/playdate-screenshots/serial.png")
        end
    elseif string.find(message, "set:") == 1 then
        local kv = string.sub(message, 5)
        local k, v = kv:match("(.+)=(.+)")
        print("Set " .. tostring(k) .. " = " .. tostring(v))
    end
end
