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
    TestRunner.run(scenario)
    return
end

-- Normal game init
local function init()
    gfx.setBackgroundColor(gfx.kColorWhite)
    gfx.clear()

    gfx.drawTextAligned("*SLOT ROGUE*", 200, 100, kTextAlignment.center)
    gfx.drawTextAligned("Press A to start", 200, 140, kTextAlignment.center)
end

init()

function playdate.update()
    gfx.sprite.update()
    playdate.timer.updateTimers()
end

-- Debug: handle serial messages when running interactively
function playdate.serialMessageReceived(message)
    print("Received: " .. message)

    if string.find(message, "goto:") == 1 then
        local scene = string.sub(message, 6)
        print("Switching to scene: " .. scene)
    elseif message == "dump" then
        print("STATE:{}")
    elseif string.find(message, "set:") == 1 then
        local kv = string.sub(message, 5)
        local k, v = kv:match("(.+)=(.+)")
        print("Set " .. tostring(k) .. " = " .. tostring(v))
    end
end
