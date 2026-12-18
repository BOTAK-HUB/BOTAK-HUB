local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local Core = require(RS:WaitForChild("Core"))
local Settings = Core.Config.GetDefaults()

local OldGui = PlayerGui:FindFirstChild("BOTAK_HUB_MODULAR")

if OldGui then
	OldGui:Destroy()
end

local Gui = Instance.new("ScreenGui")
Gui.Name = "BOTAK_HUB_MODULAR"
Gui.ResetOnSpawn = false
Gui.Parent = PlayerGui

local Frame = Instance.new("Frame")
Frame.Size = Core.UI.GetWindowSize(Core.UI.GetViewport())
Frame.Position = UDim2.fromScale(0.5, 0.5)
Frame.AnchorPoint = Vector2.new(0.5, 0.5)
Frame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
Frame.Parent = Gui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 16)
Corner.Parent = Frame

local Stroke = Instance.new("UIStroke")
Stroke.Thickness = 2
Stroke.Parent = Frame

local Gradient = Instance.new("UIGradient")
Gradient.Parent = Stroke

Core.Theme.ApplyGradient(Gradient, Settings.ThemeColor)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 60)
Title.BackgroundTransparency = 1
Title.Text = Core.UI.Title
Title.TextColor3 = Color3.new(1, 1, 1)
Title.TextSize = 24
Title.Font = Enum.Font.GothamBold
Title.Parent = Frame

print("[CORE] Ready")
print("[UI] Loaded successfully")
