-- GameServer (Script in ServerScriptService)
-- Starts Blade Clash: builds the map, makes the remotes, forces R6 and wires every module.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Admin = require(script:WaitForChild("Admin"))
local Data = require(script:WaitForChild("Data"))
local Passes = require(script:WaitForChild("Passes"))
local Map = require(script:WaitForChild("Map"))
local Swords = require(script:WaitForChild("Swords"))
local Modes = require(script:WaitForChild("Modes"))
local AdminCommands = require(script:WaitForChild("AdminCommands"))

Players.CharacterAutoLoads = false
Players.RespawnTime = Config.RespawnTime

-- Remotes ---------------------------------------------------------------------
local old = ReplicatedStorage:FindFirstChild("Remotes")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "Remotes"
local R = {}
for _, name in ipairs({ "ChooseMode", "Lobby", "Buy", "Equip", "SetKillFx", "Lunge", "Admin", "Notify", "Big", "Feed", "Hit", "Coins" }) do
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = folder
	R[name] = e
end
folder.Parent = ReplicatedStorage

-- World --------------------------------------------------------------------------
Map.build(Config.Duels.Arenas)
Modes.init(R)
Swords.canDamage = Modes.canDamage
Swords.onHit = function(attacker, _victim, damage, position)
	R.Hit:FireClient(attacker, damage, position)
end

-- Forced R6: every player spawns as an R6 body wearing their own avatar look.
-- (Also set Game Settings > Avatar > Avatar Type to R6 if you open this in Studio.)
do
	local existing = StarterPlayer:FindFirstChild("StarterCharacter")
	if existing then
		existing:Destroy()
	end
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)
	end)
	if ok and rig then
		rig.Name = "StarterCharacter"
		rig.Parent = StarterPlayer
	else
		warn("[GameServer] Couldn't build the R6 StarterCharacter:", rig)
	end
end

-- Spam guard for remotes -----------------------------------------------------------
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

R.ChooseMode.OnServerEvent:Connect(function(player, mode)
	if allowed(player, "mode", 1) then
		Modes.choose(player, mode)
	end
end)

R.Lobby.OnServerEvent:Connect(function(player)
	if allowed(player, "lobby", 1) then
		Modes.toLobby(player)
	end
end)

R.Lunge.OnServerEvent:Connect(function(player)
	if allowed(player, "lunge", 0.2) then
		Swords.lunge(player)
	end
end)

R.Buy.OnServerEvent:Connect(function(player, id)
	if not allowed(player, "shop", 0.3) or type(id) ~= "string" then
		return
	end
	local sword = Config.getSword(id)
	if sword.Id ~= id or sword.Pass or Data.owns(player, id) then
		return
	end
	local d = Data.get(player)
	if not d then
		return
	end
	if d.Coins < sword.Price then
		R.Notify:FireClient(player, "Not enough coins", Color3.fromRGB(255, 90, 90))
		return
	end
	Data.addCoins(player, -sword.Price)
	Data.grant(player, id)
	Data.set(player, "Equipped", id)
	R.Notify:FireClient(player, "Bought " .. sword.Name .. "!", Color3.fromRGB(255, 210, 60))
	task.spawn(Data.save, player)
end)

R.Equip.OnServerEvent:Connect(function(player, id)
	if not allowed(player, "shop", 0.3) or type(id) ~= "string" then
		return
	end
	local sword = Config.getSword(id)
	if sword.Id ~= id then
		return
	end
	local canUse = if sword.Pass then Passes.has(player, sword.Pass) else Data.owns(player, id)
	if not canUse then
		return
	end
	Data.set(player, "Equipped", id)
	-- swap the sword right away if they're holding one
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and player:GetAttribute("Zone") ~= "Lobby" then
		for _, container in ipairs({ char, player:FindFirstChildOfClass("Backpack") }) do
			for _, t in ipairs(container and container:GetChildren() or {}) do
				if t:IsA("Tool") and t:GetAttribute("SwordId") then
					t:Destroy()
				end
			end
		end
		local tool = Swords.makeTool(sword)
		tool.Activated:Connect(function()
			Swords.activate(player, tool)
		end)
		tool.Parent = player:FindFirstChildOfClass("Backpack")
		hum:EquipTool(tool)
	end
	R.Notify:FireClient(player, "Equipped " .. sword.Name, Color3.new(1, 1, 1))
end)

R.SetKillFx.OnServerEvent:Connect(function(player, id)
	if type(id) ~= "string" then
		return
	end
	for _, fx in ipairs(Config.KillEffects) do
		if fx.Id == id and (id == "None" or Passes.has(player, "KillEffects")) then
			Data.set(player, "KillEffect", id)
		end
	end
end)

R.Admin.OnServerEvent:Connect(function(player, cmd, target, value)
	if allowed(player, "admin", 0.25) then
		AdminCommands.run(player, R, cmd, target, value)
	end
end)

-- Players ------------------------------------------------------------------------------
local function onPlayerAdded(player)
	Admin.isAdmin(player)
	Modes.onJoin(player)
	task.spawn(Passes.load, player)
	task.spawn(Data.load, player)

	player.CharacterAdded:Connect(function(character)
		-- put the player's own avatar look on the R6 body
		local hum = character:WaitForChild("Humanoid", 10)
		if hum and player.UserId > 0 then
			local ok, desc = pcall(function()
				return Players:GetHumanoidDescriptionFromUserId(player.UserId)
			end)
			if ok and desc and character.Parent then
				pcall(function()
					hum:ApplyDescription(desc)
				end)
			end
		end
		if not character.Parent then
			return
		end
		Passes.applyCharacter(player, character)
		Modes.onCharacter(player, character)
	end)
	Modes.spawn(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	Modes.onLeave(player)
	Data.release(player)
	last[player] = nil
end)
