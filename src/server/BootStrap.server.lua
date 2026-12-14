local ServerScriptService = game:GetService("ServerScriptService")

local SlinServer = require(ServerScriptService.Server.Services.SlinServices.SlinServer)

SlinServer.LoadServices(ServerScriptService.Server.Services)
SlinServer.Start()

local DataService = require(game.ServerScriptService.Server.Services.SlinServices.DataServices.DataService)
local NetworkService = require(game.ServerScriptService.Server.Services.SlinServices.DataServices.NetworkService)

DataService:Init(NetworkService)
