local Monitor = {}

local StartedAt = os.clock()

function Monitor.GetUptime()
    return math.floor(os.clock() - StartedAt)
end

function Monitor.FormatUptime()
    local seconds = Monitor.GetUptime()

    local h = math.floor(seconds / 3600)
    local m = math.floor(seconds % 3600 / 60)
    local s = seconds % 60

    return string.format("%02d:%02d:%02d", h, m, s)
end

function Monitor.GetMemory()
    return game:GetService("Stats"):GetTotalMemoryUsageMb()
end

function Monitor.GetPlayerCount()
    return #game:GetService("Players"):GetPlayers()
end

return Monitor
