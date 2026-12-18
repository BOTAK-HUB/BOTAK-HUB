local Authentication = {}

Authentication.ServiceId = "botakhub"

Authentication.LibraryURL =
    "https://secure.pandauth.com/pv4/lib"

Authentication.GetKeyURL =
    "https://ads.pandauth.com/getkey/botakhub"

function Authentication.IsValidKeyFormat(key)
    return type(key) == "string"
        and key:match("%S") ~= nil
end

function Authentication.GetKeyURL()
    return "https://ads.pandauth.com/getkey/botakhub"
end

return Authentication
