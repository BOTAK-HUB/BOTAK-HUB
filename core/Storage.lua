local Storage = {}

local DataStoreService = game:GetService("DataStoreService")

local Store = DataStoreService:GetDataStore("BOTAK_HUB_Config_v1")
local BackupStore = DataStoreService:GetDataStore("BOTAK_HUB_Backup_v1")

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

function Storage.Backup(userId)
    local success, data = Storage.Load(userId)

    if not success or type(data) ~= "table" then
        return false, "No valid configuration"
    end

    return pcall(function()
        BackupStore:SetAsync(tostring(userId), {
            CreatedAt = os.time(),
            Data = data
        })
    end)
end

function Storage.Restore(userId)
    local success, backup = pcall(function()
        return BackupStore:GetAsync(tostring(userId))
    end)

    if not success or type(backup) ~= "table"
        or type(backup.Data) ~= "table" then
        return false, "Invalid backup"
    end

    return Storage.Save(userId, backup.Data)
end

return Storage
