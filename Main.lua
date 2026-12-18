--==================================================
-- BOTAK HUB | UNIVERSAL CORE
-- VERSION: 1.6.8
-- DAY RESET / RESTOCK MOVEMENT FIX
-- CONFIG VALIDATION & RESTORE PROTECTION
-- IMPROVED AUTO-SAVE
-- CONNECTION / LIFECYCLE HARDENING
-- DRAG INPUT SAFETY
-- DUPLICATE EXECUTION PROTECTION
--==================================================

--==================================================
-- RUNTIME / DUPLICATE EXECUTION PROTECTION
--==================================================

local Environment = (getgenv and getgenv()) or _G
local RuntimeKey = "BOTAK_HUB_RUNTIME"

local PreviousRuntime = Environment[RuntimeKey]

if type(PreviousRuntime) == "table"
    and type(PreviousRuntime.Cleanup) == "function" then
    pcall(PreviousRuntime.Cleanup)
end

local Runtime = {
    Active = true,
    Version = "1.6.8",
    StartedAt = os.clock(),
    Cleanup = nil,
}

Environment[RuntimeKey] = Runtime

--==================================================
-- SERVICES
--==================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local StatsService = game:GetService("Stats")
local HttpService = game:GetService("HttpService")

local Player = Players.LocalPlayer
while not Player do
    task.wait(0.1)
    Player = Players.LocalPlayer
end
local PlayerGui = Player:WaitForChild("PlayerGui")

--==================================================
-- STATE
--==================================================

local HubClosed = false
local HubIsOpen = true
local NotificationsEnabled = true

local Connections = {}
local ViewportConnection
local CameraChangedConnection

local ActiveDropdown
local ActiveTweens = {}

local dragging = false
local moved = false
local pressInput
local startPointer
local startPosition

local DRAG_THRESHOLD = 6
local HubStartTime = os.clock()

local AdvancedSettings = {
    Hotkey = Enum.KeyCode.RightControl,
    ShowFPS = true,
    ShowPing = true,
    PerformanceMode = false,
}

local Appearance = {
    Theme = "Dark",
    TogglePosition = "MiddleTop",
    ToggleCustomPosition = nil,
    ToggleScale = 1,
    ThemeColor = "Aurora",
    ConfigVersion = 9,
}

local V116 = {
    AutoSave = true,
    Interval = 3,
    LastSave = 0,
    LastSnapshot = nil,
    Saving = false,
}

--==================================================
-- THEME GRADIENTS
--==================================================

local ThemeGradients = {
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

local TogglePositions = {
    TopLeft = UDim2.new(0, 20, 0, 70),
    MiddleTop = UDim2.new(0.5, -110, 0, 70),
    TopRight = UDim2.new(1, -240, 0, 70),
    BottomLeft = UDim2.new(0, 20, 1, -100),
    BottomRight = UDim2.new(1, -240, 1, -100),
    Center = UDim2.new(0.5, -110, 0.5, -36),
}

local SupportedHotkeys = {
    "RightControl",
    "LeftControl",
    "RightShift",
    "LeftShift",
    "Insert",
    "Home",
}

--==================================================
-- FILE NAMES
--==================================================

local AppearanceFile = "BOTAK_HUB_appearance.json"
local SettingsFile = "BOTAK_HUB_settings.json"
local PreferencesFile = "BOTAK_HUB_preferences.json"
local AutoLoadFile = "BOTAK_HUB_autoload.json"
local BackupFile = "BOTAK_HUB_backup.json"

--==================================================
-- UI REFERENCES
--==================================================

local Window
local WindUI

local Toggle
local ToggleGui
local ToggleScale
local ToggleStroke
local ToggleGradient

local ToggleTween
local ToggleHoverTween
local ToggleHovered = false

local FPSLabel
local MSLabel

local FPSMonitor
local MemoryMonitor
local PlayerMonitor
local UptimeMonitor
local HubStatusMonitor
local KeyValidationMonitor

local AutoSaveStatus
local AutoLoadStatus

local NotificationToggle
local ShowFPSToggle
local ShowPingToggle
local PerformanceToggle

local ThemeColorDropdown
local ThemeSelectorDropdown
local HotkeyDropdown

local HotkeyParagraph
local ConfigInput
local ConfigDropdown

local ActiveHubTheme = "Dark"

--==================================================
-- CONNECTION MANAGER
--==================================================

local function TrackConnection(connection)
    if not connection then
        return nil
    end

    for _, existing in ipairs(Connections) do
        if existing == connection then
            return connection
        end
    end

    table.insert(Connections, connection)
    return connection
end

local function DisconnectConnection(connection)
    if connection then
        pcall(function()
            connection:Disconnect()
        end)
    end
end

local function RemoveConnection(connection)
    if not connection then
        return
    end

    DisconnectConnection(connection)

    for index = #Connections, 1, -1 do
        if Connections[index] == connection then
            table.remove(Connections, index)
        end
    end
end

local function DisconnectAllConnections()
    for index = #Connections, 1, -1 do
        DisconnectConnection(Connections[index])
        Connections[index] = nil
    end

    table.clear(Connections)
end

local function TrackTween(tween)
    if not tween then
        return nil
    end

    table.insert(ActiveTweens, tween)
    return tween
end

local function CancelTween(tween)
    if not tween then
        return
    end

    pcall(function()
        tween:Cancel()
    end)

    for index = #ActiveTweens, 1, -1 do
        if ActiveTweens[index] == tween then
            table.remove(ActiveTweens, index)
        end
    end
end

local function CancelAllTweens()
    for index = #ActiveTweens, 1, -1 do
        pcall(function()
            ActiveTweens[index]:Cancel()
        end)

        ActiveTweens[index] = nil
    end

    table.clear(ActiveTweens)
end

--==================================================
-- FILE HELPERS
--==================================================

local function FileExists(file)
    if type(isfile) ~= "function" then
        return false
    end

    local ok, result = pcall(isfile, file)
    return ok and result == true
end

local function ReadRawFile(file)
    if type(readfile) ~= "function" or not FileExists(file) then
        return nil
    end

    local ok, result = pcall(readfile, file)

    if ok and type(result) == "string" then
        return result
    end

    return nil
end

local function ReadJSON(file)
    local raw = ReadRawFile(file)

    if not raw then
        return nil
    end

    local ok, result = pcall(function()
        return HttpService:JSONDecode(raw)
    end)

    if ok and type(result) == "table" then
        return result
    end

    return nil
end

local function WriteJSON(file, data)
    if type(writefile) ~= "function"
        or type(data) ~= "table" then
        return false
    end

    local encodeOK, encoded = pcall(function()
        return HttpService:JSONEncode(data)
    end)

    if not encodeOK or type(encoded) ~= "string" then
        return false
    end

    local writeOK = pcall(writefile, file, encoded)
    return writeOK
end

local function DeleteJSON(file)
    if type(delfile) == "function" then
        local ok = pcall(function()
            if FileExists(file) then
                delfile(file)
            end
        end)

        return ok
    end

    return WriteJSON(file, {})
end

local function IsFiniteNumber(value)
    return type(value) == "number"
        and value == value
        and value ~= math.huge
        and value ~= -math.huge
end

local function IsBooleanOrNil(value)
    return value == nil or type(value) == "boolean"
end

--==================================================
-- VIEWPORT HELPERS
--==================================================

local function GetToggleViewport()
    local currentCamera = workspace.CurrentCamera

    if currentCamera then
        return currentCamera.ViewportSize
    end

    return Vector2.new(1280, 720)
end

local function GetToggleSize()
    if Toggle then
        return Toggle.AbsoluteSize
    end

    local scale = math.clamp(
        Appearance.ToggleScale or 1,
        0.5,
        1.5
    )

    return Vector2.new(220 * scale, 72 * scale)
end

local function ClampPosition(position)
    local viewport = GetToggleViewport()
    local size = GetToggleSize()

    local x = math.clamp(
        position.X.Offset + viewport.X * position.X.Scale,
        0,
        math.max(0, viewport.X - size.X)
    )

    local y = math.clamp(
        position.Y.Offset + viewport.Y * position.Y.Scale,
        0,
        math.max(0, viewport.Y - size.Y)
    )

    return UDim2.fromOffset(x, y)
end

local function GetCustomTogglePosition()
    local custom = Appearance.ToggleCustomPosition

    if type(custom) ~= "table" then
        return TogglePositions.MiddleTop
    end

    local xs = tonumber(custom.XScale)
    local xo = tonumber(custom.XOffset)
    local ys = tonumber(custom.YScale)
    local yo = tonumber(custom.YOffset)

    if not xs or not xo or not ys or not yo then
        return TogglePositions.MiddleTop
    end

    return ClampPosition(UDim2.new(xs, xo, ys, yo))
end

--==================================================
-- APPEARANCE VALIDATION / LOAD
--==================================================

local function LoadAppearance()
    local data = ReadJSON(AppearanceFile)

    if not data then
        Appearance.ConfigVersion = 9
        return
    end

    if data.Theme == "Dark" or data.Theme == "Light" then
        Appearance.Theme = data.Theme
    end

    if IsFiniteNumber(data.ToggleScale) then
        Appearance.ToggleScale = math.clamp(
            data.ToggleScale,
            0.5,
            1.5
        )
    elseif type(data.ToggleScale) == "string" then
        local percent = tonumber(
            data.ToggleScale:match("([%d%.]+)%%")
        )

        if percent then
            Appearance.ToggleScale = math.clamp(
                percent / 100,
                0.5,
                1.5
            )
        end
    end

    if ThemeGradients[data.ThemeColor] then
        Appearance.ThemeColor = data.ThemeColor
    else
        local legacyMap = {
            Violet = "Midnight",
            Blue = "Ocean",
            Cyan = "Arctic",
            Green = "Emerald",
            Red = "Crimson",
            Orange = "Sunset",
            Pink = "CottonCandy",
            White = "Arctic",
        }

        Appearance.ThemeColor =
            legacyMap[data.AccentColor] or "Aurora"
    end

    Appearance.ToggleCustomPosition = nil

    if data.TogglePosition == "Custom"
        and type(data.ToggleCustomPosition) == "table" then

        local custom = data.ToggleCustomPosition

        local xs = tonumber(custom.XScale)
        local xo = tonumber(custom.XOffset)
        local ys = tonumber(custom.YScale)
        local yo = tonumber(custom.YOffset)

        if xs and xo and ys and yo
            and math.abs(xs) <= 2
            and math.abs(ys) <= 2
            and math.abs(xo) <= 10000
            and math.abs(yo) <= 10000 then

            Appearance.TogglePosition = "Custom"

            Appearance.ToggleCustomPosition = {
                XScale = xs,
                XOffset = xo,
                YScale = ys,
                YOffset = yo,
            }
        end
    end

    if Appearance.TogglePosition ~= "Custom" then
        if data.ConfigVersion == nil
            and data.TogglePosition == "BottomLeft" then
            Appearance.TogglePosition = "MiddleTop"
        elseif TogglePositions[data.TogglePosition] then
            Appearance.TogglePosition = data.TogglePosition
        else
            Appearance.TogglePosition = "MiddleTop"
        end
    end

    Appearance.ConfigVersion = 9
end

local function SaveAppearance()
    Appearance.ConfigVersion = 9
    return WriteJSON(AppearanceFile, Appearance)
end

local function SaveCustomTogglePosition()
    if not Toggle then
        return false
    end

    local position = Toggle.Position

    Appearance.TogglePosition = "Custom"
    Appearance.ToggleCustomPosition = {
        XScale = position.X.Scale,
        XOffset = position.X.Offset,
        YScale = position.Y.Scale,
        YOffset = position.Y.Offset,
    }

    return SaveAppearance()
end

--==================================================
-- ADVANCED SETTINGS
--==================================================

local function LoadAdvancedSettings()
    local data = ReadJSON(SettingsFile)

    if not data then
        return
    end

    if type(data.Hotkey) == "string" then
        for _, name in ipairs(SupportedHotkeys) do
            if name == data.Hotkey then
                AdvancedSettings.Hotkey = Enum.KeyCode[name]
                break
            end
        end
    end

    for _, key in ipairs({
        "ShowFPS",
        "ShowPing",
        "PerformanceMode",
    }) do
        if type(data[key]) == "boolean" then
            AdvancedSettings[key] = data[key]
        end
    end
end

local function SaveAdvancedSettings()
    return WriteJSON(SettingsFile, {
        Hotkey = AdvancedSettings.Hotkey.Name,
        ShowFPS = AdvancedSettings.ShowFPS,
        ShowPing = AdvancedSettings.ShowPing,
        PerformanceMode = AdvancedSettings.PerformanceMode,
    })
end

--==================================================
-- PREFERENCES
--==================================================

local function LoadPreferences()
    local data = ReadJSON(PreferencesFile)

    if data and type(data.NotificationsEnabled) == "boolean" then
        NotificationsEnabled = data.NotificationsEnabled
    end
end

local function SavePreferences()
    return WriteJSON(PreferencesFile, {
        NotificationsEnabled = NotificationsEnabled,
    })
end

LoadAppearance()
LoadAdvancedSettings()
LoadPreferences()

--==================================================
-- GAME INFORMATION
--==================================================

local GameInfo = {
    Name = "Unknown Game",
    Creator = "Unknown",
    PlaceId = game.PlaceId,
    GameId = game.GameId,
    ServerType = game.PrivateServerId ~= ""
        and "Private Server"
        or "Public Server",
}

local productSuccess, productInfo = pcall(function()
    return MarketplaceService:GetProductInfo(game.PlaceId)
end)

if productSuccess and productInfo then
    GameInfo.Name = productInfo.Name or "Unknown Game"

    if productInfo.Creator then
        GameInfo.Creator = productInfo.Creator.Name or "Unknown"
    end
end

--==================================================
-- PANDA AUTH PUSL-V4
--==================================================

local PandaAuth = nil
local PandaAuthReady = false
local PandaAuthServiceId = "botakhub"
local PandaAuthLibraryUrl = "https://secure.pandauth.com/pv4/lib"
local PandaGetKeyURL = "https://ads.pandauth.com/getkey/botakhub"

local pandaFetchOK, pandaSource = pcall(function()
    return game:HttpGet(PandaAuthLibraryUrl)
end)

if pandaFetchOK and type(pandaSource) == "string" and pandaSource ~= "" then
    local pandaCompileOK, pandaLoader = pcall(loadstring, pandaSource)

    if pandaCompileOK and type(pandaLoader) == "function" then
        local pandaInitOK, pandaLibrary = pcall(pandaLoader)

        if pandaInitOK and type(pandaLibrary) == "table"
            and type(pandaLibrary.configure) == "function" then

            PandaAuth = pandaLibrary

            local pandaConfigOK, pandaConfigResult = pcall(function()
                return PandaAuth.configure({
                    serviceId = PandaAuthServiceId,
                    debug = false,
                    kickOnDetect = false,
                })
            end)

            PandaAuthReady = pandaConfigOK
                and pandaConfigResult ~= false
                and (type(PandaAuth.validateEx) == "function"
                    or type(PandaAuth.validate) == "function")

            if type(PandaAuth.getKeyUrl) == "function" then
                local urlOK, urlResult = pcall(PandaAuth.getKeyUrl)

                if urlOK and type(urlResult) == "string"
                    and urlResult ~= "" then
                    PandaGetKeyURL = urlResult
                end
            end
        end
    end
end

if not PandaAuthReady then
    Runtime.Active = false

    if Environment[RuntimeKey] == Runtime then
        Environment[RuntimeKey] = nil
    end

    warn("[BOTAK HUB] Panda Auth PUSL-V4 failed to initialize. Script stopped.")
    return
end

--==================================================
-- KEY VALIDATION TIMER STATE
--==================================================

local KeyValidationTimer = {
    Validated = false,
    Lifetime = false,
    ExpiryKnown = false,
    TimeLeft = nil,
    ExpiresAt = nil,
    LastSync = nil,
    LastSyncClock = nil,
    Status = "Waiting for key validation...",
}

local function SetKeyExpiryFromResult(result)
    if type(result) ~= "table" then
        return
    end

    local timeLeft = tonumber(result.timeLeft or result.time_left)
    local expiresAtUnix = tonumber(
        result.expiresAtUnix or result.expires_at_unix
    )

    KeyValidationTimer.Validated = true
    KeyValidationTimer.TimeLeft = timeLeft and math.max(0, timeLeft) or nil
    KeyValidationTimer.ExpiresAt = result.expiresAt or result.expires_at
    KeyValidationTimer.Lifetime =
        result.isLifetime == true
        or result.lifetime == true
        or (timeLeft == nil and expiresAtUnix == nil
            and KeyValidationTimer.ExpiresAt == nil)
    KeyValidationTimer.ExpiryKnown = true

    if expiresAtUnix then
        KeyValidationTimer.ExpiresAt = expiresAtUnix
    end

    KeyValidationTimer.LastSync = os.time()
    KeyValidationTimer.LastSyncClock = os.clock()
    KeyValidationTimer.Status = "Key validated successfully"
end

local function CapturePandaExpiry()
    local timeLeft
    local expiry

    if PandaAuth and type(PandaAuth.getTimeLeft) == "function" then
        local ok, value = pcall(PandaAuth.getTimeLeft)
        if ok then
            timeLeft = tonumber(value)
        end
    end

    local expiryGetterAvailable = false
    if PandaAuth and type(PandaAuth.getExpiry) == "function" then
        expiryGetterAvailable = true
        local ok, value = pcall(PandaAuth.getExpiry)
        if ok then
            expiry = value
        end
    end

    KeyValidationTimer.Validated = true
    KeyValidationTimer.TimeLeft = timeLeft and math.max(0, timeLeft) or nil
    KeyValidationTimer.ExpiresAt = expiry
    KeyValidationTimer.ExpiryKnown = timeLeft ~= nil
        or expiry ~= nil or expiryGetterAvailable
    KeyValidationTimer.Lifetime = timeLeft == nil and expiry == nil
        and expiryGetterAvailable
    KeyValidationTimer.LastSync = os.time()
    KeyValidationTimer.LastSyncClock = os.clock()
    KeyValidationTimer.Status = "Key validated successfully"
end

local function GetExpiryUnix(value)
    if type(value) == "number" then
        return value
    end

    if type(value) == "string" and DateTime
        and type(DateTime.fromIsoDate) == "function" then
        local ok, dateTime = pcall(function()
            return DateTime.fromIsoDate(value)
        end)

        if ok and dateTime then
            return dateTime.UnixTimestamp
        end
    end

    return nil
end

local function FormatKeyTime(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))

    local days = math.floor(seconds / 86400)
    local hours = math.floor((seconds % 86400) / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local remainingSeconds = seconds % 60

    if days > 0 then
        return string.format("%dd %02dh %02dm %02ds", days, hours, minutes, remainingSeconds)
    end

    return string.format("%02dh %02dm %02ds", hours, minutes, remainingSeconds)
end

local function GetKeyValidationTimerText()
    if not KeyValidationTimer.Validated then
        return "Status: " .. KeyValidationTimer.Status
            .. "\nRemaining: Not available"
    end

    if KeyValidationTimer.Lifetime then
        return "Status: ACTIVE\nRemaining: Lifetime / No expiry"
    end

    local remaining = KeyValidationTimer.TimeLeft

    if remaining ~= nil and KeyValidationTimer.LastSyncClock then
        remaining = remaining - (os.clock() - KeyValidationTimer.LastSyncClock)
        remaining = math.max(0, remaining)
        return "Status: " .. (remaining > 0 and "ACTIVE" or "EXPIRED")
            .. "\nRemaining: " .. FormatKeyTime(remaining)
    end

    local expiryUnix = GetExpiryUnix(KeyValidationTimer.ExpiresAt)
    if expiryUnix then
        remaining = math.max(0, expiryUnix - os.time())
        return "Status: " .. (remaining > 0 and "ACTIVE" or "EXPIRED")
            .. "\nRemaining: " .. FormatKeyTime(remaining)
    end

    if type(KeyValidationTimer.ExpiresAt) == "string" then
        local expiryText = KeyValidationTimer.ExpiresAt
        if expiryText:lower():find("lifetime", 1, true)
            or expiryText:lower():find("no expiry", 1, true) then
            return "Status: ACTIVE\nRemaining: Lifetime / No expiry"
        end
        return "Status: ACTIVE\nExpires: " .. expiryText
            .. "\nRemaining: Countdown unavailable"
    end

    return "Status: ACTIVE\nRemaining: Expiry information unavailable"
end

local function ValidatePandaKey(key)
    if not PandaAuthReady or type(key) ~= "string" or key == "" then
        return false
    end

    -- validateEx returns: success, reasonCode, isPremium.
    if type(PandaAuth.validateEx) == "function" then
        for attempt = 1, 4 do
            local callOK, valid, reason = pcall(function()
                return PandaAuth.validateEx(key)
            end)

            if callOK and valid == true then
                CapturePandaExpiry()
                return true
            end

            local reasonCode = tostring(reason or "NETWORK"):upper()

            if reasonCode == "INVALID_KEY" then
                return false
            end

            if attempt < 4 then
                task.wait(attempt * 2)
            end
        end

        return false
    end

    -- Compatibility fallback for SDK builds exposing validate() only.
    for attempt = 1, 4 do
        local callOK, result = pcall(function()
            return PandaAuth.validate(key)
        end)

        if callOK and type(result) == "table" and result.success == true then
            SetKeyExpiryFromResult(result)
            if KeyValidationTimer.TimeLeft == nil
                and KeyValidationTimer.ExpiresAt == nil then
                CapturePandaExpiry()
            end
            return true
        end

        local reasonCode = "NETWORK"

        if callOK and type(result) == "table" then
            reasonCode = tostring(
                result.reason or result.reasonCode or result.error or "NETWORK"
            ):upper()
        end

        if reasonCode == "INVALID_KEY" then
            return false
        end

        if attempt < 4 then
            task.wait(attempt * 2)
        end
    end

    return false
end

--==================================================
-- WINDUI LOADER
--==================================================

local windSuccess, windResult = pcall(function()
    return loadstring(game:HttpGet(
        "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
    ))()
end)

if not windSuccess or not windResult then
    Runtime.Active = false

    if Environment[RuntimeKey] == Runtime then
        Environment[RuntimeKey] = nil
    end

    warn("[BOTAK HUB] WindUI failed to load.")
    return
end

WindUI = windResult

--==================================================
-- THEME ENGINE
--==================================================

local function CopyTheme(source)
    local copied = {}

    if type(source) == "table" then
        for key, value in pairs(source) do
            copied[key] = value
        end
    end

    return copied
end

local function ApplyHubTheme()
    local themes

    local themesOK, themesResult = pcall(function()
        return WindUI:GetThemes()
    end)

    if themesOK and type(themesResult) == "table" then
        themes = themesResult
    else
        themes = {}
    end

    local baseTheme = themes[Appearance.Theme] or themes.Dark

    if type(baseTheme) ~= "table" then
        pcall(function()
            WindUI:SetTheme(Appearance.Theme)
        end)

        return Appearance.Theme
    end

    local colors = ThemeGradients[Appearance.ThemeColor]
        or ThemeGradients.Aurora

    local customTheme = CopyTheme(baseTheme)
    local customName = "BOTAK_" .. Appearance.Theme
        .. "_" .. Appearance.ThemeColor

    customTheme.Name = customName

    local accent = colors[1]

    if type(WindUI.Gradient) == "function" then
        local ok, gradient = pcall(function()
            return WindUI:Gradient({
                ["0"] = {
                    Color = colors[1],
                    Transparency = 0,
                },
                ["50"] = {
                    Color = colors[2],
                    Transparency = 0,
                },
                ["100"] = {
                    Color = colors[3],
                    Transparency = 0,
                },
            }, {
                Rotation = 25,
            })
        end)

        if ok and gradient then
            accent = gradient
        end
    end

    customTheme.Accent = accent
    customTheme.Dialog = accent
    customTheme.Background = baseTheme.Background
    customTheme.Outline = colors[2]
    customTheme.Text = baseTheme.Text
    customTheme.Placeholder =
        baseTheme.Placeholder or baseTheme.PlaceholderText
    customTheme.Button = colors[2]
    customTheme.Icon = colors[3]

    local registered = pcall(function()
        WindUI:AddTheme(customTheme)
    end)

    if registered then
        local applied = pcall(function()
            WindUI:SetTheme(customName)
        end)

        if applied then
            return customName
        end
    end

    pcall(function()
        WindUI:SetTheme(Appearance.Theme)
    end)

    return Appearance.Theme
end

ActiveHubTheme = ApplyHubTheme()

--==================================================
-- RESPONSIVE WINDOW
--==================================================

local camera = workspace.CurrentCamera
local viewport = camera and camera.ViewportSize
    or Vector2.new(1280, 720)

local WindowWidth = math.max(
    280,
    math.min(580, math.floor(viewport.X * 0.92))
)

local WindowHeight = math.max(
    280,
    math.min(460, math.floor(viewport.Y * 0.88))
)

-- IMPORTANT: assign to the existing Window reference.
Window = WindUI:CreateWindow({
    Title = "BOTAK HUB",
    Author = "Universal Edition",
    Folder = "BOTAK_HUB",
    Icon = "rbxassetid://91575778845729",
    Theme = ActiveHubTheme,
    Size = UDim2.fromOffset(WindowWidth, WindowHeight),
    MinSize = Vector2.new(
        math.min(320, WindowWidth),
        math.min(300, WindowHeight)
    ),
    OpenButton = {
        Enabled = false,
    },
    KeySystem = {
        Title = "BOTAK HUB | KEY SYSTEM",
        Description = "Enter your BOTAK HUB access key to continue.",
        Note = "Authentication secured by Panda Auth PUSL-V4.",
        URL = PandaGetKeyURL,
        SaveKey = true,
        KeyValidator = ValidatePandaKey,
    },
})--==================================================
-- NOTIFICATIONS
--==================================================

local function Notify(title, content, icon)
    if HubClosed or not NotificationsEnabled then
        return
    end

    pcall(function()
        WindUI:Notify({
            Title = title,
            Content = content,
            Duration = 3,
            Icon = icon or "info",
        })
    end)
end

--==================================================
-- SMART DROPDOWN CONTROLLER
--==================================================

local function CreateManagedDropdown(tab, config)
    local dropdown = tab:Dropdown(config)

    if type(dropdown) ~= "table"
        or type(dropdown.DropdownMenu) ~= "table" then
        return dropdown
    end

    local menu = dropdown.DropdownMenu
    local originalOpen = menu.Open
    local originalClose = menu.Close

    if type(originalOpen) ~= "function"
        or type(originalClose) ~= "function" then
        return dropdown
    end

    local function ManagedClose(...)
        if ActiveDropdown == dropdown then
            ActiveDropdown = nil
        end

        return originalClose(menu, ...)
    end

    local function ManagedOpen(...)
        if ActiveDropdown == dropdown then
            return ManagedClose()
        end

        if ActiveDropdown then
            local previous = ActiveDropdown
            ActiveDropdown = nil

            local previousMenu = previous.DropdownMenu

            if previousMenu
                and type(previousMenu.Close) == "function" then
                pcall(previousMenu.Close)
            end
        end

        ActiveDropdown = dropdown
        return originalOpen(menu, ...)
    end

    menu.Open = ManagedOpen
    menu.Close = ManagedClose
    dropdown.Open = ManagedOpen
    dropdown.Close = ManagedClose

    return dropdown
end

local function CloseAllDropdowns()
    if not ActiveDropdown then
        return
    end

    local dropdown = ActiveDropdown
    ActiveDropdown = nil

    local menu = dropdown.DropdownMenu

    if menu and type(menu.Close) == "function" then
        pcall(menu.Close)
    end
end

--==================================================
-- TABS
--==================================================

local Home = Window:Tab({
    Title = "Home",
    Icon = "house",
})

-- UNIVERSAL GAME ADAPTER (UI and lifecycle only)
local GameAdapter = {
    Active = false,
    Name = "Unsupported game",
    Controls = {},
    Preferences = {
        Rarities = {Common = false, Rare = false, Epic = false, Legendary = false,
            Mythic = false, Secret = false, Eternal = true, Divine = true, Primordial = true},
        Auto = {AutoBaby = false, AutoBuy = false, AutoOrb = false, AutoReturnTreadmill = false},
    },
    Cleanup = nil,
}

if game.GameId == 10772162465 then
    GameAdapter.Name = "Evolve A Pet"
    GameAdapter.Active = true
    local Baby = Window:Tab({Title = "Evolve A Pet", Icon = "paw-print"})
    local Training = Window:Tab({Title = "Training", Icon = "dumbbell"})
    Baby:Section({Title = "Baby Automation"})
    local function AddPreferenceToggle(tab, title, key)
        GameAdapter.Controls["EvolvePet_" .. key] = tab:Toggle({
            Title = title,
            Desc = "Saved preference only; automation unavailable.",
            Type = "Checkbox",
            Value = GameAdapter.Preferences.Auto[key],
            Callback = function(value)
                if GameAdapter.Active then
                    GameAdapter.Preferences.Auto[key] = value == true
                end
            end,
        })
    end
    do
        local function FindSpawnDetector()
            local Plots = workspace:FindFirstChild("Plots")
            if not Plots then return nil end
            for _, Plot in ipairs(Plots:GetChildren()) do
                local Data = Plot:FindFirstChild("Data")
                local Owner = Data and Data:FindFirstChild("Owner")
                if Owner and Owner:IsA("ObjectValue") and Owner.Value == Player then
                    local Spawn = Plot:FindFirstChild("BabySpawn")
                    local Sign = Spawn and Spawn:FindFirstChild("SpawnBabySign")
                    local Button = Sign and Sign:FindFirstChild("Button")
                    local Head = Button and Button:FindFirstChild("Head")
                    return Head and Head:FindFirstChildOfClass("ClickDetector")
                end
            end
        end
        GameAdapter.Controls.EvolvePet_AutoBaby = Baby:Toggle({
            Title = "Auto Spawn Baby",
            Desc = "Automatically spawn babies in your own plot every 2 seconds.",
            Type = "Checkbox",
            Value = false,
            Callback = function(value)
                if not Runtime.Active or HubClosed or not GameAdapter.Active then return end
                if value and type(fireclickdetector) ~= "function" then
                    GameAdapter.Preferences.Auto.AutoBaby = false
                    Notify("Auto Spawn Baby", "Executor does not support fireclickdetector.", "x")
                    return
                end
                GameAdapter.Preferences.Auto.AutoBaby = value == true
            end,
        })
        task.spawn(function()
            while Runtime.Active and GameAdapter.Active and not HubClosed do
                if GameAdapter.Preferences.Auto.AutoBaby then
                    local Detector = FindSpawnDetector()
                    if Detector and type(fireclickdetector) == "function" then
                        local ok, err = pcall(fireclickdetector, Detector)
                        if not ok then warn("[Auto Baby]", err) end
                    end
                end
                task.wait(2)
            end
        end)
    end
    do
        local Pets
        GameAdapter.Controls.EvolvePet_AutoBuy = Baby:Toggle({
            Title = "Auto Buy Baby",
            Desc = "Buy selected rarities automatically; spawn continues independently.",
            Type = "Checkbox",
            Value = false,
            Callback = function(value)
                if not Runtime.Active or HubClosed or not GameAdapter.Active then return end
                if value and type(fireproximityprompt) ~= "function" then
                    GameAdapter.Preferences.Auto.AutoBuy = false
                    Notify("Auto Buy Baby", "Executor does not support fireproximityprompt.", "x")
                    return
                end
                GameAdapter.Preferences.Auto.AutoBuy = value == true
            end,
        })
        task.spawn(function()
            while Runtime.Active and GameAdapter.Active and not HubClosed do
                if GameAdapter.Preferences.Auto.AutoBuy then
                    local ok, err = pcall(function()
                        if not Pets then
                            Pets = require(game:GetService("ReplicatedStorage").GameData.Pets)
                        end
                        local Plots = workspace:FindFirstChild("Plots")
                        if not Plots then return end
                        for _, Plot in ipairs(Plots:GetChildren()) do
                            local Data = Plot:FindFirstChild("Data")
                            local Owner = Data and Data:FindFirstChild("Owner")
                            if Owner and Owner:IsA("ObjectValue") and Owner.Value == Player then
                                local Result = Data:FindFirstChild("BabyResult")
                                local Spawn = Plot:FindFirstChild("BabySpawn")
                                if not Result or not Result:IsA("StringValue") or not Spawn then return end
                                local Snapshot = Result.Value
                                local ID, Name, Weight = Snapshot:match("^([^|]+)|([^|]+)|([^|]+)$")
                                local Pet = Name and Pets[Name]
                                if not Pet or not GameAdapter.Preferences.Rarities[Pet.Rarity] then return end
                                local Point = Spawn:FindFirstChild("BabySpawnPoint")
                                local Center = Point and Point:FindFirstChild("Center")
                                local Anchor = Center and Center:FindFirstChild("BuyPromptAnchor")
                                local Buy = Anchor and Anchor:FindFirstChild("Buy")
                                if Buy and Buy:IsA("ProximityPrompt") and Buy.Enabled
                                    and Buy.ActionText == "Buy"
                                    and Buy.ObjectText:match("^%$[%d,.]+[KMBT]?$")
                                    and Result.Value == Snapshot and Owner.Value == Player
                                    and Runtime.Active and GameAdapter.Active and not HubClosed
                                    and GameAdapter.Preferences.Auto.AutoBuy
                                    and type(fireproximityprompt) == "function" then
                                    fireproximityprompt(Buy)
                                    print("[Auto Buy] Request sent", Name, Pet.Rarity, Buy.ObjectText)
                                end
                                return
                            end
                        end
                    end)
                    if not ok then warn("[Auto Buy]", err) end
                end
                task.wait(0.2)
            end
        end)
    end
    Baby:Section({Title = "Rarity Selection"})
    GameAdapter.Controls.EvolvePet_Rarities = CreateManagedDropdown(Baby, {
        Title = "Select Rarities",
        Desc = "Select one or more rarities.",
        Values = {"Common", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Eternal", "Divine", "Primordial"},
        Value = {"Eternal", "Divine", "Primordial"},
        Multi = true,
        AllowNone = true,
        Callback = function(value)
            if not GameAdapter.Active or type(value) ~= "table" then return end
            local rarities = GameAdapter.Preferences.Rarities
            for rarity in pairs(rarities) do rarities[rarity] = false end
            for key, item in pairs(value) do
                if type(item) == "string" and rarities[item] ~= nil then
                    rarities[item] = true
                elseif type(key) == "string" and rarities[key] ~= nil then
                    rarities[key] = item == true
                end
            end
        end,
    })
    do
        local Collected = setmetatable({}, {__mode = "k"})
        GameAdapter.Controls.EvolvePet_AutoOrb = Training:Toggle({
            Title = "Auto Orbs",
            Desc = "Automatically collect boost orbs.",
            Type = "Checkbox",
            Value = false,
            Callback = function(value)
                if not Runtime.Active or HubClosed or not GameAdapter.Active then return end
                if value and type(firesignal) ~= "function" then
                    GameAdapter.Preferences.Auto.AutoOrb = false
                    Notify("Auto Orbs", "Executor does not support firesignal.", "x")
                    return
                end
                GameAdapter.Preferences.Auto.AutoOrb = value == true
            end,
        })
        task.spawn(function()
            while Runtime.Active and GameAdapter.Active and not HubClosed do
                if GameAdapter.Preferences.Auto.AutoOrb then
                    local GUI = PlayerGui:FindFirstChild("BoostOrbs")
                    if GUI and GUI:IsA("ScreenGui") and GUI.Enabled then
                        for _, Frame in ipairs(GUI:GetChildren()) do
                            if not Runtime.Active or HubClosed or not GameAdapter.Active
                                or not GameAdapter.Preferences.Auto.AutoOrb then break end
                            if Frame:IsA("Frame") and Frame.Name == "Orb" then
                                local Button = Frame:FindFirstChild("Orb")
                                if Button and Button:IsA("GuiButton") and Frame.Visible
                                    and Button.Visible and not Collected[Button] then
                                    local success = pcall(function()
                                        firesignal(Button.Activated)
                                    end)
                                    if success then Collected[Button] = true end
                                end
                            end
                        end
                    end
                end
                task.wait(0.1)
            end
        end)
    end
    do
        local function FindOwnTreadmill()
            local Plots = workspace:FindFirstChild("Plots")
            if not Plots then return nil end
            for _, Plot in ipairs(Plots:GetChildren()) do
                local Data = Plot:FindFirstChild("Data")
                local Owner = Data and Data:FindFirstChild("Owner")
                if Owner and Owner:IsA("ObjectValue") and Owner.Value == Player then
                    local Segment = Plot:FindFirstChild("TreadmillSegment")
                    local Treadmill = Segment and Segment:FindFirstChild("Treadmill")
                    local Belt = Treadmill and Treadmill:FindFirstChild("Conveyor")
                    if Belt and Belt:IsA("BasePart") then return Belt end
                end
            end
            return nil
        end
        GameAdapter.Controls.EvolvePet_AutoReturnTreadmill = Training:Toggle({
            Title = "Auto Treadmill",
            Desc = "Instant start and return to your own treadmill.",
            Type = "Checkbox",
            Value = false,
            Callback = function(value)
                if not Runtime.Active or HubClosed or not GameAdapter.Active then return end
                GameAdapter.Preferences.Auto.AutoReturnTreadmill = value == true
            end,
        })
        task.spawn(function()
            while Runtime.Active and GameAdapter.Active and not HubClosed do
                if GameAdapter.Preferences.Auto.AutoReturnTreadmill then
                    local Character = Player.Character
                    local Root = Character and Character:FindFirstChild("HumanoidRootPart")
                    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
                    if Root and Humanoid and Humanoid.Health > 0
                        and Player:GetAttribute("OnTreadmill") ~= true then
                        local Belt = FindOwnTreadmill()
                        if Belt then
                            Root.CFrame = Belt.CFrame * CFrame.new(0, Belt.Size.Y / 2 + 3, 0)
                        end
                    end
                end
                task.wait(0.25)
            end
        end)
    end
    do
        local FruitTab = Window:Tab({Title = "Smart Fruit Farming", Icon = "apple"})
        local Prefs = {AutoCollect=true, AutoRepeat=true, AutoDayRetry=true, AutoUnequip=true}
        local StopFruit
        local FarmToggle
        local function StopFarm()
            if StopFruit then StopFruit(); StopFruit = nil end
        end
        local function StartFruit(OnStop)
local Player = game:GetService("Players").LocalPlayer
local RunService = game:GetService("RunService")
local PPS = game:GetService("ProximityPromptService")
local UIS = game:GetService("UserInputService")
local Fruits = workspace:FindFirstChild("Fruits")
if not Fruits then return nil end

local SafeX = 80
local SurfaceDistance = 1.5


local Active = true
local Stop
local State = "Searching"
local Target
local StartedAt = os.clock()
local SettleStarted = 0
local Connections = {}
local VisiblePrompts = {}
local SkippedTargets = setmetatable({}, {__mode = "k"})
local TargetSkipCooldown = 10
local InventoryBefore = {}
local DepositTimeout = 2
local HoldingPrompt
local RetryCount = 0
local MaxRetries = 3
local CollectDeadline = 0
local ResponseGrace = 2
local DayRetryPending = false
local DayRetryAt = 0
local LastPosition
local DayRetryDelay = 3
local NightFallback = 10
local RestockEndsAt = 0
local DaySource
local LastDayTimer
local NextDayProbe = 0
local function FindDaySource()
    for _, Object in ipairs({workspace, Player, game:GetService("ReplicatedStorage"), Fruits}) do
        if Object:GetAttribute("FruitResetEndsAt") ~= nil then return Object end
    end
    for _, Object in ipairs(game:GetDescendants()) do
        if Object:GetAttribute("FruitResetEndsAt") ~= nil then return Object end
    end
end
local function ResetInProgress()
    if not DaySource then return false end
    local Now = workspace:GetServerTimeNow()
    for _, Name in ipairs({"FruitNightEndsAt", "FruitResetHoldEndsAt"}) do
        local Ends = DaySource:GetAttribute(Name)
        if type(Ends) == "number" and Ends > Now then return true end
    end
    return false
end

local Rarity = {
    Common = 1, Uncommon = 2, Rare = 3,
    Epic = 4, Legendary = 5, Mythic = 6,
    Cosmic = 7, Secret = 8, Eternal = 9,
    Divine = 10
}

local Mutation = {
    Normal = 1, Golden = 2,
    Diamond = 3, Rainbow = 4
}

local Weather = {
    Normal = 1, Wet = 2, Moonlit = 2,
    Frozen = 3, Shocked = 4,
    Bloodlit = 5, Aurora = 6
}

local Biome = {
    Grass = 1, Sand = 2, Jungle = 3,
    Ice = 4, Ocean = 5, Volcano = 6,
    Galaxy = 7, Heaven = 8
}

local function GetCharacter()
    local C = Player.Character
    if not C then return end

    return C:FindFirstChild("HumanoidRootPart"),
        C:FindFirstChildOfClass("Humanoid")
end

local function GetWeather(Value)
    if not Value or Value == "" then
        return Weather.Normal
    end

    local Rank

    for Name in tostring(Value):gmatch("%a+") do
        if Weather[Name] then
            Rank = math.max(Rank or 0, Weather[Name])
        end
    end

    return Rank
end

local function MatchFruit(Fruit)
    if not Fruit or not Fruit:IsA("BasePart") then
        return false
    end

    local Owner = Fruit:GetAttribute("OwnerUserId")

    if Owner ~= nil and Owner ~= Player.UserId then
        return false
    end

    local rarity = Fruit:GetAttribute("Rarity")
    local spawn = Fruit:GetAttribute("SpawnMutation") or "Normal"
    local biome = Fruit:GetAttribute("Zone")
    local weather = Fruit:GetAttribute("Mutations")
    if not weather or weather == "" then weather = "Normal" end

    -- Empty groups are ignored; all groups empty means ALL.
    local anySelected = false
    for _, map in ipairs({Prefs.Rarity, Prefs.Spawn, Prefs.Weather, Prefs.Biome}) do
        for _, selected in pairs(map) do
            if selected == true then anySelected = true; break end
        end
    end
    if not anySelected then return true end
    if Prefs.Rarity[rarity] == true or Prefs.Spawn[spawn] == true
        or Prefs.Biome[biome] == true then return true end
    for name in tostring(weather):gmatch("%a+") do
        if Prefs.Weather[name] == true then return true end
    end
    return false
end

local function GetPriority(Fruit)
    return (Rarity[Fruit:GetAttribute("Rarity")] or 0)
        * 1000000
        + (Mutation[
            Fruit:GetAttribute("SpawnMutation") or "Normal"
        ] or 0) * 10000
        + (GetWeather(Fruit:GetAttribute("Mutations"))
            or 0) * 100
        + (Biome[Fruit:GetAttribute("Zone")] or 0)
end

-- STACK DETECTION FIX

local function ParseStack(Name)
    local Base, Amount = Name:match(
        "^(.-)%s+[xX](%d+)%s*$"
    )

    if Base and Amount then
        return Base, tonumber(Amount) or 1
    end

    return Name, 1
end

local function GetInventory()
    local Items = {}
    local Seen = {}

    local function Scan(Container)
        if not Container then return end

        for _, Item in ipairs(Container:GetChildren()) do
            if Item:IsA("Tool") and not Seen[Item] then
                Seen[Item] = true

                local Base, Amount = ParseStack(Item.Name)

                Items[Base] = (Items[Base] or 0) + Amount
            end
        end
    end

    Scan(Player.Character)
    Scan(Player:FindFirstChildOfClass("Backpack"))

    return Items
end

local function GetDeposit()
    local Current = GetInventory()

    for Name, Amount in pairs(Current) do
        local Before = InventoryBefore[Name] or 0

        if Amount > Before then
            return Name, Amount - Before
        end
    end
end

-- HIGHLIGHT

local Highlight = Instance.new("Highlight")
Highlight.Name = "BOTAK_FRUIT_V29"
Highlight.FillColor = Color3.fromRGB(50,255,100)
Highlight.OutlineColor = Color3.fromRGB(50,255,100)
Highlight.FillTransparency = 0.8
Highlight.DepthMode = Enum.HighlightDepthMode.Occluded
Highlight.Enabled = false
Highlight.Parent = Player.PlayerGui

local function SetTarget(Fruit)
    Target = Fruit
    Highlight.Adornee = Fruit
    Highlight.Enabled = Fruit ~= nil

    if Fruit then
        print("[TARGET]", Fruit.Name)
        print("[RARITY]", Fruit:GetAttribute("Rarity"))
        print("[SPAWN]", Fruit:GetAttribute("SpawnMutation") or "Normal")
        print("[WEATHER]", Fruit:GetAttribute("Mutations") or "Normal")
        print("[BIOME]", Fruit:GetAttribute("Zone"))
        print("[PRIORITY]", GetPriority(Fruit))
    end
end

local function GetSurfaceDistance(Fruit, Position)
    local P = Fruit.CFrame:PointToObjectSpace(Position)
    local S = Fruit.Size / 2

    local Closest = Vector3.new(
        math.clamp(P.X, -S.X, S.X),
        math.clamp(P.Y, -S.Y, S.Y),
        math.clamp(P.Z, -S.Z, S.Z)
    )

    return (
        Position - Fruit.CFrame:PointToWorldSpace(Closest)
    ).Magnitude
end

local function FindFruit(Root)
    local Best
    local BestScore = -math.huge
    local BestDistance = math.huge

    for _, Fruit in ipairs(Fruits:GetChildren()) do
        if MatchFruit(Fruit) and (SkippedTargets[Fruit] or 0) <= os.clock() then
            local Prompt = Fruit:FindFirstChild("StealPrompt")

            if Prompt
                and Prompt:IsA("ProximityPrompt")
                and Prompt.Enabled then

                local Score = GetPriority(Fruit)
                local Distance = GetSurfaceDistance(
                    Fruit, Root.Position
                )

                if Score > BestScore
                    or (Score == BestScore
                    and Distance < BestDistance) then

                    Best = Fruit
                    BestScore = Score
                    BestDistance = Distance
                end
            end
        end
    end

    return Best
end

local function Unequip()
    if not Prefs.AutoUnequip then return end

    local Root, Humanoid = GetCharacter()

    if Root and Humanoid and Root.Position.X >= SafeX then
        local Tool = Player.Character:FindFirstChildOfClass("Tool")

        if Tool then
            print("[AUTO UNEQUIP]", Tool.Name)
            Humanoid:UnequipTools()
        end
    end
end

local function Release(Humanoid, NextState)
    if Humanoid then
        Humanoid:Move(Vector3.zero, false)
    end

    SetTarget(nil)
    State = NextState or "Idle"
    StartedAt = os.clock()
end

-- AUTO RETARGET
local function Retarget(Humanoid)
    if HoldingPrompt then
        local Prompt = HoldingPrompt
        HoldingPrompt = nil
        pcall(function() Prompt:InputHoldEnd() end)
    end
    RetryCount = 0
    CollectDeadline = 0
    SettleStarted = 0
    Release(Humanoid, "Searching")
    print("[AUTO RETARGET] Searching new fruit")
end

local function PickupFailed(reason)
    local _, Humanoid = GetCharacter()
    if Target then SkippedTargets[Target] = os.clock() + TargetSkipCooldown end
    if HoldingPrompt then
        local prompt = HoldingPrompt
        HoldingPrompt = nil
        pcall(function() prompt:InputHoldEnd() end)
    end
    RetryCount = 0
    CollectDeadline = 0
    Release(Humanoid, Prefs.AutoRepeat and "Searching" or "Idle")
    warn("[PICKUP FAILED]", reason)
end

-- COLLECT

local function Collect(Prompt)
    if not Active or State == "Collecting" or HoldingPrompt then
        return
    end

    if not Prefs.AutoCollect then
        PickupFailed("Auto collect disabled")
        return
    end

    if not Prompt
        or not Prompt.Enabled
        or not VisiblePrompts[Prompt]
        or Prompt.Parent ~= Target then

        PickupFailed("Prompt unavailable")
        return
    end

    State = "Collecting"
    StartedAt = os.clock()
    HoldingPrompt = Prompt
    CollectDeadline = os.clock() + Prompt.HoldDuration + ResponseGrace

    task.spawn(function()
        local OK, Error = pcall(function()
            Prompt:InputHoldBegin()

            task.wait(Prompt.HoldDuration + 0.1)

            if HoldingPrompt == Prompt then
                Prompt:InputHoldEnd()
                HoldingPrompt = nil
            end
        end)

        if not OK then
            if HoldingPrompt == Prompt then
                HoldingPrompt = nil
            end
            warn("[COLLECT ERROR]", Error)

            if Active and State == "Collecting" then
                PickupFailed("Collect error")
            end
        end
    end)
end

-- PROMPT MONITOR

local LastMismatchLog = -math.huge

table.insert(Connections,
    PPS.PromptShown:Connect(function(Prompt)
        if Prompt.Name ~= "StealPrompt" then return end
        VisiblePrompts[Prompt] = true
        if not Active or not Target then return end
        local Fruit = Prompt.Parent
        if Fruit == Target then
            print("[CORRECT PROMPT]", Fruit.Name, "Exclusivity:", tostring(Prompt.Exclusivity))
            return
        end
        if State ~= "Settling" and State ~= "WaitingPickup" then
            return
        end
        local Now = os.clock()
        if Now - LastMismatchLog < 2 then return end
        LastMismatchLog = Now
        warn("[PROMPT CONFLICT]")
        print("[EXPECTED]", Target.Name)
        print("[VISIBLE]", Fruit and Fruit.Name or "Unknown")
    end)
)

table.insert(Connections,
    PPS.PromptHidden:Connect(function(Prompt)
        VisiblePrompts[Prompt] = nil
        if Active and Target and Prompt.Parent == Target
            and Prompt.Name == "StealPrompt" then
            print("[TARGET PROMPT HIDDEN]", Target.Name,
                "State:", State, "Enabled:", Prompt.Enabled,
                "Exclusivity:", tostring(Prompt.Exclusivity))
        end
    end)
)

table.insert(Connections,
    PPS.PromptTriggered:Connect(function(Prompt, Who)
        if not Active or Who ~= Player then return end
        if Prompt.Name ~= "StealPrompt" then return end

        if not Prompt.Parent
            or Prompt.Parent.Parent ~= Fruits then
            return
        end

        if State ~= "Collecting"
            and State ~= "WaitingPickup"
            and State ~= "Navigating"
            and State ~= "Settling" then
            return
        end

        if Prompt.Parent == Target then
            print("[CORRECT TARGET]", Prompt.Parent.Name)
        else
            warn("[WRONG FRUIT]", Prompt.Parent.Name)
        end

        SetTarget(nil)
        State = "Returning"
        StartedAt = os.clock()

        print("[V29.9] Returning to Safe Zone")
    end)
)

-- KEYBOARD

table.insert(Connections,
    UIS.InputBegan:Connect(function(Input, Processed)
        if Processed or not Active then return end

        if Input.KeyCode == Enum.KeyCode.P then
            OnStop()
        end
    end)
)

-- ANTI-STUCK: asynchronous path recovery, direct movement by default.
local PathService = game:GetService("PathfindingService")
local Recovery = {State = nil, Target = nil, Attempts = 0, Token = 0}
local function ResetRecovery()
    Recovery.Token = Recovery.Token + 1
    Recovery.State = nil
    Recovery.Target = nil
    Recovery.Position = nil
    Recovery.Pending = false
    Recovery.Waypoints = nil
    Recovery.Attempts = 0
end
local function RecoverMovement(Root, Humanoid)
    local moving = State == "Navigating" or State == "Returning"
    if not moving then ResetRecovery(); return false end
    if Recovery.State ~= State or Recovery.Target ~= Target or Recovery.Root ~= Root then
        ResetRecovery()
        Recovery.State, Recovery.Target, Recovery.Root = State, Target, Root
    end
    local now = os.clock()
    if Recovery.Pending then Humanoid:Move(Vector3.zero, false); return true end
    if Recovery.Waypoints then
        local waypoint = Recovery.Waypoints[Recovery.Index]
        if waypoint then
            local delta = waypoint.Position - Root.Position
            local flat = Vector3.new(delta.X, 0, delta.Z)
            if flat.Magnitude <= 2 then
                Recovery.Index = Recovery.Index + 1
            elseif now - Recovery.PathStarted < 8 then
                if waypoint.Action == Enum.PathWaypointAction.Jump then Humanoid.Jump = true end
                Humanoid:Move(flat.Unit * math.min(1, flat.Magnitude / 8), false)
                return true
            else
                Recovery.Waypoints = nil
            end
            if Recovery.Waypoints then return true end
        end
        Recovery.Waypoints = nil
        Recovery.Position = nil
    end
    if not Recovery.Position then
        Recovery.Position, Recovery.Time = Root.Position, now
        return false
    end
    if (Root.Position - Recovery.Position).Magnitude >= 0.5 then
        Recovery.Position, Recovery.Time = Root.Position, now
        return false
    end
    if now - Recovery.Time < 1 then return false end
    if Recovery.Attempts >= 3 then
        warn("[ANTI STUCK] Recovery limit reached")
        if State == "Navigating" then PickupFailed("Obstacle recovery failed")
        else Release(Humanoid, "Idle") end
        ResetRecovery()
        return true
    end
    Recovery.Attempts = Recovery.Attempts + 1
    Recovery.Pending = true
    local token = Recovery.Token
    local origin = Root.Position
    local destination = Target and Target.Position or Vector3.new(SafeX + 5, origin.Y, origin.Z)
    print("[ANTI STUCK] Recalculating path", Recovery.Attempts)
    Humanoid:Move(Vector3.zero, false)
    task.spawn(function()
        local path = PathService:CreatePath({AgentCanJump = true})
        local ok = pcall(function() path:ComputeAsync(origin, destination) end)
        if not Active or Recovery.Token ~= token then return end
        Recovery.Pending = false
        Recovery.Position = nil
        if ok and path.Status == Enum.PathStatus.Success then
            Recovery.Waypoints = path:GetWaypoints()
            Recovery.Index = 2
            Recovery.PathStarted = os.clock()
        else
            warn("[ANTI STUCK] No valid path")
        end
    end)
    return true
end

-- MOVEMENT SYSTEM

table.insert(Connections,
    RunService.RenderStepped:Connect(function()

        if not Active then return end


        local Root, Humanoid = GetCharacter()

        if not Root or not Humanoid
            or Humanoid.Health <= 0 then

            ResetRecovery()
            State = "Idle"
            SetTarget(nil)
            return
        end

        if (not DaySource or not DaySource.Parent) and os.clock() >= NextDayProbe then
            NextDayProbe = os.clock() + 5
            DaySource = FindDaySource()
            LastDayTimer = DaySource and DaySource:GetAttribute("FruitResetEndsAt")
            if DaySource then print("[DAY SOURCE]", DaySource:GetFullName()) end
        end
        if DaySource then
            local Timer = DaySource:GetAttribute("FruitResetEndsAt")
            if type(Timer) == "number" then
                if Prefs.AutoDayRetry and type(LastDayTimer) == "number" and Timer > LastDayTimer then
                    DayRetryPending = true
                    DayRetryAt = os.clock() + DayRetryDelay
                    if HoldingPrompt then
                        pcall(function() HoldingPrompt:InputHoldEnd() end)
                        HoldingPrompt = nil
                    end
                    Release(Humanoid, "WaitingForRestock")
                    print("[AUTO DAY RETRY] Day timer changed")
                end
                LastDayTimer = Timer
            end
        end

        -- Detect a large server reposition into the safe area.
        local Position = Root.Position
        if Prefs.AutoDayRetry and LastPosition and Position.X >= SafeX
            and (Position - LastPosition).Magnitude >= 150 then
            DayRetryPending = true
            DayRetryAt = os.clock() + DayRetryDelay
            if HoldingPrompt then
                pcall(function() HoldingPrompt:InputHoldEnd() end)
                HoldingPrompt = nil
            end
            Release(Humanoid, "WaitingForRestock")
            print("[AUTO DAY RETRY] Base teleport detected")
        end
        LastPosition = Position

        local resetting = ResetInProgress()
        if Prefs.AutoDayRetry and resetting then
            if not DayRetryPending then
                DayRetryPending = true
                DayRetryAt = os.clock() + DayRetryDelay
                print("[DAY RESET] Waiting for restock")
            end
            RestockEndsAt = os.clock() + DayRetryDelay
        end
        if DayRetryPending and not Prefs.AutoDayRetry then
            DayRetryPending = false
            Release(Humanoid, "Idle")
        end
        if DayRetryPending then
            if State ~= "WaitingForRestock" then
                Release(Humanoid, "WaitingForRestock")
            end
            if HoldingPrompt then
                local prompt = HoldingPrompt
                HoldingPrompt = nil
                pcall(function() prompt:InputHoldEnd() end)
            end
            Humanoid:Move(Vector3.zero, false)
            ResetRecovery()
            RetryCount = 0
            CollectDeadline = 0
            SettleStarted = 0
            local now = os.clock()
            -- Without a replicated night timer, allow the full reset window.
            if RestockEndsAt == 0 then
                local night = DaySource and DaySource:GetAttribute("FruitNightEndsAt")
                local hold = DaySource and DaySource:GetAttribute("FruitResetHoldEndsAt")
                local serverNow = workspace:GetServerTimeNow()
                local remaining = math.max(0,
                    type(night) == "number" and night - serverNow or 0,
                    type(hold) == "number" and hold - serverNow or 0)
                RestockEndsAt = now + (remaining > 0 and remaining or NightFallback) + DayRetryDelay
            end
            if resetting or now < math.max(DayRetryAt, RestockEndsAt) then
                return
            end
            DayRetryPending = false
            RestockEndsAt = 0
            table.clear(SkippedTargets)
            InventoryBefore = {}
            Unequip()
            State = "Searching"
            StartedAt = now
            print("[RESTOCK READY] Navigation resumed")
        end

        if State == "Navigating" or State == "Settling"
            or State == "WaitingPickup" then
            local Prompt = Target and Target:FindFirstChild("StealPrompt")
            if not Target or Target.Parent ~= Fruits or not MatchFruit(Target)
                or not Prompt or not Prompt.Enabled then
                PickupFailed("Target unavailable")
            end
        end

        if (State == "Navigating" and os.clock() - StartedAt <= 35)
            or (State == "Returning"
                and Root.Position.X < SafeX and os.clock() - StartedAt <= 20) then
            if RecoverMovement(Root, Humanoid) then return end
        else
            ResetRecovery()
        end

        if State == "Searching" then

            local Fruit = FindFruit(Root)

            if Fruit then
                InventoryBefore = GetInventory()
                RetryCount = 0
                SetTarget(Fruit)
                State = "Navigating"
                StartedAt = os.clock()
            else
                State = "Cooldown"
                StartedAt = os.clock()
            end

        elseif State == "Navigating"
            or State == "Settling" then

            if not Target
                or Target.Parent ~= Fruits
                or not MatchFruit(Target)
                or os.clock() - StartedAt > 35 then

                PickupFailed("Navigation failed")
                return
            end

            local Prompt = Target:FindFirstChild("StealPrompt")

            if not Prompt or not Prompt.Enabled then
                PickupFailed("Prompt disabled")
                return
            end

            local Delta = Target.Position - Root.Position
            local Direction = Vector3.new(Delta.X,0,Delta.Z)

            local Distance = GetSurfaceDistance(
                Target, Root.Position
            )

            local V = Root.AssemblyLinearVelocity
            local Speed = Vector3.new(V.X,0,V.Z).Magnitude

            local InRange =
                Delta.Magnitude <= Prompt.MaxActivationDistance

            if State == "Settling" then

                Humanoid:Move(Vector3.zero, false)

                if os.clock() - SettleStarted >= 0.25 then

                    if Distance <= SurfaceDistance + 0.5
                        and InRange
                        and Speed <= 5
                        and VisiblePrompts[Prompt] then

                        print("[PRECISE ARRIVAL]", Target.Name)
                        Collect(Prompt)

                    elseif Distance > SurfaceDistance + 0.5 then

                        State = "Navigating"
                        print("[ANTI OVERSHOOT] Correcting")

                    elseif os.clock() - SettleStarted > 2 then

                        if RetryCount < MaxRetries
                            and Direction.Magnitude > 0.5 then

                            RetryCount = RetryCount + 1
                            State = "Navigating"

                            print("[PROMPT RETRY]", RetryCount)

                        else
                            PickupFailed("Prompt retry exhausted")
                        end
                    end
                end

                return
            end

            if Distance <= SurfaceDistance
                and InRange
                and (RetryCount == 0
                    or VisiblePrompts[Prompt]) then

                Humanoid:Move(Vector3.zero, false)
                State = "Settling"
                SettleStarted = os.clock()
                return
            end

            if Direction.Magnitude <= 0.5 then
                Humanoid:Move(Vector3.zero, false)

                if InRange and VisiblePrompts[Prompt] then
                    State = "Settling"
                    SettleStarted = os.clock()
                else
                    if InRange and not VisiblePrompts[Prompt] then
                        print("[WAITING PROMPT] Prompt not visible")
                    else
                        print("[ACTION] Switching target")
                    end
                    warn("[POSITION DEBUG]")
                    print("Horizontal Distance:", Direction.Magnitude)
                    print("3D Distance:", Delta.Magnitude)
                    print("Surface Distance:", Distance)
                    print("Height Difference:", Delta.Y)
                    print("Activation Range:", Prompt.MaxActivationDistance)
                    print("Prompt Visible:", VisiblePrompts[Prompt] == true)
                    print("Line Of Sight:", Prompt.RequiresLineOfSight)
                    print("In Range:", InRange)
                    print("Movement Speed:", Speed)
                    SkippedTargets[Target] = os.clock() + TargetSkipCooldown
                    print("[TARGET SKIPPED]", Target.Name)
                    PickupFailed("Target skipped")
                end

                return
            end

            -- FAST APPROACH V26/V27

            local Scale = 1

            if Distance <= 3 then
                Scale = 0.06
            elseif Distance <= 7 then
                Scale = 0.18
            elseif Distance <= 15 then
                Scale = 0.45
            end

            if Speed > 100 and Distance <= 15 then
                Scale = math.min(Scale, 0.15)
            end

            if RetryCount > 0 and Distance <= 5 then
                Scale = math.min(Scale, 0.03)
            end

            Humanoid:Move(Direction.Unit * Scale, false)

        elseif State == "Collecting" then

            if os.clock() >= CollectDeadline then
                PickupFailed("Collect timeout")
            end

        elseif State == "Returning" then

            if Root.Position.X >= SafeX then
                Release(Humanoid, "Depositing")
                print("[SAFE ZONE] Arrived")

            elseif os.clock() - StartedAt > 20 then
                Release(Humanoid, "Idle")
                warn("[RETURN TIMEOUT]")

            else
                Humanoid:Move(Vector3.new(1,0,0), false)
            end

        elseif State == "Depositing" then

            local Name, Amount = GetDeposit()

            if Name then

                print("[DEPOSIT DETECTED]", Name)
                print("[STACK INCREASE]", "+" .. Amount)

                Unequip()

                if Prefs.AutoRepeat then
                    State = "Searching"
                    StartedAt = os.clock()
                    print("[AUTO REPEAT]")
                else
                    State = "Idle"
                end

            elseif os.clock() - StartedAt >= DepositTimeout then
                Unequip()
                warn("[DEPOSIT UNCONFIRMED]")
                if Prefs.AutoRepeat then
                    State = "Searching"
                    StartedAt = os.clock()
                    print("[AUTO RETARGET] Searching new fruit")
                else
                    State = "Idle"
                end
            end

        elseif State == "Cooldown" then

            if os.clock() - StartedAt >= 0.25 then
                State = "Searching"
                StartedAt = os.clock()
            end
        end
    end)
)

-- CLEANUP

Stop = function()
    if not Active then return end

    Active = false

    if HoldingPrompt then
        pcall(function()
            HoldingPrompt:InputHoldEnd()
        end)

        HoldingPrompt = nil
    end

    for _, Connection in ipairs(Connections) do
        Connection:Disconnect()
    end

    local _, Humanoid = GetCharacter()

    if Humanoid then
        Humanoid:Move(Vector3.zero, false)
    end

    Highlight:Destroy()
    table.clear(VisiblePrompts)

    Target = nil
    State = "Idle"

    print("[V29.9] Disabled")
end


            return Stop
        end
        FruitTab:Section({Title = "Smart Fruit Farming"})
        FarmToggle = FruitTab:Toggle({Title="Auto Farm Fruit", Type="Checkbox", Value=false,
            Callback=function(value)
                if not Runtime.Active or HubClosed then return end
                StopFarm()
                if value then
                    StopFruit = StartFruit(function()
                        StopFarm()
                        if FarmToggle then FarmToggle:Set(false) end
                    end)
                    if not StopFruit then
                        Notify("Fruit Farming", "Fruits folder unavailable.", "x")
                        task.defer(function() if FarmToggle then FarmToggle:Set(false) end end)
                    end
                end
            end})
        local function Group(title, key, values, defaults)
            local map = {}
            Prefs[key] = map
            for _, name in ipairs(values) do map[name] = table.find(defaults, name) ~= nil end
            GameAdapter.Controls["Fruit_" .. key] = CreateManagedDropdown(FruitTab, {
                Title = title,
                Desc = "OR filter; all four empty = ALL",
                Values = values,
                Value = defaults,
                Multi = true,
                AllowNone = true,
                Callback = function(value)
                    if type(value) ~= "table" then return end
                    for name in pairs(map) do map[name] = false end
                    for k, item in pairs(value) do
                        if type(item) == "string" and map[item] ~= nil then
                            map[item] = true
                        elseif type(k) == "string" and map[k] ~= nil then
                            map[k] = item == true
                        end
                    end
                end,
            })
        end
        Group("Rarity Selection","Rarity",{"Common","Uncommon","Rare","Epic","Legendary","Mythic","Cosmic","Secret","Eternal","Divine"},{})
        Group("Spawn Mutation Selection","Spawn",{"Normal","Golden","Diamond","Rainbow"},{})
        Group("Weather Mutation Selection","Weather",{"Normal","Wet","Moonlit","Frozen","Shocked","Bloodlit","Aurora"},{})
        Group("Biome Selection","Biome",{"Grass","Sand","Jungle","Ice","Ocean","Volcano","Galaxy","Heaven"},{})
        -- Internal fruit movement options remain enabled.
        GameAdapter.StopFruit = StopFarm
    end
    GameAdapter.Cleanup = function()
        if GameAdapter.StopFruit then GameAdapter.StopFruit() end
        GameAdapter.Active = false
        GameAdapter.Preferences.Auto.AutoBaby = false
        GameAdapter.Preferences.Auto.AutoBuy = false
        GameAdapter.Preferences.Auto.AutoOrb = false
        GameAdapter.Preferences.Auto.AutoReturnTreadmill = false
        table.clear(GameAdapter.Controls)
    end
end

local Config = Window:Tab({
    Title = "Config Manager",
    Icon = "folder-cog",
})

local Settings = Window:Tab({
    Title = "Settings",
    Icon = "settings",
})

local About = Window:Tab({
    Title = "About",
    Icon = "info",
})

--==================================================
-- HOME
--==================================================

Home:Section({
    Title = "Welcome",
})

Home:Paragraph({
    Title = "BOTAK HUB v1.6.8",
    Desc = "Universal Edition | Day Reset & Restock Fix",
})

Home:Section({
    Title = "Game Information",
})

Home:Paragraph({
    Title = "Game Name",
    Desc = GameInfo.Name,
})

Home:Paragraph({
    Title = "Game Identification",
    Desc = "Place ID: " .. tostring(GameInfo.PlaceId)
        .. "\nGame ID: " .. tostring(GameInfo.GameId),
})

Home:Paragraph({
    Title = "Creator",
    Desc = GameInfo.Creator,
})

Home:Paragraph({
    Title = "Server",
    Desc = GameInfo.ServerType,
})

Home:Paragraph({Title = "Game Adapter", Desc = GameAdapter.Name .. (GameAdapter.Active and " | Auto Orbs, Treadmill and Baby Spawn ready" or " | Core only")})

Home:Section({
    Title = "System Monitor",
})

FPSMonitor = Home:Paragraph({
    Title = "Performance",
    Desc = "FPS: Calculating...\nPing: Calculating...",
})

MemoryMonitor = Home:Paragraph({
    Title = "Memory",
    Desc = "Calculating...",
})

PlayerMonitor = Home:Paragraph({
    Title = "Players",
    Desc = "Calculating...",
})

UptimeMonitor = Home:Paragraph({
    Title = "Session Uptime",
    Desc = "Calculating...",
})

HubStatusMonitor = Home:Paragraph({
    Title = "Hub Status",
    Desc = "Initializing...",
})

KeyValidationMonitor = Home:Paragraph({
    Title = "Key Validation Timer",
    Desc = "Status: Waiting for key validation...\nRemaining: Not available",
})

--==================================================
-- CONFIG MANAGER
--==================================================

local ConfigReady = false
local ConfigName = "default"
local CurrentConfig

local ConfigManager = Window.ConfigManager

if ConfigManager then
    local ok, result = pcall(function()
        return ConfigManager:Init(Window)
    end)

    ConfigReady = ok and result ~= false
end

--==================================================
-- CONFIG NAME VALIDATION
--==================================================

local function CleanConfigName(name)
    if type(name) ~= "string" and type(name) ~= "number" then
        return nil
    end

    name = tostring(name)
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    name = name:gsub("%.json$", "")
    name = name:gsub("[^%w_%-]", "")

    name = name:sub(1, 32)

    if name == "" then
        return nil
    end

    return name
end

local function GetConfigList()
    if not ConfigReady then
        return {}
    end

    local ok, result = pcall(function()
        return ConfigManager:AllConfigs()
    end)

    if not ok or type(result) ~= "table" then
        return {}
    end

    local cleanList = {}
    local seen = {}

    for _, item in ipairs(result) do
        local cleanName = CleanConfigName(item)

        if cleanName and not seen[cleanName] then
            seen[cleanName] = true
            table.insert(cleanList, cleanName)
        end
    end

    table.sort(cleanList)
    return cleanList
end

local function GetAutoLoadConfig()
    local data = ReadJSON(AutoLoadFile)

    if not data or type(data.ConfigName) ~= "string" then
        return nil
    end

    if data.PlaceId ~= nil
        and tonumber(data.PlaceId) ~= game.PlaceId then
        return nil
    end

    return CleanConfigName(data.ConfigName)
end

Config:Section({
    Title = "Configuration",
})

ConfigInput = Config:Input({
    Title = "Config Name",
    Value = ConfigName,
    Placeholder = "Enter config name",

    Callback = function(value)
        ConfigName = CleanConfigName(value) or ""
    end,
})

ConfigDropdown = CreateManagedDropdown(Config, {
    Title = "Select Config",
    Values = GetConfigList(),
    Value = ConfigName,
    AllowNone = true,

    Callback = function(value)
        if value then
            local cleanName = CleanConfigName(value)

            if cleanName then
                ConfigName = cleanName
                ConfigInput:Set(ConfigName)
            end
        end
    end,
})

local function RefreshConfigs()
    if not ConfigReady then
        Notify("Config", "Config Manager unavailable.", "x")
        return
    end

    local ok = pcall(function()
        ConfigDropdown:Refresh(GetConfigList())
    end)

    if not ok then
        Notify("Config", "Could not refresh config list.", "x")
        return
    end

    Notify("Config", "Config list refreshed.", "refresh-cw")
end

local function RegisterConfigControls(config)
    if not config then
        return
    end

    pcall(function()
        if NotificationToggle then
            config:Register("ShowNotifications", NotificationToggle)
        end
    end)
    for name, control in pairs(GameAdapter.Controls) do
        pcall(function() config:Register(name, control) end)
    end
end

local function GetValidConfigName()
    local name = CleanConfigName(ConfigName)

    if not name then
        Notify(
            "Invalid Config Name",
            "Use letters, numbers, underscore or hyphen.",
            "alert-circle"
        )

        return nil
    end

    return name
end

local function SaveConfig()
    if not ConfigReady then
        Notify("Config", "Config Manager unavailable.", "x")
        return
    end

    local name = GetValidConfigName()

    if not name then
        return
    end

    local ok, result = pcall(function()
        CurrentConfig = ConfigManager:CreateConfig(name)

        if not CurrentConfig
            or type(CurrentConfig.Save) ~= "function" then
            error("Config Save method unavailable")
        end

        RegisterConfigControls(CurrentConfig)
        return CurrentConfig:Save()
    end)

    if ok and result ~= false then
        ConfigName = name
        RefreshConfigs()
        Notify("Config Saved", name, "check")
    else
        Notify("Save Failed", name, "x")
    end
end

local function LoadConfig()
    if not ConfigReady then
        Notify("Config", "Config Manager unavailable.", "x")
        return
    end

    local name = GetValidConfigName()

    if not name then
        return
    end

    local exists = false

    for _, item in ipairs(GetConfigList()) do
        if item == name then
            exists = true
            break
        end
    end

    if not exists then
        Notify("Load Failed", "Config does not exist: " .. name, "x")
        return
    end

    local ok, result = pcall(function()
        CurrentConfig = ConfigManager:CreateConfig(name)

        if not CurrentConfig
            or type(CurrentConfig.Load) ~= "function" then
            error("Config Load method unavailable")
        end

        RegisterConfigControls(CurrentConfig)
        return CurrentConfig:Load()
    end)

    if ok and result ~= false then
        ConfigName = name
        Notify("Config Loaded", name, "check")
    else
        Notify("Load Failed", name, "x")
    end
end

local function DeleteConfig()
    if not ConfigReady then
        Notify("Config", "Config Manager unavailable.", "x")
        return
    end

    local name = GetValidConfigName()

    if not name then
        return
    end

    local ok, result = pcall(function()
        return ConfigManager:DeleteConfig(name)
    end)

    if ok and result then
        if GetAutoLoadConfig() == name then
            DeleteJSON(AutoLoadFile)
        end

        ConfigName = "default"
        ConfigInput:Set(ConfigName)

        RefreshConfigs()
        Notify("Config Deleted", name, "check")
    else
        Notify("Delete Failed", name, "x")
    end
end

local function SetAsAutoLoad()
    if not ConfigReady then
        Notify("Autoload", "Config Manager unavailable.", "x")
        return
    end

    local name = GetValidConfigName()

    if not name then
        return
    end

    local found = false

    for _, item in ipairs(GetConfigList()) do
        if item == name then
            found = true
            break
        end
    end

    if not found then
        Notify("Autoload", "Save the config first.", "alert-circle")
        return
    end

    local saved = WriteJSON(AutoLoadFile, {
        ConfigName = name,
        PlaceId = game.PlaceId,
    })

    if saved then
        Notify("Autoload Enabled", name, "check")
    else
        Notify("Autoload Failed", "Could not save autoload.", "x")
    end
end

local function RemoveAutoLoad()
    local ok = DeleteJSON(AutoLoadFile)

    if ok then
        Notify("Autoload", "Autoload disabled.", "check")
    else
        Notify("Autoload", "Could not remove autoload file.", "x")
    end
end

Config:Section({
    Title = "Config Actions",
})

CreateManagedDropdown(Config, {
    Title = "Configuration Actions",

    Values = {
        {
            Title = "Save Config",
            Icon = "save",
            Callback = SaveConfig,
        },
        {
            Title = "Load Config",
            Icon = "folder-open",
            Callback = LoadConfig,
        },
        {
            Title = "Delete Config",
            Icon = "trash",
            Callback = DeleteConfig,
        },
        {
            Title = "Refresh Configs",
            Icon = "refresh-cw",
            Callback = RefreshConfigs,
        },
        {
            Title = "Set as Autoload",
            Icon = "zap",
            Callback = SetAsAutoLoad,
        },
        {
            Title = "Remove Autoload",
            Icon = "x-circle",
            Callback = RemoveAutoLoad,
        },
    },
})

AutoLoadStatus = Config:Paragraph({
    Title = "Autoload Status",
    Desc = "Checking...",
})

--==================================================
-- SETTINGS SNAPSHOT / AUTO SAVE
--==================================================

Config:Section({
    Title = "Auto Save & Backup",
    Opened = true,
})

AutoSaveStatus = Config:Paragraph({
    Title = "Config Status",
    Desc = "Initializing...",
})

local function GetSettingsSnapshot()
    return {
        Theme = Appearance.Theme,
        ThemeColor = Appearance.ThemeColor,
        ToggleScale = Appearance.ToggleScale,
        TogglePosition = Appearance.TogglePosition,
        ToggleCustomPosition = Appearance.ToggleCustomPosition,

        Hotkey = AdvancedSettings.Hotkey.Name,
        ShowFPS = AdvancedSettings.ShowFPS,
        ShowPing = AdvancedSettings.ShowPing,
        PerformanceMode = AdvancedSettings.PerformanceMode,

        NotificationsEnabled = NotificationsEnabled,
    }
end

local function GetSnapshotString()
    local ok, result = pcall(function()
        return HttpService:JSONEncode(GetSettingsSnapshot())
    end)

    return ok and result or nil
end

local function SaveAllSettings()
    if HubClosed or V116.Saving then
        return false
    end

    V116.Saving = true

    local appearanceSaved = SaveAppearance()
    local settingsSaved = SaveAdvancedSettings()
    local preferencesSaved = SavePreferences()

    local success = appearanceSaved
        and settingsSaved
        and preferencesSaved

    if success then
        V116.LastSave = os.time()
        V116.LastSnapshot = GetSnapshotString()
    end

    V116.Saving = false
    return success
end

local function UpdateV116Status()
    if HubClosed or not AutoSaveStatus then
        return
    end

    local backupAvailable = FileExists(BackupFile)

    pcall(function()
        AutoSaveStatus:SetDesc(
            "Version: 1.6.8"
            .. "\nAuto Save: " .. (V116.AutoSave and "ON" or "OFF")
            .. "\nLast Save: " .. (
                V116.LastSave > 0
                and os.date("%H:%M:%S", V116.LastSave)
                or "Not saved"
            )
            .. "\nBackup: " .. (
                backupAvailable and "Available" or "Not created"
            )
            .. "\nConfig Manager: " .. (
                ConfigReady and "Ready" or "Unavailable"
            )
        )
    end)
end

--==================================================
-- BACKUP VALIDATION HELPERS
--==================================================

local function ValidateAppearanceData(data)
    if type(data) ~= "table" then
        return false
    end

    if data.Theme ~= nil
        and data.Theme ~= "Dark"
        and data.Theme ~= "Light" then
        return false
    end

    if data.ThemeColor ~= nil
        and not ThemeGradients[data.ThemeColor] then
        return false
    end

    if data.ToggleScale ~= nil then
        if not IsFiniteNumber(data.ToggleScale)
            or data.ToggleScale < 0.5
            or data.ToggleScale > 1.5 then
            return false
        end
    end

    if data.TogglePosition ~= nil then
        if data.TogglePosition ~= "Custom"
            and not TogglePositions[data.TogglePosition] then
            return false
        end
    end

    if data.TogglePosition == "Custom" then
        local custom = data.ToggleCustomPosition

        if type(custom) ~= "table" then
            return false
        end

        for _, key in ipairs({
            "XScale",
            "XOffset",
            "YScale",
            "YOffset",
        }) do
            if not IsFiniteNumber(tonumber(custom[key])) then
                return false
            end
        end

        if math.abs(tonumber(custom.XScale)) > 2
            or math.abs(tonumber(custom.YScale)) > 2
            or math.abs(tonumber(custom.XOffset)) > 10000
            or math.abs(tonumber(custom.YOffset)) > 10000 then
            return false
        end
    end

    return true
end

local function ValidateSettingsData(data)
    if type(data) ~= "table" then
        return false
    end

    if data.Hotkey ~= nil then
        if type(data.Hotkey) ~= "string" then
            return false
        end

        local valid = false

        for _, name in ipairs(SupportedHotkeys) do
            if name == data.Hotkey then
                valid = true
                break
            end
        end

        if not valid then
            return false
        end
    end

    for _, key in ipairs({
        "ShowFPS",
        "ShowPing",
        "PerformanceMode",
    }) do
        if not IsBooleanOrNil(data[key]) then
            return false
        end
    end

    return true
end

local function ValidatePreferencesData(data)
    return type(data) == "table"
        and IsBooleanOrNil(data.NotificationsEnabled)
end

local function ValidateAutoloadData(data)
    if data == nil then
        return true
    end

    if type(data) ~= "table" then
        return false
    end

    if data.ConfigName ~= nil then
        if type(data.ConfigName) ~= "string"
            or not CleanConfigName(data.ConfigName) then
            return false
        end
    end

    if data.PlaceId ~= nil
        and not IsFiniteNumber(tonumber(data.PlaceId)) then
        return false
    end

    return true
end

--==================================================
-- BACKUP SYSTEM
--==================================================

local function CreateBackup()
    if type(writefile) ~= "function" then
        Notify("Backup Failed", "File saving unavailable.", "x")
        return
    end

    if not SaveAllSettings() then
        Notify("Backup Failed", "Could not save current settings.", "x")
        return
    end

    local backup = {
        Version = "1.6.8",
        CreatedAt = os.time(),

        Appearance = ReadJSON(AppearanceFile),
        Settings = ReadJSON(SettingsFile),
        Preferences = ReadJSON(PreferencesFile),
        Autoload = ReadJSON(AutoLoadFile),
    }

    if not ValidateAppearanceData(backup.Appearance)
        or not ValidateSettingsData(backup.Settings)
        or not ValidatePreferencesData(backup.Preferences)
        or not ValidateAutoloadData(backup.Autoload) then
        Notify("Backup Failed", "Settings data failed validation.", "x")
        return
    end

    local ok = WriteJSON(BackupFile, backup)

    Notify(
        ok and "Backup Created" or "Backup Failed",
        ok and "Settings backed up successfully."
            or "Could not create backup.",
        ok and "check" or "x"
    )

    UpdateV116Status()
end

--==================================================
-- FLOATING TOGGLE APPEARANCE
--==================================================

local function ApplyFloatingScale()
    if not Toggle or not ToggleScale then
        return
    end

    local scale = math.clamp(
        Appearance.ToggleScale or 1,
        0.5,
        1.5
    )

    ToggleScale.Scale = scale
end

local function ApplyToggleAppearance()
    if not Toggle then
        return
    end

    local colors = ThemeGradients[Appearance.ThemeColor]
        or ThemeGradients.Aurora

    if ToggleStroke then
        ToggleStroke.Color = colors[2] or colors[1]
    end

    if ToggleGradient then
        local keypoints = {}

        for index, color in ipairs(colors) do
            table.insert(
                keypoints,
                ColorSequenceKeypoint.new(
                    (index - 1) / (#colors - 1),
                    color
                )
            )
        end

        ToggleGradient.Color = ColorSequence.new(keypoints)
        ToggleGradient.Rotation = 25
    end

    Toggle.BackgroundColor3 = colors[1]
end

local function ApplySavedTogglePosition(animated)
    if not Toggle then
        return
    end

    local target

    if Appearance.TogglePosition == "Custom" then
        target = GetCustomTogglePosition()
    else
        target = TogglePositions[Appearance.TogglePosition]
            or TogglePositions.MiddleTop
    end

    if animated then
        CancelTween(ToggleTween)

        ToggleTween = TrackTween(TweenService:Create(
            Toggle,
            TweenInfo.new(
                0.3,
                Enum.EasingStyle.Quint,
                Enum.EasingDirection.Out
            ),
            {
                Position = target,
            }
        ))

        ToggleTween:Play()
    else
        Toggle.Position = target
    end
end

local function RefreshSelectedDropdown(dropdown, value)
    if not dropdown then
        return
    end

    pcall(function()
        if type(dropdown.Set) == "function" then
            dropdown:Set(value)
        elseif type(dropdown.Select) == "function" then
            dropdown:Select(value)
        end
    end)
end

--==================================================
-- BACKUP VALIDATION / RESTORE
--==================================================

local function ValidateBackup(backup)
    if type(backup) ~= "table" then
        return false
    end

    if backup.Version ~= nil
        and type(backup.Version) ~= "string" then
        return false
    end

    if not ValidateAppearanceData(backup.Appearance)
        or not ValidateSettingsData(backup.Settings)
        or not ValidatePreferencesData(backup.Preferences)
        or not ValidateAutoloadData(backup.Autoload) then
        return false
    end

    return true
end

local function RestoreBackup()
    if type(readfile) ~= "function"
        or type(writefile) ~= "function" then
        Notify("Restore Failed", "File functions unavailable.", "x")
        return
    end

    if not FileExists(BackupFile) then
        Notify("Restore Failed", "Backup not found.", "x")
        return
    end

    local backup = ReadJSON(BackupFile)

    if not ValidateBackup(backup) then
        Notify("Restore Failed", "Invalid or corrupted backup.", "x")
        return
    end

    -- Keep existing file contents for rollback.
    local filesToRestore = {
        {
            Path = AppearanceFile,
            Data = backup.Appearance,
        },
        {
            Path = SettingsFile,
            Data = backup.Settings,
        },
        {
            Path = PreferencesFile,
            Data = backup.Preferences,
        },
    }

    if backup.Autoload ~= nil then
        table.insert(filesToRestore, {
            Path = AutoLoadFile,
            Data = backup.Autoload,
        })
    end

    local previousContents = {}

    for _, item in ipairs(filesToRestore) do
        previousContents[item.Path] = ReadRawFile(item.Path)
    end

    local restoreSuccess = true
    local writtenFiles = {}

    for _, item in ipairs(filesToRestore) do
        if not WriteJSON(item.Path, item.Data) then
            restoreSuccess = false
            break
        end

        table.insert(writtenFiles, item.Path)
    end

    if not restoreSuccess then
        -- Roll back files already changed.
        for _, path in ipairs(writtenFiles) do
            local previous = previousContents[path]

            if previous then
                pcall(writefile, path, previous)
            elseif type(delfile) == "function" then
                pcall(function()
                    if FileExists(path) then
                        delfile(path)
                    end
                end)
            end
        end

        Notify(
            "Restore Failed",
            "Restore was rolled back because a file could not be written.",
            "x"
        )

        return
    end

    LoadAppearance()
    LoadAdvancedSettings()
    LoadPreferences()

    ApplyFloatingScale()
    ApplyToggleAppearance()
    ApplySavedTogglePosition(false)

    ActiveHubTheme = ApplyHubTheme()

    RefreshSelectedDropdown(
        ThemeColorDropdown,
        Appearance.ThemeColor
    )

    RefreshSelectedDropdown(
        ThemeSelectorDropdown,
        Appearance.Theme
    )

    RefreshSelectedDropdown(
        HotkeyDropdown,
        AdvancedSettings.Hotkey.Name
    )

    if FPSLabel then
        FPSLabel.Visible = AdvancedSettings.ShowFPS
    end

    if MSLabel then
        MSLabel.Visible = AdvancedSettings.ShowPing
    end

    pcall(function()
        if ShowFPSToggle then
            ShowFPSToggle:Set(AdvancedSettings.ShowFPS)
        end

        if ShowPingToggle then
            ShowPingToggle:Set(AdvancedSettings.ShowPing)
        end

        if PerformanceToggle then
            PerformanceToggle:Set(AdvancedSettings.PerformanceMode)
        end

        if NotificationToggle then
            NotificationToggle:Set(NotificationsEnabled)
        end

        if HotkeyParagraph then
            HotkeyParagraph:SetDesc(
                "Current Hotkey: " .. AdvancedSettings.Hotkey.Name
            )
        end
    end)

    V116.LastSave = os.time()
    V116.LastSnapshot = GetSnapshotString()

    UpdateV116Status()

    Notify(
        "Backup Restored",
        "Settings restored successfully.",
        "check"
    )
end

--==================================================
-- AUTO SAVE TOGGLE
--==================================================

Config:Toggle({
    Title = "Auto Save Settings",
    Desc = "Automatically save when settings change.",
    Icon = "save",
    Type = "Checkbox",
    Value = V116.AutoSave,

    Callback = function(state)
        V116.AutoSave = state

        if state then
            SaveAllSettings()
        end

        UpdateV116Status()

        Notify(
            "Auto Save",
            state and "Auto Save enabled."
                or "Auto Save disabled.",
            "save"
        )
    end,
})

--==================================================
-- BACKUP ACTIONS
--==================================================

CreateManagedDropdown(Config, {
    Title = "Backup Actions",

    Values = {
        {
            Title = "Create Backup",
            Icon = "database",
            Callback = CreateBackup,
        },
        {
            Title = "Restore Backup",
            Icon = "refresh-ccw",
            Callback = RestoreBackup,
        },
        {
            Title = "Save Settings Now",
            Icon = "save",

            Callback = function()
                if SaveAllSettings() then
                    Notify(
                        "Settings Saved",
                        "All settings saved.",
                        "check"
                    )
                else
                    Notify(
                        "Save Failed",
                        "Could not save settings.",
                        "x"
                    )
                end

                UpdateV116Status()
            end,
        },
    },
})--==================================================
-- SETTINGS: NOTIFICATIONS
--==================================================

Settings:Section({
    Title = "Notifications",
})

NotificationToggle = Settings:Toggle({
    Title = "Notifications",
    Desc = "Enable or disable notifications.",
    Icon = "bell",
    Type = "Checkbox",
    Value = NotificationsEnabled,

    Callback = function(state)
        NotificationsEnabled = state
        SavePreferences()
    end,
})

--==================================================
-- SETTINGS: UI CUSTOMIZATION
--==================================================

Settings:Section({
    Title = "UI Customization",
})

local function SetFloatingScale(percent)
    if not IsFiniteNumber(percent) then
        return
    end

    percent = math.clamp(
        math.floor(percent + 0.5),
        50,
        150
    )

    Appearance.ToggleScale = percent / 100

    ApplyFloatingScale()

    if Appearance.TogglePosition == "Custom" then
        ApplySavedTogglePosition(false)
        SaveCustomTogglePosition()
    end

    SaveAppearance()
end

local function SetThemeColor(themeName)
    if not ThemeGradients[themeName] then
        return
    end

    Appearance.ThemeColor = themeName

    ActiveHubTheme = ApplyHubTheme()
    ApplyToggleAppearance()

    SaveAllSettings()

    Notify(
        "Theme Color",
        themeName .. " gradient applied to the full hub.",
        "palette"
    )
end

local function SetHubTheme(themeName)
    if themeName ~= "Dark" and themeName ~= "Light" then
        return
    end

    Appearance.Theme = themeName

    ActiveHubTheme = ApplyHubTheme()
    SaveAllSettings()

    Notify(
        "Theme Selector",
        themeName .. " theme applied.",
        "palette"
    )
end

Settings:Slider({
    Title = "Floating Toggle Scale",
    Desc = "Adjust floating toggle scale from 50% to 150%.",

    Value = {
        Min = 50,
        Max = 150,
        Default = math.floor(
            (Appearance.ToggleScale or 1) * 100 + 0.5
        ),
    },

    Step = 5,

    Callback = function(value)
        SetFloatingScale(value)
    end,
})

--==================================================
-- THEME COLOR DROPDOWN
--==================================================

ThemeColorDropdown = CreateManagedDropdown(Settings, {
    Title = "Theme Color",
    Desc = "Apply a gradient accent theme to the entire hub and floating toggle.",

    Values = {
        "Aurora",
        "Ocean",
        "Sunset",
        "Cyberpunk",
        "Emerald",
        "Crimson",
        "Gold",
        "CottonCandy",
        "Midnight",
        "Arctic",
    },

    Value = Appearance.ThemeColor,
    AllowNone = false,

    Callback = function(value)
        if value then
            SetThemeColor(value)
        end
    end,
})

--==================================================
-- THEME SELECTOR
--==================================================

ThemeSelectorDropdown = CreateManagedDropdown(Settings, {
    Title = "Theme Selector",
    Desc = "Choose the hub appearance.",

    Values = {
        "Dark",
        "Light",
    },

    Value = Appearance.Theme,
    AllowNone = false,

    Callback = function(value)
        if value then
            SetHubTheme(value)
        end
    end,
})

--==================================================
-- ADVANCED SETTINGS
--==================================================

Settings:Section({
    Title = "Advanced Settings",
})

HotkeyParagraph = Settings:Paragraph({
    Title = "Keyboard Shortcut",
    Desc = "Current Hotkey: " .. AdvancedSettings.Hotkey.Name,
})

HotkeyDropdown = CreateManagedDropdown(Settings, {
    Title = "Custom Hotkey",
    Desc = "Choose the keyboard shortcut to open or minimize the hub.",

    Values = SupportedHotkeys,
    Value = AdvancedSettings.Hotkey.Name,
    AllowNone = false,

    Callback = function(value)
        if not value then
            return
        end

        local keyCode = Enum.KeyCode[value]

        if not keyCode then
            return
        end

        AdvancedSettings.Hotkey = keyCode

        HotkeyParagraph:SetDesc(
            "Current Hotkey: " .. value
        )

        SaveAdvancedSettings()
    end,
})

ShowFPSToggle = Settings:Toggle({
    Title = "Show FPS",
    Icon = "activity",
    Type = "Checkbox",
    Value = AdvancedSettings.ShowFPS,

    Callback = function(state)
        AdvancedSettings.ShowFPS = state

        if FPSLabel then
            FPSLabel.Visible = state
        end

        SaveAdvancedSettings()
    end,
})

ShowPingToggle = Settings:Toggle({
    Title = "Show Ping",
    Icon = "signal",
    Type = "Checkbox",
    Value = AdvancedSettings.ShowPing,

    Callback = function(state)
        AdvancedSettings.ShowPing = state

        if MSLabel then
            MSLabel.Visible = state
        end

        SaveAdvancedSettings()
    end,
})

PerformanceToggle = Settings:Toggle({
    Title = "Performance Mode",
    Icon = "gauge",
    Type = "Checkbox",
    Value = AdvancedSettings.PerformanceMode,

    Callback = function(state)
        AdvancedSettings.PerformanceMode = state
        SaveAdvancedSettings()
    end,
})

--==================================================
-- ABOUT
--==================================================

About:Paragraph({
    Title = "BOTAK HUB v1.6.8",

    Desc = "Universal Edition\n"
        .. "Universal Game Adapter (Auto Baby + Auto Buy + Auto Orbs + Owner-Verified Auto Treadmill)\n"
        .. "Configuration Validation\n"
        .. "Backup Restore Protection\n"
        .. "Auto Save Stability\n"
        .. "Duplicate Execution Protection\n"
        .. "Improved Connection Manager\n"
        .. "Optimized System Monitor\n"
        .. "UI Lifecycle Protection\n"
        .. "Full Hub Theme Customization\n"
        .. "10 Gradient Theme Presets\n"
        .. "Floating Toggle Scale Slider\n"
        .. "Custom Toggle Position Save\n"
        .. "Custom Position Restore\n"
        .. "Persistent Dropdown Selection\n"
        .. "Responsive UI Layout\n"
        .. "Smart Dropdown Controller\n"
        .. "Dropdown Auto Close\n"
        .. "Realtime Floating Toggle\n"
        .. "Auto Save & Backup\n"
        .. "Config Autoload\n"
        .. "System Monitor",
})

--==================================================
-- DYNAMIC ISLAND
--==================================================

local OldToggle = PlayerGui:FindFirstChild("BOTAK_HUB_TOGGLE")

if OldToggle then
    pcall(function()
        OldToggle:Destroy()
    end)
end

ToggleGui = Instance.new("ScreenGui")
ToggleGui.Name = "BOTAK_HUB_TOGGLE"
ToggleGui.ResetOnSpawn = false
ToggleGui.DisplayOrder = 999999
ToggleGui.Parent = PlayerGui

Toggle = Instance.new("TextButton")
Toggle.Name = "BOTAK_TOGGLE"
Toggle.Size = UDim2.fromOffset(220, 72)

if Appearance.TogglePosition == "Custom" then
    Toggle.Position = GetCustomTogglePosition()
else
    Toggle.Position = TogglePositions[Appearance.TogglePosition]
        or TogglePositions.MiddleTop
end

Toggle.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
Toggle.Text = ""
Toggle.AutoButtonColor = false
Toggle.Active = true
Toggle.Visible = false
Toggle.ClipsDescendants = true
Toggle.Parent = ToggleGui

ToggleScale = Instance.new("UIScale")
ToggleScale.Name = "ToggleScale"
ToggleScale.Scale = Appearance.ToggleScale or 1
ToggleScale.Parent = Toggle

--==================================================
-- TOGGLE CORNER / STROKE / GRADIENT
--==================================================

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(1, 0)
Corner.Parent = Toggle

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(75, 75, 85)
Stroke.Thickness = 1.2
Stroke.Parent = Toggle

ToggleStroke = Stroke

local Gradient = Instance.new("UIGradient")
Gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(
        0,
        Color3.fromRGB(120, 75, 255)
    ),
    ColorSequenceKeypoint.new(
        0.5,
        Color3.fromRGB(40, 190, 255)
    ),
    ColorSequenceKeypoint.new(
        1,
        Color3.fromRGB(65, 245, 190)
    ),
})

Gradient.Rotation = 25
Gradient.Parent = Toggle

ToggleGradient = Gradient

ApplyToggleAppearance()

--==================================================
-- TOGGLE TITLE
--==================================================

local BrandLogo = Instance.new("ImageLabel")
BrandLogo.Name = "BotakLogo"
BrandLogo.Size = UDim2.fromOffset(32, 32)
BrandLogo.Position = UDim2.fromOffset(10, 20)
BrandLogo.BackgroundTransparency = 1
BrandLogo.Image = "rbxassetid://91575778845729"
BrandLogo.ScaleType = Enum.ScaleType.Fit
BrandLogo.Parent = Toggle

local Title = Instance.new("TextLabel")
Title.Size = UDim2.fromOffset(100, 22)
Title.Position = UDim2.fromOffset(45, 8)
Title.BackgroundTransparency = 1
Title.Text = "BOTAK HUB"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Toggle

local TapText = Instance.new("TextLabel")
TapText.Size = UDim2.fromOffset(100, 18)
TapText.Position = UDim2.fromOffset(45, 34)
TapText.BackgroundTransparency = 1
TapText.Text = "TAP TO SHOW"
TapText.TextColor3 = Color3.fromRGB(150, 150, 160)
TapText.Font = Enum.Font.GothamMedium
TapText.TextSize = 10
TapText.TextXAlignment = Enum.TextXAlignment.Left
TapText.Parent = Toggle

local Separator = Instance.new("Frame")
Separator.Size = UDim2.fromOffset(1, 46)
Separator.Position = UDim2.fromOffset(145, 13)
Separator.BackgroundColor3 = Color3.fromRGB(75, 75, 85)
Separator.BorderSizePixel = 0
Separator.Parent = Toggle

--==================================================
-- FPS LABEL
--==================================================

FPSLabel = Instance.new("TextLabel")
FPSLabel.Size = UDim2.fromOffset(65, 18)
FPSLabel.Position = UDim2.fromOffset(155, 9)
FPSLabel.BackgroundTransparency = 1
FPSLabel.Text = "FPS: --"
FPSLabel.TextColor3 = Color3.fromRGB(100, 230, 150)
FPSLabel.Font = Enum.Font.GothamBold
FPSLabel.TextSize = 11
FPSLabel.TextXAlignment = Enum.TextXAlignment.Left
FPSLabel.Visible = AdvancedSettings.ShowFPS
FPSLabel.Parent = Toggle

--==================================================
-- PING LABEL
--==================================================

MSLabel = Instance.new("TextLabel")
MSLabel.Size = UDim2.fromOffset(65, 18)
MSLabel.Position = UDim2.fromOffset(155, 38)
MSLabel.BackgroundTransparency = 1
MSLabel.Text = "MS: --"
MSLabel.TextColor3 = Color3.fromRGB(100, 180, 255)
MSLabel.Font = Enum.Font.GothamBold
MSLabel.TextSize = 11
MSLabel.TextXAlignment = Enum.TextXAlignment.Left
MSLabel.Visible = AdvancedSettings.ShowPing
MSLabel.Parent = Toggle

--==================================================
-- HOVER EVENTS
--==================================================

local function SetToggleHover(hovered)
    if not Toggle or not ToggleScale or not Stroke then
        return
    end

    ToggleHovered = hovered

    CancelTween(ToggleHoverTween)

    local baseScale = Appearance.ToggleScale or 1

    ToggleHoverTween = TrackTween(TweenService:Create(
        ToggleScale,
        TweenInfo.new(
            0.16,
            Enum.EasingStyle.Quint,
            Enum.EasingDirection.Out
        ),
        {
            Scale = baseScale * (hovered and 1.045 or 1),
        }
    ))

    ToggleHoverTween:Play()

    local strokeTween = TrackTween(TweenService:Create(
        Stroke,
        TweenInfo.new(
            0.16,
            Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out
        ),
        {
            Color = hovered
                and Color3.fromRGB(125, 125, 150)
                or Color3.fromRGB(75, 75, 85),

            Thickness = hovered and 1.8 or 1.2,
        }
    ))

    strokeTween:Play()
end

if not UIS.TouchEnabled then
    TrackConnection(Toggle.MouseEnter:Connect(function()
        if not HubClosed then
            SetToggleHover(true)
        end
    end))

    TrackConnection(Toggle.MouseLeave:Connect(function()
        if not HubClosed then
            SetToggleHover(false)
        end
    end))
end

--==================================================
-- TOGGLE ANIMATION
--==================================================

local function AnimateToggle(show)
    if not Toggle or HubClosed then
        return
    end

    CancelTween(ToggleTween)

    if show then
        Toggle.Visible = true
        Toggle.BackgroundTransparency = 1

        local targetPosition = Toggle.Position

        Toggle.Position = targetPosition
            + UDim2.fromOffset(0, 9)

        ToggleTween = TrackTween(TweenService:Create(
            Toggle,
            TweenInfo.new(
                0.26,
                Enum.EasingStyle.Quint,
                Enum.EasingDirection.Out
            ),
            {
                BackgroundTransparency = 0,
                Position = targetPosition,
            }
        ))

        ToggleTween:Play()
    else
        if not Toggle.Visible then
            return
        end

        local tween = TrackTween(TweenService:Create(
            Toggle,
            TweenInfo.new(
                0.18,
                Enum.EasingStyle.Quint,
                Enum.EasingDirection.In
            ),
            {
                BackgroundTransparency = 1,
                Position = Toggle.Position
                    + UDim2.fromOffset(0, 7),
            }
        ))

        ToggleTween = tween

        local completedConnection

        completedConnection = tween.Completed:Connect(function()
            RemoveConnection(completedConnection)

            if HubClosed or HubIsOpen or ToggleTween ~= tween then
                return
            end

            Toggle.Visible = false
            Toggle.BackgroundTransparency = 0

            ApplySavedTogglePosition(false)
        end)

        TrackConnection(completedConnection)
        tween:Play()
    end
end

--==================================================
-- HUB OPEN / MINIMIZE
--==================================================

local function OpenHub()
    if HubClosed or HubIsOpen then
        return
    end

    HubIsOpen = true
    AnimateToggle(false)

    pcall(function()
        Window:Open()
    end)
end

local function MinimizeHub()
    if HubClosed or not HubIsOpen then
        return
    end

    CloseAllDropdowns()
    HubIsOpen = false

    pcall(function()
        Window:Close()
    end)

    AnimateToggle(true)
end

--==================================================
-- DRAG STATE RESET
--==================================================

local function ResetDragState()
    dragging = false
    moved = false
    pressInput = nil
    startPointer = nil
    startPosition = nil

    if ToggleScale and not ToggleHovered then
        ToggleScale.Scale = Appearance.ToggleScale or 1
    end
end

--==================================================
-- DRAG SYSTEM
--==================================================

TrackConnection(Toggle.InputBegan:Connect(function(input)
    if HubClosed then
        return
    end

    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        pressInput = input
        startPointer = input.Position
        startPosition = Toggle.Position

        dragging = false
        moved = false
    end
end))

TrackConnection(UIS.InputChanged:Connect(function(input)
    if not pressInput or HubClosed then
        return
    end

    local mouseMove =
        pressInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement

    local touchMove =
        pressInput.UserInputType == Enum.UserInputType.Touch
        and input.UserInputType == Enum.UserInputType.Touch

    if not mouseMove and not touchMove then
        return
    end

    local delta = input.Position - startPointer

    if delta.Magnitude > DRAG_THRESHOLD then
        dragging = true
        moved = true
    end

    if dragging then
        local proposed = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )

        Toggle.Position = ClampPosition(proposed)
    end
end))

TrackConnection(UIS.InputEnded:Connect(function(input)
    if not pressInput or HubClosed then
        return
    end

    local mouseRelease =
        pressInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseButton1

    local touchRelease = input == pressInput

    if not mouseRelease and not touchRelease then
        return
    end

    local wasMoved = moved

    if not wasMoved then
        ResetDragState()
        OpenHub()
        return
    end

    SaveCustomTogglePosition()
    ResetDragState()
end))

-- Cancel an unfinished drag if the Roblox window loses focus.
TrackConnection(UIS.WindowFocusReleased:Connect(function()
    if pressInput then
        ResetDragState()
    end
end))

--==================================================
-- VIEWPORT POSITION CLAMP
--==================================================

local function ClampCustomTogglePosition()
    if not Toggle or HubClosed then
        return
    end

    if Appearance.TogglePosition ~= "Custom" then
        return
    end

    Toggle.Position = ClampPosition(Toggle.Position)
    SaveCustomTogglePosition()
end

local function ConnectViewportWatcher()
    RemoveConnection(ViewportConnection)
    ViewportConnection = nil

    local currentCamera = workspace.CurrentCamera

    if not currentCamera then
        return
    end

    ViewportConnection =
        currentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            if HubClosed then
                return
            end

            task.defer(function()
                if not HubClosed then
                    ClampCustomTogglePosition()
                end
            end)
        end)

    TrackConnection(ViewportConnection)
end

ConnectViewportWatcher()

CameraChangedConnection =
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        if HubClosed then
            return
        end

        ConnectViewportWatcher()

        task.defer(function()
            if not HubClosed then
                ClampCustomTogglePosition()
            end
        end)
    end)

TrackConnection(CameraChangedConnection)

--==================================================
-- HOTKEY
--==================================================

TrackConnection(UIS.InputBegan:Connect(function(input, processed)
    if HubClosed or processed then
        return
    end

    if input.KeyCode == AdvancedSettings.Hotkey then
        if HubIsOpen then
            MinimizeHub()
        else
            OpenHub()
        end
    end
end))--==================================================
-- SYSTEM MONITOR HELPERS
--==================================================

local CurrentFPS = "N/A"
local CurrentPing = 0

-- Heartbeat fallback: counts rendered simulation frames between samples.
local HeartbeatFrameCount = 0
local HeartbeatLastSample = os.clock()

local FPSHeartbeatConnection = TrackConnection(RunService.Heartbeat:Connect(function()
    HeartbeatFrameCount += 1
end))

local function ReadFPS()
    -- Prefer executor-provided FPS when available.
    local ok, value = pcall(function()
        if type(getfps) == "function" then
            return getfps()
        end
        return nil
    end)

    if ok and IsFiniteNumber(value) and value > 0 then
        return math.floor(value + 0.5)
    end

    -- Try the engine API, but do not depend on it being exposed by every runtime.
    ok, value = pcall(function()
        return RunService:GetAverageFrameRate()
    end)

    if ok and IsFiniteNumber(value) and value > 0 then
        return math.floor(value + 0.5)
    end

    -- Universal fallback based on Heartbeat samples.
    local now = os.clock()
    local elapsed = now - HeartbeatLastSample
    local frames = HeartbeatFrameCount

    HeartbeatFrameCount = 0
    HeartbeatLastSample = now

    if elapsed > 0 and frames > 0 then
        local measured = frames / elapsed
        if IsFiniteNumber(measured) and measured > 0 then
            return math.floor(measured + 0.5)
        end
    end

    return nil
end

local function FormatUptime(seconds)
    seconds = math.floor(seconds)

    return string.format(
        "%02d:%02d:%02d",
        math.floor(seconds / 3600),
        math.floor((seconds % 3600) / 60),
        seconds % 60
    )
end

local function UpdateFPSAndPing()
    if HubClosed then
        return
    end

    local fps = ReadFPS()
    local ping = 0

    if fps then
        CurrentFPS = fps
    end

    local pingOK, pingResult = pcall(function()
        return Player:GetNetworkPing() * 1000
    end)

    if pingOK and IsFiniteNumber(pingResult) then
        ping = math.floor(pingResult + 0.5)
    else
        ping = CurrentPing
    end

    CurrentPing = ping

    if FPSLabel then
        FPSLabel.Text = "FPS: " .. tostring(CurrentFPS)
    end

    if MSLabel then
        MSLabel.Text = "MS: " .. tostring(CurrentPing)
    end
end

local function UpdateSystemMonitor()
    if HubClosed then
        return
    end

    local memory = 0

    pcall(function()
        memory = StatsService:GetTotalMemoryUsageMb()
    end)

    local performanceText = ""

    if AdvancedSettings.ShowFPS then
        performanceText = "FPS: " .. tostring(CurrentFPS)
    end

    if AdvancedSettings.ShowPing then
        if performanceText ~= "" then
            performanceText ..= "\n"
        end

        performanceText ..= "Ping: " .. tostring(CurrentPing) .. " ms"
    end

    pcall(function()
        FPSMonitor:SetDesc(
            performanceText ~= ""
                and performanceText
                or "FPS and Ping display disabled."
        )

        MemoryMonitor:SetDesc(
            string.format("Memory: %.2f MB", memory)
        )

        PlayerMonitor:SetDesc(
            "Players: " .. #Players:GetPlayers()
            .. "/" .. Players.MaxPlayers
        )

        UptimeMonitor:SetDesc(
            "Uptime: " .. FormatUptime(
                os.clock() - HubStartTime
            )
        )

        HubStatusMonitor:SetDesc(
            "Status: " .. (HubIsOpen and "OPEN" or "MINIMIZED")
            .. "\nHotkey: " .. AdvancedSettings.Hotkey.Name
            .. "\nTheme: " .. Appearance.Theme
            .. "\nActive UI Theme: " .. tostring(ActiveHubTheme)
            .. "\nToggle Scale: "
            .. tostring(
                math.floor(
                    (Appearance.ToggleScale or 1) * 100 + 0.5
                )
            )
            .. "%"
            .. "\nTheme Color: " .. Appearance.ThemeColor
            .. "\nToggle Position: " .. Appearance.TogglePosition
        )

        if KeyValidationMonitor then
            KeyValidationMonitor:SetDesc(GetKeyValidationTimerText())
        end
    end)
end

--==================================================
-- OPTIMIZED SYSTEM MONITOR LOOP
--==================================================

task.spawn(function()
    local monitorInterval = 1
    local fpsInterval = 0.5
    local elapsed = 0

    while Runtime.Active and not HubClosed do
        task.wait(fpsInterval)

        if HubClosed or not Runtime.Active then
            break
        end

        UpdateFPSAndPing()

        if KeyValidationMonitor then
            pcall(function()
                KeyValidationMonitor:SetDesc(GetKeyValidationTimerText())
            end)
        end

        elapsed += fpsInterval

        if AdvancedSettings.PerformanceMode then
            monitorInterval = 2
        else
            monitorInterval = 1
        end

        if elapsed >= monitorInterval then
            UpdateSystemMonitor()
            elapsed = 0
        end
    end
end)

--==================================================
-- AUTO SAVE WATCHER
--==================================================

V116.LastSnapshot = GetSnapshotString()

task.spawn(function()
    while Runtime.Active and not HubClosed do
        task.wait(V116.Interval)

        if HubClosed or not Runtime.Active then
            break
        end

        if V116.AutoSave then
            local snapshot = GetSnapshotString()

            if snapshot and snapshot ~= V116.LastSnapshot then
                if SaveAllSettings() then
                    UpdateV116Status()
                end
            end
        end
    end
end)

--==================================================
-- AUTOLOAD STATUS
--==================================================

local function UpdateAutoLoadStatus()
    if not AutoLoadStatus then
        return
    end

    local name = GetAutoLoadConfig()

    pcall(function()
        AutoLoadStatus:SetDesc(
            name and ("Enabled\nConfig: " .. name)
            or "Disabled\nNo autoload config selected."
        )
    end)
end

--==================================================
-- CLEANUP SYSTEM
--==================================================

local function CleanupHub()
    if HubClosed then
        return
    end

    -- Save before setting HubClosed.
    pcall(SaveAllSettings)

    -- Stop new runtime operations.
    HubClosed = true
    HubIsOpen = false
    Runtime.Active = false

    if GameAdapter.Cleanup then
        pcall(GameAdapter.Cleanup)
    end

    -- Close active dropdown.
    pcall(CloseAllDropdowns)

    -- Reset drag state.
    ResetDragState()

    -- Disconnect all event connections.
    DisconnectAllConnections()

    ViewportConnection = nil
    CameraChangedConnection = nil

    -- Cancel running tweens.
    CancelAllTweens()

    ToggleTween = nil
    ToggleHoverTween = nil

    -- Destroy floating toggle.
    if ToggleGui then
        pcall(function()
            ToggleGui:Destroy()
        end)

        ToggleGui = nil
    end

    -- End Panda Auth session / heartbeat safely.
    if PandaAuth and type(PandaAuth.disconnect) == "function" then
        pcall(PandaAuth.disconnect)
    end

    -- Destroy WindUI window.
    if Window then
        pcall(function()
            Window:Destroy()
        end)
    end

    -- Clear runtime only if this instance owns it.
    if Environment[RuntimeKey] == Runtime then
        Environment[RuntimeKey] = nil
    end

    Runtime.Cleanup = nil
    Runtime.Active = false
end

Runtime.Cleanup = CleanupHub

--==================================================
-- TOPBAR
--==================================================

pcall(function()
    Window:DisableTopbarButtons({
        "Close",
        "Minimize",
    })

    Window:CreateTopbarButton(
        "Minimize",
        "minus",
        MinimizeHub,
        998
    )

    Window:CreateTopbarButton(
        "Close",
        "x",
        CleanupHub,
        999
    )
end)

pcall(function()
    Window:OnOpen(function()
        if not HubClosed then
            HubIsOpen = true
            AnimateToggle(false)
        end
    end)
end)

--==================================================
-- INITIALIZE
--==================================================

ApplyFloatingScale()
ApplySavedTogglePosition(false)

FPSLabel.Visible = AdvancedSettings.ShowFPS
MSLabel.Visible = AdvancedSettings.ShowPing

if not SaveAllSettings() then
    warn("[BOTAK HUB] Initial settings save failed.")
end

UpdateAutoLoadStatus()
UpdateV116Status()

--==================================================
-- AUTOLOAD
--==================================================

task.defer(function()
    task.wait(1)

    if HubClosed or not Runtime.Active or not ConfigReady then
        return
    end

    local name = GetAutoLoadConfig()

    if name then
        local found = false

        for _, configName in ipairs(GetConfigList()) do
            if CleanConfigName(configName) == name then
                found = true
                break
            end
        end

        if not found then
            Notify(
                "Autoload",
                "Config not found: " .. name,
                "x"
            )

            UpdateAutoLoadStatus()
            return
        end

        local ok, result = pcall(function()
            CurrentConfig = ConfigManager:CreateConfig(name)

            if not CurrentConfig
                or type(CurrentConfig.Load) ~= "function" then
                error("Config Load method unavailable")
            end

            RegisterConfigControls(CurrentConfig)
            return CurrentConfig:Load()
        end)

        if ok and result ~= false then
            ConfigName = name

            pcall(function()
                ConfigInput:Set(name)
            end)

            Notify(
                "Autoload",
                "Loaded: " .. name,
                "check"
            )
        else
            Notify(
                "Autoload",
                "Could not load: " .. name,
                "x"
            )
        end
    end

    UpdateAutoLoadStatus()
    UpdateV116Status()
end)

--==================================================
-- STARTUP NOTIFICATION
--==================================================

Notify(
    "BOTAK HUB",
    "Version 1.6.8 initialized!",
    "check"
)

--==================================================
-- CONSOLE
--==================================================

print("================================")
print("BOTAK HUB v1.6.8")
print("Game:", GameInfo.Name)
print("Place ID:", GameInfo.PlaceId)
print("Config Manager:", ConfigReady)
print("Auto Save:", V116.AutoSave)

print(
    "Toggle Scale:",
    math.floor((Appearance.ToggleScale or 1) * 100 + 0.5) .. "%"
)

print("Theme Color:", Appearance.ThemeColor)
print("Toggle Position:", Appearance.TogglePosition)

print(
    "Responsive Window:",
    WindowWidth,
    "x",
    WindowHeight
)

print("Duplicate Execution Protection: Enabled")
print("Improved Connection Manager: Enabled")
print("Optimized System Monitor: Enabled")
print("Config Name Validation: Enabled")
print("Backup Validation: Enabled")
print("Backup Restore Rollback: Enabled")
print("Auto Save Stability: Enabled")
print("Drag Input Protection: Enabled")
print("UI Lifecycle Protection: Enabled")
print("Smart Dropdown Controller: Enabled")
print("Persistent Dropdown Selection: Enabled")
print("Custom Toggle Position Save: Enabled")
print("Custom Toggle Position Restore: Enabled")
print("================================")
