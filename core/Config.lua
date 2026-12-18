--==================================================
-- BOTAK HUB | CONFIG MANAGER
--==================================================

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

-- DEFAULT SETTINGS

function Config.GetDefaults()
    return table.clone(Config.Defaults)
end

-- THEME VALIDATION

function Config.IsValidTheme(value)
    return value == "Dark" or value == "Light"
end

-- SCALE VALIDATION

function Config.IsValidScale(value)
    return type(value) == "number"
        and value >= 0.5
        and value <= 1.5
end

-- CONFIG VALIDATION

function Config.Validate(data)
    local result = Config.GetDefaults()

    if type(data) ~= "table" then
        return result
    end

    for key, default in pairs(Config.Defaults) do
        if type(data[key]) == type(default) then
            result[key] = data[key]
        end
    end

    if not Config.IsValidTheme(result.Theme) then
        result.Theme = Config.Defaults.Theme
    end

    if result.ToggleScale ~= result.ToggleScale
        or result.ToggleScale == math.huge
        or result.ToggleScale == -math.huge then

        result.ToggleScale = Config.Defaults.ToggleScale
    end

    result.ToggleScale = math.clamp(
        result.ToggleScale, 0.5, 1.5
    )

    return result
end

-- JSON ENCODE

function Config.Encode(data)
    return game:GetService("HttpService"):JSONEncode(data)
end

-- JSON DECODE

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
