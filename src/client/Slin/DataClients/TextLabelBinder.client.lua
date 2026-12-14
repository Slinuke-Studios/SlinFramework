local SlinClient = require(script.Parent.Parent.SlinClient)
local LeaderboardController = SlinClient.WaitForController("LeaderboardController")

local label = script.Parent -- YOUR TEXT LABEL

LeaderboardController:BindTextLabel(label, {
	Board = "Cash",
	Limit = 10,
	RefreshSeconds = 60,
})