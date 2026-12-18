local Core = {}

local RS = game:GetService("ReplicatedStorage")

Core.Theme = require(RS.Theme)
Core.Config = require(RS.Config)
Core.Authentication = require(RS.Authentication)
Core.UI = require(RS.UI)
Core.Monitor = require(RS.Monitor)

return Core
