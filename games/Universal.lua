local Universal = {}

Universal.Name = "Universal Mode"
Universal.Version = "1.0.0"

function Universal.GetGameInfo()
    return {
        PlaceId = game.PlaceId,
        GameId = game.GameId,
        Name = game.Name
    }
end

return Universal
