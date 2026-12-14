local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local MAX_LINES = 8
local TOGGLE_KEY = Enum.KeyCode.L

local event = ReplicatedStorage:WaitForChild("ACFlagEvent")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local gui, frame

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "AntiCheatLog"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100

	frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 520, 0, 190)
	frame.Position = UDim2.new(0, 10, 1, -200)
	frame.BackgroundColor3 = Color3.new(0, 0, 0)
	frame.BackgroundTransparency = 0.35
	frame.BorderSizePixel = 0
	frame.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, 0, 0, 20)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.Code
	header.TextSize = 14
	header.TextColor3 = Color3.fromRGB(120, 200, 255)
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Text = " AntiCheat flag log  (L = hide/show)"
	header.LayoutOrder = 0
	header.Parent = frame

	gui.Parent = playerGui
end

local order = 0

event.OnClientEvent:Connect(function(msg)
	if not gui then
		build()
	end

	order += 1

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 20)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Code
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd

	label.TextColor3 = if string.find(msg, "WOULD BE KICKED", 1, true)
		then Color3.fromRGB(255, 80, 80)
		else Color3.fromRGB(255, 220, 90)

	label.Text = " " .. msg
	label.LayoutOrder = order
	label.Parent = frame

	local lines = {}

	for _, child in frame:GetChildren() do
		if child:IsA("TextLabel") and child.LayoutOrder > 0 then
			table.insert(lines, child)
		end
	end

	table.sort(lines, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)

	while #lines > MAX_LINES do
		table.remove(lines, 1):Destroy()
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not gui then
		return
	end

	if input.KeyCode == TOGGLE_KEY then
		gui.Enabled = not gui.Enabled
	end
end)