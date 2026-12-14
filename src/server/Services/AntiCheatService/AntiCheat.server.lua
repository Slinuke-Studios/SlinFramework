local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent:WaitForChild("ACConfig"))
local Checks = Config.Checks
local states = {}
local permExempt = {}
local hooked = setmetatable({}, { __mode = "k" })
local flagEvent = Instance.new("RemoteEvent")
flagEvent.Name = "ACFlagEvent"
flagEvent.Parent = ReplicatedStorage
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true
local SKIP_STATES = {
	[Enum.HumanoidStateType.FallingDown] = true,
	[Enum.HumanoidStateType.Ragdoll] = true,
	[Enum.HumanoidStateType.PlatformStanding] = true,
	[Enum.HumanoidStateType.Physics] = true,
	[Enum.HumanoidStateType.Dead] = true,
}

local function newState()
	return {
		lastPos = nil,
		lastTime = os.clock(),
		graceUntil = os.clock() + Config.SpawnGrace,
		exemptUntil = 0,
		score = 0,
		lastFlag = {},
		history = {},
		hoverTime = 0,
		spinTime = 0,
		groundY = nil,
	}
end

local function resetMovement(st)
	table.clear(st.history)
	st.hoverTime = 0
	st.groundY = nil
end

local function resetAll(st)
	resetMovement(st)
	st.spinTime = 0
end

local function isExempt(player, st)
	return permExempt[player] == true
		or os.clock() < st.exemptUntil
		or player:GetAttribute("AntiCheatExempt") == true
end

local function computeExempt(player)
	if Config.IgnoreExemptInStudio and RunService:IsStudio() then
		return false
	end
	local E = Config.Exempt
	if table.find(E.UserIds, player.UserId) then
		return true
	end
	if E.PlaceOwner then
		if game.CreatorType == Enum.CreatorType.User then
			if game.CreatorId == player.UserId then
				return true
			end
		else
			local ok, rank = pcall(function()
				return player:GetRankInGroup(game.CreatorId)
			end)
			if ok and rank >= 255 then
				return true
			end
		end
	end
	for _, g in E.Groups do
		local ok, rank = pcall(function()
			return player:GetRankInGroup(g.GroupId)
		end)
		if ok and rank >= g.MinRank then
			return true
		end
	end
	return false
end

local function canView(player)
	return RunService:IsStudio() or table.find(Config.Viewers, player.UserId) ~= nil
end

local function broadcast(msg)
	if Config.PrintFlags then
		print("[AntiCheat] " .. msg)
	end
	for _, viewer in Players:GetPlayers() do
		if canView(viewer) then
			flagEvent:FireClient(viewer, msg)
		end
	end
end

local function flag(player, check, weight, details)
	local st = states[player]
	if not st or isExempt(player, st) then
		return
	end
	local now = os.clock()
	local last = st.lastFlag[check]
	if last and now - last < Config.FlagCooldown then
		return
	end
	st.lastFlag[check] = now
	st.score += weight
	broadcast(string.format(
		"%s | %s +%g (score %.1f/%g) | %s",
		player.Name, check, weight, st.score, Config.StrikeLimit, details or ""
		))
	if st.score >= Config.StrikeLimit then
		if Config.Mode == "Kick" then
			player:Kick(Config.KickMessage)
		else
			broadcast(player.Name .. " | WOULD BE KICKED (LogOnly mode)")
			st.score = 0
		end
	end
end

local function step(player, st, now)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root) or hum.Health <= 0 then
		st.lastPos = nil
		resetAll(st)
		return
	end
	local pos = root.Position
	local lastPos, lastTime = st.lastPos, st.lastTime
	st.lastPos, st.lastTime = pos, now
	local tickDt = math.max(now - lastTime, 0.01)
	if now < st.graceUntil or isExempt(player, st) then
		resetAll(st)
		return
	end
	if Checks.Health.Enabled and hum.Health > hum.MaxHealth * 1.01 then
		flag(player, "Health", Checks.Health.Weight,
			string.format("health %.0f > max %.0f", hum.Health, hum.MaxHealth))
	end
	local fg = Checks.Fling
	if fg.Enabled then
		if root.AssemblyAngularVelocity.Magnitude > fg.MaxSpin then
			st.spinTime += tickDt
		else
			st.spinTime = 0
		end
		if st.spinTime > fg.SustainedTime then
			flag(player, "Fling", fg.Weight,
				string.format("spinning %.0f rad/s for %.1fs", root.AssemblyAngularVelocity.Magnitude, st.spinTime))
			st.spinTime = 0
		end
	end
	local state = hum:GetState()
	if not lastPos or SKIP_STATES[state] or (Config.ExemptWhileSeated and hum.SeatPart ~= nil) then
		resetMovement(st)
		return
	end
	local delta = pos - lastPos
	local horiz = Vector3.new(delta.X, 0, delta.Z)
	local scale = math.max(1, tickDt / Config.CheckInterval)
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	local tp = Checks.Teleport
	if tp.Enabled and (horiz.Magnitude > tp.Distance * scale or delta.Y > tp.Distance * scale) then
		flag(player, "Teleport", tp.Weight,
			string.format("moved %.0f studs in %.2fs", delta.Magnitude, tickDt))
		st.graceUntil = now + Config.TeleportGrace
		resetMovement(st)
		return
	end
	local nc = Checks.Noclip
	if nc.Enabled and delta.Magnitude > 0.5 then
		rayParams.CollisionGroup = root.CollisionGroup
		local hit = workspace:Raycast(lastPos, delta, rayParams)
		if hit and hit.Normal.Y < nc.MaxNormalY then
			flag(player, "Noclip", nc.Weight, "passed through " .. hit.Instance:GetFullName())
		end
	end
	local sp = Checks.Speed
	if sp.Enabled then
		if grounded then
			table.insert(st.history, { t = now, p = pos })
			while #st.history > 0 and now - st.history[1].t > sp.Window do
				table.remove(st.history, 1)
			end
			local first = st.history[1]
			if #st.history >= 3 and now - first.t >= sp.Window * 0.6 then
				local d = Vector3.new(pos.X - first.p.X, 0, pos.Z - first.p.Z).Magnitude
				local speed = d / (now - first.t)
				local allowed = math.max(hum.WalkSpeed * sp.Threshold, sp.BaseAllowed)
				if speed > allowed then
					flag(player, "Speed", sp.Weight,
						string.format("%.1f studs/s (allowed %.1f)", speed, allowed))
					table.clear(st.history)
				end
			end
		else
			table.clear(st.history)
		end
	end
	local swimmingOrClimbing = state == Enum.HumanoidStateType.Swimming
		or state == Enum.HumanoidStateType.Climbing
	local fl = Checks.Fly
	if fl.Enabled then
		if not grounded and not swimmingOrClimbing then
			local vy = delta.Y / tickDt
			if vy > -fl.FallSpeed then
				st.hoverTime += tickDt
			else
				st.hoverTime = 0
			end
			if st.hoverTime > fl.MaxHoverTime then
				flag(player, "Fly", fl.Weight,
					string.format("airborne without falling for %.1fs", st.hoverTime))
				st.hoverTime = 0
			end
		else
			st.hoverTime = 0
		end
	end
	local jp = Checks.Jump
	if jp.Enabled then
		if grounded or swimmingOrClimbing then
			st.groundY = pos.Y
		elseif st.groundY then
			local base
			if hum.UseJumpPower then
				base = (hum.JumpPower ^ 2) / (2 * workspace.Gravity)
			else
				base = hum.JumpHeight
			end
			local allowed = base * jp.Tolerance + jp.Margin
			local height = pos.Y - st.groundY
			if height > allowed then
				rayParams.CollisionGroup = root.CollisionGroup
				local down = workspace:Raycast(pos, Vector3.new(0, -(allowed + 6), 0), rayParams)
				if down and (pos.Y - down.Position.Y - 3) <= allowed then
					st.groundY = down.Position.Y + 3
				else
					flag(player, "Jump", jp.Weight,
						string.format("%.1f studs above ground (allowed %.1f)", height, allowed))
					st.groundY = pos.Y
				end
			end
		end
	end
end

task.spawn(function()
	local lastTick = os.clock()
	while true do
		task.wait(Config.CheckInterval)
		local now = os.clock()
		local dt = now - lastTick
		lastTick = now
		local chars = {}
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(chars, p.Character)
			end
		end
		rayParams.FilterDescendantsInstances = chars
		for player, st in pairs(states) do
			st.score = math.max(0, st.score - Config.ScoreDecayPerSecond * dt)
			local ok, err = pcall(step, player, st, now)
			if not ok then
				warn("[AntiCheat] step error: " .. tostring(err))
			end
		end
	end
end)

local function hookTool(player, tool)
	if not tool:IsA("Tool") or hooked[tool] then
		return
	end
	hooked[tool] = true
	local stamps = {}
	tool.Activated:Connect(function()
		local cfg = Checks.ToolRate
		if not cfg.Enabled then
			return
		end
		local now = os.clock()
		table.insert(stamps, now)
		while stamps[1] and now - stamps[1] > 1 do
			table.remove(stamps, 1)
		end
		if #stamps > cfg.MaxPerSecond then
			flag(player, "ToolRate", cfg.Weight,
				string.format("%s activated %d times in 1s", tool.Name, #stamps))
			table.clear(stamps)
		end
	end)
end

local function hookContainer(player, container)
	for _, child in container:GetChildren() do
		hookTool(player, child)
	end
	container.ChildAdded:Connect(function(child)
		hookTool(player, child)
	end)
end

local function onCharacter(player, char)
	local st = states[player]
	if not st then
		return
	end
	st.graceUntil = os.clock() + Config.SpawnGrace
	st.lastPos = nil
	resetAll(st)
	hookContainer(player, char)
	task.spawn(function()
		local backpack = player:WaitForChild("Backpack", 10)
		if backpack then
			hookContainer(player, backpack)
		end
	end)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum.Seated:Connect(function(active)
			if not active and states[player] then
				states[player].graceUntil = os.clock() + Config.SeatExitGrace
			end
		end)
	end
end

local function onPlayer(player)
	states[player] = newState()
	task.spawn(function()
		permExempt[player] = computeExempt(player)
		print("[AntiCheat] running | " .. player.Name .. " exempt = " .. tostring(permExempt[player]))
	end)
	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	onPlayer(p)
end

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
	permExempt[player] = nil
end)

for _, name in Config.Honeypots do
	if ReplicatedStorage:FindFirstChild(name) then
		warn("[AntiCheat] Honeypot name already in use, skipped: " .. name)
	else
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = ReplicatedStorage
		remote.OnServerEvent:Connect(function(player)
			flag(player, "Honeypot", Config.HoneypotWeight, "fired fake remote '" .. name .. "'")
		end)
	end
end

_G.AntiCheat = {
	Exempt = function(player, seconds)
		local st = states[player]
		if st then
			st.exemptUntil = os.clock() + (seconds or 3)
		end
	end,
	Flag = function(player, check, weight, details)
		flag(player, check, weight or 1, details)
	end,
}
