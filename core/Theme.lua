local Theme = {}

Theme.Default = "Aurora"

Theme.Gradients = {
    Aurora = {
        Color3.fromRGB(120, 75, 255),
        Color3.fromRGB(40, 190, 255),
        Color3.fromRGB(65, 245, 190),
    },
    Ocean = {
        Color3.fromRGB(0, 95, 190),
        Color3.fromRGB(0, 205, 220),
        Color3.fromRGB(80, 245, 255),
    },
    Sunset = {
        Color3.fromRGB(255, 75, 125),
        Color3.fromRGB(255, 135, 70),
        Color3.fromRGB(255, 205, 95),
    },
    Cyberpunk = {
        Color3.fromRGB(255, 40, 190),
        Color3.fromRGB(135, 55, 255),
        Color3.fromRGB(40, 220, 255),
    },
    Emerald = {
        Color3.fromRGB(0, 120, 85),
        Color3.fromRGB(35, 210, 125),
        Color3.fromRGB(175, 255, 130),
    },
    Crimson = {
        Color3.fromRGB(115, 0, 35),
        Color3.fromRGB(220, 30, 65),
        Color3.fromRGB(255, 105, 105),
    },
    Gold = {
        Color3.fromRGB(130, 75, 10),
        Color3.fromRGB(235, 165, 35),
        Color3.fromRGB(255, 230, 125),
    },
    CottonCandy = {
        Color3.fromRGB(255, 115, 190),
        Color3.fromRGB(180, 125, 255),
        Color3.fromRGB(115, 210, 255),
    },
    Midnight = {
        Color3.fromRGB(20, 25, 65),
        Color3.fromRGB(65, 70, 150),
        Color3.fromRGB(145, 95, 220),
    },
    Arctic = {
        Color3.fromRGB(80, 155, 220),
        Color3.fromRGB(160, 220, 255),
        Color3.fromRGB(235, 250, 255),
    },
}

function Theme.GetColors(name)
    return Theme.Gradients[name]
        or Theme.Gradients[Theme.Default]
end

function Theme.IsValid(name)
    return Theme.Gradients[name] ~= nil
end

function Theme.IsValidMode(mode)
    return mode == "Dark" or mode == "Light"
end

function Theme.GetGradient(name)
    local colors = Theme.GetColors(name)

    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, colors[1]),
        ColorSequenceKeypoint.new(0.5, colors[2]),
        ColorSequenceKeypoint.new(1, colors[3]),
    })
end

function Theme.GetThemeName(mode, name)
    mode = Theme.IsValidMode(mode) and mode or "Dark"
    name = Theme.IsValid(name) and name or Theme.Default

    return "BOTAK_" .. mode .. "_" .. name
end

function Theme.ApplyGradient(gradient, name)
    if not gradient or not gradient:IsA("UIGradient") then
        return false
    end

    gradient.Color = Theme.GetGradient(name)
    gradient.Rotation = 25

    return true
end

return Theme
