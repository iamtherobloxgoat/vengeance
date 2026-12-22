-- Showcase (ModuleScript under GameServer)
-- Admin panel "Showcase" button, for recording videos. Loads the Castle map, takes the admin there
-- with ENVY in hand, and spawns 8 players as NPCs wearing their real Roblox avatars, walking around
-- the admin like a match. Killing them plays ENVY's kill effect and shows in the kill feed.
-- Press the button again to clear everything and go back to the lobby.
-- No rounds start while a showcase is running.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Maps = require(script.Parent:WaitForChild("Maps"))
local Swords = require(script.Parent:WaitForChild("Swords"))
local KillFx = require(script.Parent:WaitForChild("KillFx"))
local AntiCheat = require(script.Parent:WaitForChild("AntiCheat"))

local Showcase = {}

Showcase.Users = { "economy", "scammiing", "1w9ie", "ja4ckw", "manipuIatiion", "scamming", "Valouryouth2018", "Hazdemox" }
Showcase.Map = "Castle"
Showcase.Sword = "Envy"

local active = nil -- { admin, npcs = {}, tool }

function Showcase.isActive()
	return active ~= nil
end

local function look(name)
	local ok, desc = pcall(function()
		local id = Players:GetUserIdFromNameAsync(name)
		return Players:GetHumanoidDescriptionFromUserId(id)
	end)
	if ok and desc then
		return desc
	end
	warn("[Showcase] couldn't load the avatar for " .. name .. ": " .. tostring(desc))
	return Instance.new("HumanoidDescription")
end

local function spawnNpc(name, cf, admin, R)
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(look(name), Enum.HumanoidRigType.R6)
	end)
	if not ok or not rig then
		warn("[Showcase] couldn't build " .. name .. ": " .. tostring(rig))
		return nil
	end
	rig.Name = name
	rig:SetAttribute("ShowcaseDummy", true)
	local hum = rig:FindFirstChildOfClass("Humanoid")
	hum.DisplayName = name
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.NameDisplayDistance = 80
	hum.MaxHealth = Config.PlayerHealth or 100
	hum.Health = hum.MaxHealth
	hum.WalkSpeed = Config.WalkSpeed
	rig:PivotTo(cf)
	rig.Parent = workspace
	local def = Config.getSword(Showcase.Sword)
	hum.Died:Connect(function()
		pcall(KillFx.play, def, rig, admin)
		R.Feed:FireAllClients(admin.Name, name, def.Name, def.Rarity)
		task.delay(6, function()
			if rig.Parent then
				rig:Destroy()
			end
		end)
	end)
	-- wander around near the admin like players in a match
	task.spawn(function()
		while rig.Parent and hum.Health > 0 and active do
			local r = admin.Character and admin.Character:FindFirstChild("HumanoidRootPart")
			local centre = if r then r.Position else cf.Position
			local a = math.random() * math.pi * 2
			local dist = 6 + math.random() * 22
			hum:MoveTo(centre + Vector3.new(math.cos(a) * dist, 0, math.sin(a) * dist))
			if math.random() < 0.25 then
				hum.Jump = true
			end
			task.wait(1.2 + math.random() * 2)
		end
	end)
	return rig
end

function Showcase.stop()
	if not active then
		return
	end
	local a = active
	active = nil
	workspace:SetAttribute("Showcase", nil)
	for _, npc in ipairs(a.npcs) do
		if npc.Parent then
			npc:Destroy()
		end
	end
	if a.tool and a.tool.Parent then
		a.tool:Destroy()
	end
	Maps.clear()
	Maps.resetLighting()
	if a.admin.Parent then
		a.admin:LoadCharacter() -- back to the lobby
	end
end

function Showcase.toggle(admin, R, Round, reply)
	if active then
		Showcase.stop()
		reply("Showcase ended")
		return
	end
	if Round.phase() ~= "Waiting" then
		reply("End the round first, then press Showcase")
		return
	end
	local char = admin.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		reply("Wait until you've spawned")
		return
	end
	active = { admin = admin, npcs = {} }
	workspace:SetAttribute("Showcase", true)
	reply("Loading the showcase…")

	local info = Maps.build(Showcase.Map)
	local centre = info.center + Vector3.new(0, 3.5, 0)
	-- you, at the middle of the castle courtyard
	AntiCheat.exempt(admin, 4)
	char:PivotTo(CFrame.lookAt(centre + Vector3.new(0, 0, 26), centre))
	-- ENVY in hand
	local def = Config.getSword(Showcase.Sword)
	local tool = Swords.makeTool(def, 10, "showcase")
	tool.Activated:Connect(function()
		Swords.activate(admin, tool)
	end)
	for _, t in ipairs(char:GetChildren()) do
		if t:IsA("Tool") then
			t.Parent = admin:FindFirstChildOfClass("Backpack")
		end
	end
	tool.Parent = admin:FindFirstChildOfClass("Backpack")
	hum:EquipTool(tool)
	active.tool = tool

	-- the 8 players, in a loose ring in front of you
	for i, name in ipairs(Showcase.Users) do
		task.spawn(function()
			local a = (i / #Showcase.Users) * math.pi * 2
			local at = centre + Vector3.new(math.cos(a) * 16, 0, math.sin(a) * 16 - 6)
			local npc = spawnNpc(name, CFrame.lookAt(at, centre), admin, R)
			if npc and active then
				table.insert(active.npcs, npc)
			elseif npc then
				npc:Destroy()
			end
		end)
	end
end

Players.PlayerRemoving:Connect(function(p)
	if active and active.admin == p then
		Showcase.stop()
	end
end)

return Showcase
