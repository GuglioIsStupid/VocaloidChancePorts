local Base = require("platform.base")

local PlatformPSP = setmetatable({}, { __index = Base })

function PlatformPSP:getFontSize()
    return 12
end

function PlatformPSP:getTweenPos()
    return {
        startX = 180, startY = 250,
        endX = 180, endY = 280
    }
end

function PlatformPSP:getBallTweenPos()
    return {
        startX = 210, startY = 240,
        endX = 210, endY = 300,

        startX2 = 250, startY2 = -50,
        endX2 = 250, endY2 = 100
    }
end

function PlatformPSP:getTransitionPos()
    return {
        x = 145,
        y = 25
    }
end

return PlatformPSP
