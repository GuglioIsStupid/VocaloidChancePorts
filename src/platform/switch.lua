local Base = require("platform.base")

local PlatformSwitch = setmetatable({}, { __index = Base })

function PlatformSwitch:getFontSize()
    return 20
end

function PlatformSwitch:getScale()
    return 2.0
end

function PlatformSwitch:getMode()
    return "1080"
end

function PlatformSwitch:getBallTweenPos()
    return {
        startX = 484, startY = 664,
        endX = 484, endY = 780,

        startX2 = 600, startY2 = -50,
        endX2 = 600, endY2 = 280
    }
end

function PlatformSwitch:getTransitionPos()
    return {
        x = 580,
        y = 300
    }
end

return PlatformSwitch
