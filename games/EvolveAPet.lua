local EvolveAPet = {}

EvolveAPet.Name = "Evolve A Pet"
EvolveAPet.Version = "1.0.0"

EvolveAPet.PlaceId = 87702110422798
EvolveAPet.GameId = 10772162465

function EvolveAPet.IsSupported()
    return game.PlaceId == EvolveAPet.PlaceId
        or game.GameId == EvolveAPet.GameId
end

return EvolveAPet
