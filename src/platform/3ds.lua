local Base = require("platform.base")

local Platform3DS = setmetatable({}, { __index = Base })

function Platform3DS:getFontSize()
    return 14
end

function Platform3DS:getBallTweenPos()
    return {
        startX = 75, startY = 200,
        endX = 75, endY = 239,

        startX2 = 150, startY2 = -50,
        endX2 = 150, endY2 = 50
    }
end

function Platform3DS:getTransitionPos()
    return {
        x = 150,
        y = 50
    }
end

return Platform3DS
