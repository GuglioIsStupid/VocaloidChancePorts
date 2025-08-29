local playroom = {}

local buttons3DS = {
    {x1 = 32, y1 = 13,  x2 = 52, y2 = 34,  actionName = "paintAction"},
    {x1 = 32, y1 = 42,  x2 = 52, y2 = 63,  actionName = "growAction"},
    {x1 = 32, y1 = 68,  x2 = 52, y2 = 89,  actionName = "spinAction"},
    {x1 = 32, y1 = 94,  x2 = 52, y2 = 108, actionName = "bgAction"},
    {x1 = 32, y1 = 122, x2 = 52, y2 = 142, actionName = "unknownAction"},
    {x1 = 32, y1 = 148, x2 = 52, y2 = 168, actionName = "unknownAction"},
    {x1 = 32, y1 = 176, x2 = 52, y2 = 198, actionName = "unknownAction"},
    {x1 = 32, y1 = 202, x2 = 52, y2 = 222, actionName = "leaveAction"},
}

local colors = {
    {name="red",     color={1,0,0,1}},
    {name="orange",  color={1,0.5,0,1}},
    {name="yellow",  color={1,1,0,1}},
    {name="green",   color={0,1,0,1}},
    {name="cyan",    color={0,1,1,1}},
    {name="blue",    color={0,0,1,1}},
    {name="purple",  color={0.5,0,0.5,1}},
    {name="pink",    color={1,0.5,0.75,1}},
    {name="white",   color={1,1,1,1}},
    {name="black",   color={0,0,0,1}},
    {name="eraser",  color=nil}
}

local colorButtons = {}
local colorButtonWidth, colorButtonHeight = 10, 10
local colorButtonSpacing = 5
local colorPickerX = 20 -- left of buttons
local colorPickerY = 15

local currentAction = nil
local charScale = 1
local charRotation = 1

local actions = {
    paintAction = function()
        if currentAction == "paintAction" then
            currentAction = nil
        else
            currentAction = "paintAction"
        end
    end,
    growAction = function() currentAction = "growAction" end,
    spinAction = function() currentAction = "spinAction" end,
    bgAction = function() currentAction = "bgAction" end,
    unknownAction = function() currentAction = "unknownAction" end,
    leaveAction = function() switchState(gamble) end
}

local boundries3DS = {x1 = 60, y1 = 10, x2 = 310, y2 = 230}

local moving = false
local currentTime = 0
local estimatedEndMoveTime = 10
local objects = {}

local grabbedObj = nil
local grabOffsetX, grabOffsetY = 0, 0

local painting = false
local paintLines = {}
local currentLine = nil
local selectedColor = {1,0,0,1}

function playroom:load()
    objects = {}
    for _, char in ipairs(Gacha.lastChars) do
        local _, _, w, h
        if Gacha.chars[char].getViewport then
            _, _, w, h = Gacha.chars[char]:getViewport()
        else
            w, h = Gacha.chars[char]:getWidth(), Gacha.chars[char]:getHeight()
        end
        table.insert(objects, {
            x = love.math.random(boundries3DS.x1, boundries3DS.x2 - w),
            y = love.math.random(boundries3DS.y1, boundries3DS.y2 - h),
            size = 1,
            char = char,
            targetPosition = {x = 0, y = 0},
            startPosition = nil,
            waitTime = 0,
            skipMoveThisCycle = false,
            grabbed = false
        })
    end

    for i, c in ipairs(colors) do
        table.insert(colorButtons, {
            x1 = colorPickerX,
            y1 = colorPickerY + (i-1)*(colorButtonHeight + colorButtonSpacing),
            x2 = colorPickerX + colorButtonWidth,
            y2 = colorPickerY + (i-1)*(colorButtonHeight + colorButtonSpacing) + colorButtonHeight,
            colorData = c,
        })
    end
end

function playroom:drawBottomScreen(ctx)
    love.graphics.draw(ctx.assets.bg, 0, 0)
    local w, h = love.graphics.getDimensions("bottom")
    love.graphics.draw(ctx.assets.paintbg, 0, 0, 0, (w / ctx.assets.paintbg:getWidth()), (h / ctx.assets.paintbg:getHeight()))

    for _, obj in ipairs(objects) do
        love.graphics.draw(ctx.assets.charSheet, Gacha.chars[obj.char], obj.x, obj.y, 0, obj.size, obj.size)
    end

    if painting then
        for _, btn in ipairs(colorButtons) do
            if btn.colorData.color then
                love.graphics.setColor(btn.colorData.color)
            else
                love.graphics.setColor(0.9,0.9,0.9,1)
            end
            love.graphics.rectangle("fill", btn.x1, btn.y1, colorButtonWidth, colorButtonHeight)
            love.graphics.setColor(1,1,1,1)
            love.graphics.rectangle("line", btn.x1, btn.y1, colorButtonWidth, colorButtonHeight)
        end

        for _, line in ipairs(paintLines) do
            if #line > 1 then
                for i = 2, #line do
                    local p1, p2 = line[i-1], line[i]
                    love.graphics.setColor(p2.color or {1,0,0,1})
                    love.graphics.line(p1.x, p1.y, p2.x, p2.y)
                end
            end
        end
        love.graphics.setColor(1,1,1,1)
    end
end

function playroom:drawTopScreen(ctx)
    love.graphics.draw(ctx.assets.bg, 0, 0)
end

local pressedButtons = false
function playroom:touchpressed(_, x, y)
    -- buttons work even when painting
    for _, button in ipairs(buttons3DS) do
        if x >= button.x1 and x <= button.x2 and y >= button.y1 and y <= button.y2 then
            pressedButtons = true
            actions[button.actionName]()
            return
        end
    end

    for _, btn in ipairs(colorButtons) do
        if x >= btn.x1 and x <= btn.x2 and y >= btn.y1 and y <= btn.y2 then
            if btn.colorData.color then
                selectedColor = btn.colorData.color
            else
                selectedColor = nil
            end
            return
        end
    end

    if currentAction == "paintAction" and not pressedButtons then
        -- if in boundries3DS then
        if x >= boundries3DS.x1 and x <= boundries3DS.x2 and y >= boundries3DS.y1 and y <= boundries3DS.y2 then
            currentLine = {}
            table.insert(paintLines, currentLine)
            table.insert(currentLine, {x=x, y=y, color=selectedColor})
        end
    else
        -- grab characters
        for _, obj in ipairs(objects) do
            local quad = Gacha.chars[obj.char]
            local _, _, w, h
            if quad.getViewport then
                _, _, w, h = quad:getViewport()
            else
                w, h = quad:getWidth(), quad:getHeight()
            end
            w, h = w * obj.size, h * obj.size
            if x >= obj.x and x <= obj.x + w and y >= obj.y and y <= obj.y + h then
                grabbedObj = obj
                obj.grabbed = true
                obj.skipMoveThisCycle = true
                grabOffsetX = x - obj.x
                grabOffsetY = y - obj.y
                break
            end
        end
    end

    pressedButtons = false
end

function playroom:touchmoved(_, x, y)
    if grabbedObj then
        grabbedObj.x = x - grabOffsetX
        grabbedObj.y = y - grabOffsetY
    elseif currentAction == "paintAction" and currentLine then
        if x < boundries3DS.x1 or x > boundries3DS.x2 or y < boundries3DS.y1 or y > boundries3DS.y2 then
            return
        end

        if selectedColor then
            table.insert(currentLine, {x=x, y=y, color=selectedColor})
        else
            local eraseRadius = 10
            for _, line in ipairs(paintLines) do
                for i = #line, 1, -1 do
                    local px, py = line[i].x, line[i].y
                    if (px - x)^2 + (py - y)^2 <= eraseRadius^2 then
                        table.remove(line, i)
                    end
                end
            end
        end
    end
end

function playroom:touchreleased(_, x, y)
    currentLine = nil
    if grabbedObj then
        grabbedObj.grabbed = false
        grabbedObj = nil
    end
end

function playroom:update(dt)
    painting = (currentAction == "paintAction")

    if painting then return end

    currentTime = currentTime + dt

    if not moving then
        for _, obj in ipairs(objects) do
            obj.startPosition = nil
            obj.skipMoveThisCycle = not not obj.grabbed
            obj.waitTime = love.math.random()
        end
        moving = true
        currentTime = 0
        estimatedEndMoveTime = 5
    else
        local tGlobal = math.min(currentTime / estimatedEndMoveTime, 1)
        for _, obj in ipairs(objects) do
            if not obj.grabbed and not obj.skipMoveThisCycle and currentTime >= obj.waitTime then
                if not obj.startPosition then
                    obj.startPosition = {x=obj.x, y=obj.y}
                    obj.targetPosition = {
                        x = love.math.random(boundries3DS.x1, boundries3DS.x2 - obj.size * 32),
                        y = love.math.random(boundries3DS.y1, boundries3DS.y2 - obj.size * 32)
                    }
                end
                local t = math.min((currentTime - obj.waitTime)/estimatedEndMoveTime, 1)
                obj.x = obj.startPosition.x + (obj.targetPosition.x - obj.startPosition.x) * t
                obj.y = obj.startPosition.y + (obj.targetPosition.y - obj.startPosition.y) * t
            end
        end

        if tGlobal >= 1 then
            moving = false
            for _, obj in ipairs(objects) do
                obj.startPosition = nil
                obj.skipMoveThisCycle = false
            end
        end
    end
end

function playroom:unload()
    paintLines = {}
end

return playroom
