local UI = {}

UI.Title = "BOTAK HUB"
UI.Author = "Universal Edition"

UI.DefaultWidth = 580
UI.DefaultHeight = 460

UI.Logo = "rbxassetid://93073129492914"

function UI.GetWindowSize(viewport)
    local width = math.max(
        280,
        math.min(UI.DefaultWidth, math.floor(viewport.X * 0.92))
    )

    local height = math.max(
        280,
        math.min(UI.DefaultHeight, math.floor(viewport.Y * 0.88))
    )

    return UDim2.fromOffset(width, height)
end

function UI.GetMinimumSize(viewport)
    local size = UI.GetWindowSize(viewport)

    return Vector2.new(
        math.min(320, size.X.Offset),
        math.min(300, size.Y.Offset)
    )
end

function UI.GetViewport()
    local camera = workspace.CurrentCamera

    if camera then
        return camera.ViewportSize
    end

    return Vector2.new(1280, 720)
end

return UI
