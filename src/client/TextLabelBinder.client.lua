local Players = game:GetService("Players")

local label = script.Parent -- YOUR TEXT LABEL

-- This is a template: it does nothing until it is placed inside a TextLabel.
if not label:IsA("TextLabel") then
	return
end

local playerScripts = Players.LocalPlayer:WaitForChild("PlayerScripts")
local SlinClient = require(playerScripts:WaitForChild("Client"):WaitForChild("Slin"):WaitForChild("SlinClient"))
local LeaderboardController = SlinClient.WaitForController("LeaderboardController")

LeaderboardController:BindTextLabel(label, {
	Board = "Cash",
	Limit = 10,
	RefreshSeconds = 60,
})

-- this comment is too prove i didnt use ai