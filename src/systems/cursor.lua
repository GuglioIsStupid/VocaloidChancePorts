local cursor = {}

function cursor.setup(useSeparateImages)
    cursor.frameMax = 25
    cursor.animating = false
    cursor.frame = 16
    cursor.x, cursor.y = 0, 0
    cursor.fps = 24
    cursor.frames = {}
    cursor.useSeparateImages = useSeparateImages or false

    if love._console == "PSP" then
        for i = 1, cursor.frameMax do
            local path = string.format("assets/transition/frame_%02d.png", i)
            table.insert(cursor.frames, love.graphics.newImage(path))
        end
    else
        cursor.path = "assets/transitionCursor.png"
        cursor.image = love.graphics.newImage(cursor.path)
        for i = 0, cursor.frameMax - 1 do
            local x = (i % 5) * 96
            local y = math.floor(i / 5) * 96
            table.insert(cursor.frames, love.graphics.newQuad(x, y, 96, 96, 480, 480))
        end
    end
end

function cursor.click(_, x, y)
    print("Cursor clicked at:", x, y)
    cursor.x, cursor.y = x - 50, y - 50
    cursor.animating = true
    cursor.frame = 16
end

function cursor.update(dt)
    dt = dt or 0
    if cursor.animating then
        cursor.frame = cursor.frame + cursor.fps * dt
        if cursor.frame > cursor.frameMax then
            cursor.frame = 16
            cursor.animating = false
            print("Cursor animation ended")
        end
    end
end

function cursor.draw()
    if cursor.animating then
        local frameIndex = math.floor(cursor.frame)
        local frame = cursor.frames[frameIndex]
        if cursor.useSeparateImages then
            love.graphics.draw(frame, cursor.x, cursor.y)
        else
            love.graphics.draw(cursor.image, frame, cursor.x, cursor.y)
        end
    end
end

return cursor
