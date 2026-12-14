local clientRoot = script.Parent.Parent



local SlinClient = require(clientRoot.SlinClient)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

SlinClient.LoadControllers(clientRoot.Parent.Controllers)
require(ReplicatedStorage.Shared.UI.LaptopUIController)
SlinClient.Start()

SlinClient.LoadControllers(clientRoot.Parent.Controllers)
SlinClient.Start()
