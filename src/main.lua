local Timer = require("lib.timer")
local platformModules = {
    ["3DS"] = "platform.3ds",
    ["Wii U"] = "platform.wiiu",
    ["Switch"] = "platform.switch",
    ["PSP"] = "platform.psp"
}
local isDesktop = false
if love.system.getOS() == "Windows" or love.system.getOS() == "Linux" or love.system.getOS() == "macOS" then
    isDesktop = true
end
local nest
if isDesktop then
    nest = require("lib.nest").init({ console = "switch", scale = 1 })
end

local curState = nil
function switchState(state)
    if state and state.load then state:load() end

    if curState and curState.unload then
        curState:unload()
    end

    curState = state
end

local os = love._console
function love.graphics.getWidth(screen)
    if os == "3DS" then
        if screen == "top" then
            return 400
        elseif screen == "bottom" then
            return 320
        else
            return 400
        end
    elseif os == "Switch" or os == "Wii U" then
        return 1280
    elseif os == "PSP" then
        return 480
    end

    return 1280
end

function love.graphics.getHeight(screen)
    if os == "3DS" then
        if screen == "top" then
            return 240
        elseif screen == "bottom" then
            return 320
        else
            return 240
        end
    elseif os == "Switch" or os == "Wii U" then
        return 720
    elseif os == "PSP" then
        return 270
    end

    return 720
end

function love.graphics.getDimensions(screen)
    if os == "3DS" then
        if screen == "top" then
            return 400, 240
        elseif screen == "bottom" then
            return 320, 240
        else
            return 400, 240
        end
    elseif os == "Switch" or os == "Wii U" then
        return 1280, 720
    elseif os == "PSP" then
        return 480, 270
    end

    return 1280, 720
end

local currentConsole = love._console
print("Current console detected: " .. currentConsole)
local Platform = require(platformModules[currentConsole])

local Assets = require("systems.assets")
local Cursor = require("systems.cursor")
Gacha = require("systems.gacha")
local Save = require("systems.save")
local Draw = require("systems.draw")
love.graphics.getDepth = love.graphics.getDepth or function() return 0 end -- Fallback for platforms without getDepth

local assets, chars
local knobCenter = { x = 0, y = 0 }

local music = love.audio.newSource("assets/sounds/Andy Can - KiwwiG.ogg", "stream")
music:setLooping(true)
love.audio.play(music)

gamble = require("states.gamble")
playroom = require("states.playroom")

function love.load()
    Platform:init()

    local fontSize = Platform:getFontSize()
    love.graphics.setFont(love.graphics.newFont("assets/pixearg.ttf", fontSize))

    assets = Assets.load(Platform)
    if love._console == "PSP" then
        chars = Assets.loadChars()
    else
        chars = Assets.loadCharQuads(assets.charSheet)
    end

    local w, h = love.graphics.getDimensions("bottom")

    if love._console == "3DS" then
        knobCenter.x = w / 2 - 1
        knobCenter.y = h / 2 + 81
    elseif love._console == "Switch" then
        knobCenter.x = w / 2
        knobCenter.y = h / 2 + 260
    elseif love._console == "Wii U" then
        knobCenter.x = w / 2
        knobCenter.y = h / 2 + 260
    elseif love._console == "PSP" then
        knobCenter.x = w / 2 + 3
        knobCenter.y = h / 2 + 100
    end

    Gacha.init({
        assets = assets,
        chars = chars,
        knobCenter = knobCenter,
        platform = Platform,
    })

    Cursor.setup()

    Save.load(Gacha)

    switchState(playroom)
end

function love.update(dt)
    Timer.update(dt)
    if curState == gamble then
        Gacha.update(dt)
        Cursor.update(dt)
    else
        if curState and curState.update then
            curState:update(dt)
        end
    end
end

function love.draw(screen)
    local w, h = love.graphics.getDimensions(screen)
    local ctx = {
        assets = assets,
        chars = chars,
        knobCenter = knobCenter,
        gacha = Gacha,
        platform = Platform,
        screen = screen,
        screenW = w,
        screenH = h
    }
    --[[ Draw.render(screen, ) ]]
    local console = love._console
    if curState then
        if console == "3DS" then
            if screen == "bottom" then
                if curState.drawBottomScreen then
                    curState:drawBottomScreen(ctx)
                end
            else
                if curState.drawTopScreen then
                    curState:drawTopScreen(ctx)
                end
            end
        elseif console == "Wii U" then
            if curState.drawWiiUScreen then
                curState:drawWiiUScreen(ctx)
            end
        elseif console == "PSP" then
            if curState.drawPSPScreen then
                curState:drawPSPScreen(ctx)
            end
        elseif console == "Switch" then
            if curState.drawSwitchScreen then
                curState:drawSwitchScreen(ctx)
            end
        end
    else
        love.graphics.print("No state available for drawing", 0, 0)
    end

    if console == "3DS" then
        if screen == "bottom" then
            Cursor.draw()
        end
    elseif console == "Wii U" then
        if screen == "gamepad" then
            Cursor.draw()
        end
    else
        Cursor.draw()
    end
end

function love.touchpressed(...)
    print(...)
    if curState == gamble then
        Cursor.click(...)
        Gacha.touchpressed(...)
    else
        if curState and curState.touchpressed then
            curState:touchpressed(...)
        end
    end
end
function love.touchmoved(...)
    if curState == gamble then
        Gacha.touchmoved(...)
    else
        if curState and curState.touchmoved then
            curState:touchmoved(...)
        end
    end
end
function love.touchreleased(...)
    if curState == gamble then
        Gacha.touchreleased(...)
    else
        if curState and curState.touchreleased then
            curState:touchreleased(...)
        end
    end
end
function love.gamepadpressed(...)
    if curState == gamble then
        Gacha.gamepadpressed(...)
    else
        if curState and curState.gamepadpressed then
            curState:gamepadpressed(...)
        end
    end

    local k = select(2, ...)
    if k == "start" then
        love.event.quit()
    end
end

function love.keypressed(k)
    if curState == gamble then
        Gacha.keypressed(k)
    else
        if curState and curState.keypressed then
            curState:keypressed(k)
        end
    end
    ---@diagnostic disable-next-line: need-check-nil
    if isDesktop then
    ---@diagnostic disable-next-line: need-check-nil
        nest.video.keypressed(k)
    end
end

function love.quit()
    Save.save(Gacha)
end
