-- GameServer (Script in ServerScriptService)
-- Starts Vengeance: builds the lobby, makes the remotes, forces R6 and wires every module.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Admin = require(script:WaitForChild("Admin"))
local Data = require(script:WaitForChild("Data"))
local Passes = require(script:WaitForChild("Passes"))
local Lobby = require(script:WaitForChild("Lobby"))
local Swords = require(script:WaitForChild("Swords"))
local Round = require(script:WaitForChild("Round"))
local Crates = require(script:WaitForChild("Crates"))
local Trading = require(script:WaitForChild("Trading"))
local Leaderboards = require(script:WaitForChild("Leaderboards"))
local AdminCommands = require(script:WaitForChild("AdminCommands"))
local GearLoader = require(script:WaitForChild("GearLoader"))

Players.CharacterAutoLoads = false
Players.RespawnTime = Config.RespawnTime

-- Remotes ----------------------------------------------------------------------------
local old = ReplicatedStorage:FindFirstChild("Remotes")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "Remotes"
local R = {}
for _, name in ipairs({ "Vote", "Equip", "Lunge", "Admin", "TradeRequest", "TradeRespond", "TradeAction", "Notify", "Big", "Feed", "Hit", "Coins", "CoinPickup", "Announce", "TradeIncoming", "TradeUpdate", "CrateResult" }) do
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = folder
	R[name] = e
end
for _, name in ipairs({ "OpenCrate", "GetProfile" }) do
	local f = Instance.new("RemoteFunction")
	f.Name = name
	f.Parent = folder
	R[name] = f
end
folder.Parent = ReplicatedStorage

-- World ---------------------------------------------------------------------------------
Round.init(R)
local lobbyOk, lobbyErr = pcall(Lobby.build)
if not lobbyOk then
	warn("[GameServer] Lobby.build failed: " .. tostring(lobbyErr))
end
-- load the real Roblox sword models, then swap them onto the crate displays
task.spawn(function()
	GearLoader.load(15)
	Lobby.refreshDisplays()
end)
Trading.init(R)
Leaderboards.start()
Swords.onHit = function(attacker, _victim, damage, position)
	R.Hit:FireClient(attacker, damage, position)
end

-- Forced R6: every player spawns as an R6 body wearing their own avatar look.
do
	local existing = StarterPlayer:FindFirstChild("StarterCharacter")
	if existing then
		existing:Destroy()
	end
	local ok, rig = pcall(function()
		-- classic default colours so nobody is ever a black body while their look loads
		local d = Instance.new("HumanoidDescription")
		d.HeadColor = Color3.fromRGB(245, 205, 48)
		d.LeftArmColor = Color3.fromRGB(245, 205, 48)
		d.RightArmColor = Color3.fromRGB(245, 205, 48)
		d.TorsoColor = Color3.fromRGB(13, 105, 172)
		d.LeftLegColor = Color3.fromRGB(164, 189, 71)
		d.RightLegColor = Color3.fromRGB(164, 189, 71)
		return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R6)
	end)
	if ok and rig then
		rig.Name = "StarterCharacter"
		rig.Parent = StarterPlayer
	else
		warn("[GameServer] Couldn't build the R6 StarterCharacter:", rig)
	end
end

-- Spam guard ---------------------------------------------------------------------------------
local looks = {} -- [Player] = HumanoidDescription
local last = {}
local function allowed(player, key, gap)
	last[player] = last[player] or {}
	local now = os.clock()
	if last[player][key] and now - last[player][key] < gap then
		return false
	end
	last[player][key] = now
	return true
end

R.Vote.OnServerEvent:Connect(function(player, kind, id)
	if allowed(player, "vote", 0.2) then
		Round.vote(player, kind, id)
	end
end)

R.Lunge.OnServerEvent:Connect(function(player)
	if allowed(player, "lunge", 0.2) then
		Swords.lunge(player)
	end
end)

R.Equip.OnServerEvent:Connect(function(player, uid)
	if not allowed(player, "equip", 0.3) or type(uid) ~= "string" then
		return
	end
	if Data.equip(player, uid) then
		local item = Data.item(player, uid)
		local def = Config.getSword(item.s)
		R.Notify:FireClient(player, "Equipped " .. def.Name, Config.Rarities[def.Rarity].Color)
		-- swap the sword in your hand right away if you're in a round
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local holding = false
		for _, container in ipairs({ char, player:FindFirstChildOfClass("Backpack") }) do
			for _, t in ipairs(container and container:GetChildren() or {}) do
				if t:IsA("Tool") and t:GetAttribute("SwordId") then
					holding = true
				end
			end
		end
		if hum and hum.Health > 0 and holding then
			for _, container in ipairs({ char, player:FindFirstChildOfClass("Backpack") }) do
				for _, t in ipairs(container and container:GetChildren() or {}) do
					if t:IsA("Tool") and t:GetAttribute("SwordId") then
						t:Destroy()
					end
				end
			end
			local tool = Swords.makeTool(def, Config.levelFromXp(item.x), uid)
			tool.Activated:Connect(function()
				Swords.activate(player, tool)
			end)
			tool.Parent = player:FindFirstChildOfClass("Backpack")
			hum:EquipTool(tool)
		end
	end
end)

R.OpenCrate.OnServerInvoke = function(player, crateId)
	return Crates.open(player, crateId)
end
Crates.init(R)

R.GetProfile.OnServerInvoke = function(_player, target)
	if typeof(target) ~= "Instance" or not target:IsA("Player") then
		return nil
	end
	local d = Data.get(target)
	if not d then
		return nil
	end
	local items = {}
	for uid, it in pairs(d.Items) do
		table.insert(items, { u = uid, s = it.s, x = it.x, l = it.l })
	end
	return { Name = target.Name, Kills = d.Kills, Wins = d.Wins, Time = d.Time, Equipped = d.Equipped, Items = items }
end

R.TradeRequest.OnServerEvent:Connect(function(player, target)
	if allowed(player, "treq", 2) then
		Trading.request(player, target)
	end
end)
R.TradeRespond.OnServerEvent:Connect(function(player, from, accept)
	Trading.respond(player, from, accept == true)
end)
R.TradeAction.OnServerEvent:Connect(function(player, action, uid)
	if allowed(player, "tact", 0.15) then
		Trading.action(player, action, uid)
	end
end)

R.Admin.OnServerEvent:Connect(function(player, cmd, target, value)
	if allowed(player, "admin", 0.25) then
		AdminCommands.run(player, R, cmd, target, value)
	end
end)

-- Players -----------------------------------------------------------------------------------------
local function onPlayerAdded(player)
	Admin.isAdmin(player)
	player:SetAttribute("InRound", false)
	player:SetAttribute("Alive", false)
	task.spawn(Passes.load, player)
	task.spawn(function()
		Data.load(player)
		if player.Parent and Admin.isAdmin(player) then
			Data.grantAll(player) -- admins (abitenvy and the owner) get every sword
		end
	end)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") then
			Trading.cancelFor(player, "Trade cancelled (a round started)")
		end
	end)
	-- fetch the avatar look once (asking Roblox on every respawn is slow and held up teleports)
	task.spawn(function()
		if player.UserId > 0 then
			local ok, desc = pcall(function()
				return Players:GetHumanoidDescriptionFromUserId(player.UserId)
			end)
			if ok and desc then
				looks[player] = desc
				Round.looks[player] = desc
				local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if hum and not player.Character:GetAttribute("LookApplied") then
					player.Character:SetAttribute("LookApplied", true)
					pcall(function()
						hum:ApplyDescription(desc)
					end)
				end
			end
		end
	end)
	player.CharacterAdded:Connect(function(character)
		-- place the player first (lobby or map), then dress them in the background
		task.spawn(function()
			local hum = character:WaitForChild("Humanoid", 10)
			local desc = looks[player]
			if hum and desc and character.Parent and not character:GetAttribute("FromAvatar") then
				character:SetAttribute("LookApplied", true)
				pcall(function()
					hum:ApplyDescription(desc)
				end)
			end
		end)
		task.spawn(Passes.applyCharacter, player, character)
		Round.onCharacter(player, character)
	end)
	Round.spawn(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	Round.onLeave(player)
	Data.release(player)
	last[player] = nil
	looks[player] = nil
	Round.looks[player] = nil
end)
