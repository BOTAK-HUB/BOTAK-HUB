--==================================================
-- BOTAK HUB | AUTHENTICATION MODULE
--==================================================

local Authentication = {}

Authentication.ServiceId = "botakhub"

Authentication.LibraryURL =
    "https://secure.pandauth.com/pv4/lib"

Authentication.KeyURL =
    "https://ads.pandauth.com/getkey/botakhub"

function Authentication.IsValidKeyFormat(key)
    return type(key) == "string"
        and key:match("%S") ~= nil
end

function Authentication.GetKeyURL()
    return Authentication.KeyURL
end

function Authentication.FormatTime(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))

    local days = math.floor(seconds / 86400)
    local hours = math.floor(seconds % 86400 / 3600)
    local minutes = math.floor(seconds % 3600 / 60)
    local remaining = seconds % 60

    if days > 0 then
        return string.format(
            "%dd %02dh %02dm %02ds",
            days, hours, minutes, remaining
        )
    end

    return string.format(
        "%02dh %02dm %02ds",
        hours, minutes, remaining
    )
end

function Authentication.GetRemainingTime(expiresAt)
    if type(expiresAt) ~= "number" then
        return nil
    end

    return math.max(0, expiresAt - os.time())
end

return Authentication
