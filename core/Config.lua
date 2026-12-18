local Config = {}

Config.Version = 9

Config.Defaults = {
    Theme = "Dark",
    ThemeColor = "Aurora",
    ToggleScale = 1,
    TogglePosition = "MiddleTop",
    Hotkey = "RightControl",
    ShowFPS = true,
    ShowPing = true,
    PerformanceMode = false,
    NotificationsEnabled = true,
    AutoSave = true,
}

function Config.GetDefaults()
    return table.clone(Config.Defaults)
end

function Config.Validate(data)
    if type(data) ~= "table" then
        return Config.GetDefaults()
    end

    local result = Config.GetDefaults()

    for key, default in pairs(Config.Defaults) do
        if type(data[key]) == type(default) then
            result[key] = data[key]
        end
    end

    result.ToggleScale = math.clamp(
        result.ToggleScale, 0.5, 1.5
    )

    return result
end

function Config.IsValidTheme(value)
    return value == "Dark" or value == "Light"
end

function Config.IsValidScale(value)
    return type(value) == "number"
        and value >= 0.5
        and value <= 1.5
end

function Config.Encode(data)
    return game:GetService("HttpService"):JSONEncode(data)
end

function Config.Decode(data)
    local success, result = pcall(function()
        return game:GetService("HttpService"):JSONDecode(data)
    end)

    if success and type(result) == "table" then
        return Config.Validate(result)
    end

    return Config.GetDefaults()
end

return Config
