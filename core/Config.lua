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

return Config
