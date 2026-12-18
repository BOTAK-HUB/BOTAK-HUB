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

return UI
