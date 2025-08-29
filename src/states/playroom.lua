local playroom = {}

-- Buttons for 3DS / Switch / PSP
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

-- Switch buttons layout
local firstSwitchButton = {x1 = 132, y1 = 40, x2 = 208, y2 = 104, actionName = "paintAction"}
local secondSwitchButton = {x1 = 132, y1 = 121, x2 = 207, y2 = 185, actionName = "growAction"}
local spacingY = secondSwitchButton.y1 - firstSwitchButton.y1

local buttonsSwitch = {firstSwitchButton, secondSwitchButton}
for i = 3, #buttons3DS do
    local prev = buttonsSwitch[i-1]
    buttonsSwitch[i] = {
        x1 = prev.x1,
        x2 = prev.x2,
        y1 = prev.y1 + spacingY,
        y2 = prev.y2 + spacingY,
        actionName = buttons3DS[i].actionName
    }
end

-- PSP buttons layout
local firstPSPButton  = {x1 = 20, y1 = 20, x2 = 80, y2 = 60, actionName = "paintAction"}
local secondPSPButton = {x1 = 20, y1 = 70, x2 = 80, y2 = 110, actionName = "growAction"}
spacingY = secondPSPButton.y1 - firstPSPButton.y1

local buttonsPSP = {firstPSPButton, secondPSPButton}
for i = 3, #buttons3DS do
    local prev = buttonsPSP[i-1]
    buttonsPSP[i] = {
        x1 = prev.x1,
        x2 = prev.x2,
        y1 = prev.y1 + spacingY,
        y2 = prev.y2 + spacingY,
        actionName = buttons3DS[i].actionName
    }
end

local buttons = {}

-- Colors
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
local colorPickerX = 20
local colorPickerY = 15
if love._console == "Switch" or love._console == "WiiU" then
    colorButtonWidth, colorButtonHeight = 30, 30
    colorButtonSpacing = 10
    colorPickerX = 75
    colorPickerY = 50
end

local currentAction = nil
local charScaleGrow = 1
local charRotation = 1

local virtualCursor = {x = 240, y = 135}
local cursorSpeed = 200
local cursorSize = 5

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
local boundriesSwitch = {x1 = 245, y1 = 27, x2 = 1247, y2 = 692}
local boundriesPSP = {x1 = 80, y1 = 20, x2 = 370, y2 = 220}
local boundries = {}
local charScale3DS = 1
local charScaleSwitch = 3
local charScalePSP = 2.25
local charScale = 1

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

-- Load playroom
function playroom:load()
    if love._console == "3DS" then
        boundries = boundries3DS
        charScale = charScale3DS
        buttons = buttons3DS
    elseif love._console == "Switch" then
        boundries = boundriesSwitch
        charScale = charScaleSwitch
        buttons = buttonsSwitch
    elseif love._console == "WiiU" then
        boundries = boundriesSwitch
        charScale = charScaleSwitch
        buttons = buttonsSwitch
    elseif love._console == "PSP" then
        boundries = boundriesPSP
        charScale = charScalePSP
        buttons = buttonsPSP
    end

    objects = {}
    for _, char in ipairs(Gacha.lastChars) do
        local _, _, w, h
        if Gacha.chars[char].getViewport then
            _, _, w, h = Gacha.chars[char]:getViewport()
        else
            w, h = Gacha.chars[char]:getWidth(), Gacha.chars[char]:getHeight()
        end
        table.insert(objects, {
            x = love.math.random(boundries.x1, boundries.x2 - w * charScale),
            y = love.math.random(boundries.y1, boundries.y2 - h * charScale),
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

function playroom:update(dt)
    painting = (currentAction == "paintAction")

    if love._console == "PSP" then
        local js = love.joystick.getJoysticks()[1]

        if js then
            local dx, dy = 0, 0
            if js:isGamepadDown("dpleft") then dy = dy - 1 end
            if js:isGamepadDown("dpright") then dy = dy + 1 end
            if js:isGamepadDown("dpup") then dx = dx - 1 end
            if js:isGamepadDown("dpdown") then dx = dx + 1 end

            virtualCursor.x = math.max(boundries.x1, math.min(boundries.x2, virtualCursor.x + dx * cursorSpeed * dt))
            virtualCursor.y = math.max(boundries.y1, math.min(boundries.y2, virtualCursor.y + dy * cursorSpeed * dt))

            if js:isGamepadDown("a") then
                for _, btn in ipairs(buttonsPSP) do
                    if virtualCursor.x >= btn.x1 and virtualCursor.x <= btn.x2 and
                    virtualCursor.y >= btn.y1 and virtualCursor.y <= btn.y2 then
                        actions[btn.actionName]()
                    end
                end

                for _, btn in ipairs(colorButtons) do
                    if virtualCursor.x >= btn.x1 and virtualCursor.x <= btn.x2 and
                    virtualCursor.y >= btn.y1 and virtualCursor.y <= btn.y2 then
                        selectedColor = btn.colorData.color or nil
                    end
                end

                if currentAction == "paintAction" then
                    if not currentLine then
                        currentLine = {}
                        table.insert(paintLines, currentLine)
                        table.insert(currentLine, {x=virtualCursor.x, y=virtualCursor.y, color=selectedColor})
                    else
                        table.insert(currentLine, {x=virtualCursor.x, y=virtualCursor.y, color=selectedColor})
                    end
                end
            else
                currentLine = nil
            end
        end
    end

    if painting then return end

    -- 3DS/Switch object movement logic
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
                        x = love.math.random(boundries.x1, boundries.x2 - obj.size * 32 * charScale),
                        y = love.math.random(boundries.y1, boundries.y2 - obj.size * 32 * charScale)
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

-- Touch input (3DS/Switch)
function playroom:touchpressed(_, x, y)
    if love._console == "PSP" then return end -- PSP uses virtual cursor

    local pressedButtons = false
    for _, button in ipairs(buttons) do
        if x >= button.x1 and x <= button.x2 and y >= button.y1 and y <= button.y2 then
            pressedButtons = true
            actions[button.actionName]()
            return
        end
    end

    for _, btn in ipairs(colorButtons) do
        if x >= btn.x1 and x <= btn.x2 and y >= btn.y1 and y <= btn.y2 then
            selectedColor = btn.colorData.color or nil
            return
        end
    end

    if currentAction == "paintAction" and not pressedButtons then
        if x >= boundries.x1 and x <= boundries.x2 and y >= boundries.y1 and y <= boundries.y2 then
            currentLine = {}
            table.insert(paintLines, currentLine)
            table.insert(currentLine, {x=x, y=y, color=selectedColor})
        end
    else
        for _, obj in ipairs(objects) do
            local quad = Gacha.chars[obj.char]
            local _, _, w, h
            if quad.getViewport then
                _, _, w, h = quad:getViewport()
            else
                w, h = quad:getWidth(), quad:getHeight()
            end
            w, h = w * obj.size * charScale, h * obj.size * charScale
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
end

function playroom:touchmoved(_, x, y)
    if love._console == "PSP" then return end

    if grabbedObj then
        grabbedObj.x = x - grabOffsetX
        grabbedObj.y = y - grabOffsetY
    elseif currentAction == "paintAction" and currentLine then
        if x < boundries.x1 or x > boundries.x2 or y < boundries.y1 or y > boundries.y2 then return end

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
    if love._console == "PSP" then return end

    currentLine = nil
    if grabbedObj then
        grabbedObj.grabbed = false
        grabbedObj = nil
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
            love.graphics.setColor(btn.colorData.color or {0.9,0.9,0.9,1})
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

function playroom:drawSwitchScreen(ctx)
    local w, h = love.graphics.getDimensions()
    love.graphics.draw(ctx.assets.bg, 0, 0, 0, (w / ctx.assets.bg:getWidth()), (h / ctx.assets.bg:getHeight()))
    love.graphics.draw(ctx.assets.paintbg, 0, 0, 0, (w / ctx.assets.paintbg:getWidth()), (h / ctx.assets.paintbg:getHeight()))

    for _, obj in ipairs(objects) do
        love.graphics.draw(ctx.assets.charSheet, Gacha.chars[obj.char], obj.x, obj.y, 0, obj.size * 3, obj.size * 3)
    end

    if painting then
        for _, btn in ipairs(colorButtons) do
            love.graphics.setColor(btn.colorData.color or {0.9,0.9,0.9,1})
            love.graphics.rectangle("fill", btn.x1, btn.y1, colorButtonWidth, colorButtonHeight)
            love.graphics.setColor(1,1,1,1)
            love.graphics.rectangle("line", btn.x1, btn.y1, colorButtonWidth, colorButtonHeight)
        end

        local lastLineWidth = love.graphics.getLineWidth()
        love.graphics.setLineWidth(5)
        for _, line in ipairs(paintLines) do
            if #line > 1 then
                for i = 2, #line do
                    local p1, p2 = line[i-1], line[i]
                    love.graphics.setColor(p2.color or {1,0,0,1})
                    love.graphics.line(p1.x, p1.y, p2.x, p2.y)
                end
            end
        end
        love.graphics.setLineWidth(lastLineWidth)
        love.graphics.setColor(1,1,1,1)
    end
end

function playroom:drawPSPScreen(ctx)
    local w, h = 480, 270
    love.graphics.draw(ctx.assets.bg, 0, 0, 0, w/ctx.assets.bg:getWidth(), h/ctx.assets.bg:getHeight())
    love.graphics.draw(ctx.assets.paintbg, 0, 0, 0, w/ctx.assets.paintbg:getWidth(), h/ctx.assets.paintbg:getHeight())

    for _, obj in ipairs(objects) do
        love.graphics.draw(ctx.assets.charSheet, Gacha.chars[obj.char], obj.x, obj.y, 0, obj.size*charScale, obj.size*charScale)
    end

    -- Draw PSP buttons
    for _, btn in ipairs(buttonsPSP) do
        love.graphics.setColor(0.7,0.7,0.7,1)
        love.graphics.rectangle("fill", btn.x1, btn.y1, btn.x2-btn.x1, btn.y2-btn.y1)
        love.graphics.setColor(1,1,1,1)
        love.graphics.rectangle("line", btn.x1, btn.y1, btn.x2-btn.x1, btn.y2-btn.y1)
    end

    if painting then
        for _, btn in ipairs(colorButtons) do
            love.graphics.setColor(btn.colorData.color or {0.9,0.9,0.9,1})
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

    -- Draw virtual cursor
    love.graphics.setColor(1,1,1,1)
    love.graphics.rectangle("line", virtualCursor.x - cursorSize/2, virtualCursor.y - cursorSize/2, cursorSize, cursorSize)
end


function playroom:unload()
    paintLines = {}
end

return playroom
