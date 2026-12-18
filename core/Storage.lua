local Storage = {}

local DataStoreService = game:GetService("DataStoreService")
local Store = DataStoreService:GetDataStore("BOTAK_HUB_Config_v1")

function Storage.Save(userId, data)
    if type(data) ~= "table" then
        return false, "Invalid data"
    end

    return pcall(function()
        Store:SetAsync(tostring(userId), data)
    end)
end

function Storage.Load(userId)
    return pcall(function()
        return Store:GetAsync(tostring(userId))
    end)
end

return Storage
