--==================================================
-- BOTAK HUB | AUTO SAVE MODULE
--==================================================

local AutoSave = {}

AutoSave.Interval = 60
AutoSave.Enabled = true

local Sessions = {}

function AutoSave.Start(userId, getSettings, saveSettings)
    AutoSave.Stop(userId)

    local session = {
        Active = true,
        LastSnapshot = nil,
        LastSave = 0
    }

    Sessions[userId] = session

    task.spawn(function()
        while session.Active do
            task.wait(AutoSave.Interval)

            if not session.Active then
                break
            end

            if AutoSave.Enabled then
                local ok, err = pcall(function()
                    local settings = getSettings()

                    local snapshot = game:GetService("HttpService")
                        :JSONEncode(settings)

                    if snapshot ~= session.LastSnapshot then
                        local saved = saveSettings(userId, settings)

                        if saved then
                            session.LastSnapshot = snapshot
                            session.LastSave = os.time()

                            print("[AUTO SAVE] Settings saved")
                        else
                            warn("[AUTO SAVE] Save failed")
                        end
                    end
                end)

                if not ok then
                    warn("[AUTO SAVE ERROR]", err)
                end
            end
        end
    end)
end

function AutoSave.Stop(userId)
    local session = Sessions[userId]

    if session then
        session.Active = false
        Sessions[userId] = nil
    end
end

function AutoSave.SetEnabled(enabled)
    AutoSave.Enabled = enabled == true
end

function AutoSave.GetLastSave(userId)
    local session = Sessions[userId]
    return session and session.LastSave or 0
end

return AutoSave
