-- Swords (ModuleScript under GameServer)
-- Builds the sword Tool and runs classic Roblox sword combat on the server:
-- click = slash (10), click twice fast = lunge (30, small hop, blade points forward).
-- Every sword fights the same; only the look and kill effect change.
-- Who can hurt whom is decided by Swords.canDamage (set by the Round module).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local AntiCheat = require(script.Parent:WaitForChild("AntiCheat"))
local SwordModel = require(ReplicatedStorage:WaitForChild("SwordModel"))

local Swords = {}

Swords.canDamage = function(_a: Player, _v: Player): boolean
	return false
end
Swords.onHit = nil :: ((attacker: Player, victim: Player, damage: number, position: Vector3) -> ())?

local SLASH_ANIM = "rbxassetid://129967390" -- Roblox's classic R6 sword slash
local LUNGE_ANIM = "rbxassetid://129967478" -- Roblox's classic R6 sword lunge
local SOUNDS = {
	Slash = "rbxasset://sounds/swordslash.wav",
	Lunge = "rbxasset://sounds/swordlunge.wav",
	Unsheath = "rbxasset://sounds/unsheath.wav",
}

local state = {}
local tracks = {}

function Swords.makeTool(def, level, uid)
	local tool = Instance.new("Tool")
	tool.TextureId = "rbxasset://Textures/Sword128.png"
	tool.Name = def.Name .. " (Lv " .. level .. ")"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = def.Rarity .. " · Level " .. level
	tool:SetAttribute("SwordId", def.Id)
	tool:SetAttribute("ItemId", uid)

	local handle, grip = SwordModel.build(def, 1)
	handle.Parent = tool
	tool.Grip = grip
	tool:SetAttribute("IdleGrip", grip)

	-- every sword hits with the exact classic sword hitbox (1 x 0.8 x 4, where the classic blade
	-- would be in your hand), so all swords have the same classic reach whatever the model looks like
	local hitbox = Instance.new("Part")
	hitbox.Name = "Hitbox"
	hitbox.Size = Vector3.new(1, 0.8, 4)
	hitbox:SetAttribute("ACSize", hitbox.Size)
	hitbox.Transparency = 1
	hitbox.CanCollide = false
	hitbox.CanTouch = false
	hitbox.Massless = true
	hitbox.CFrame = handle.CFrame * grip * SwordModel.CLASSIC_GRIP:Inverse()
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = hitbox
	w.Parent = hitbox
	hitbox.Parent = tool

	for name, id in pairs(SOUNDS) do
		local snd = Instance.new("Sound")
		snd.Name = name
		snd.SoundId = id
		snd.Volume = 0.7
		snd.Parent = handle
	end
	local holder = nil
	tool.Equipped:Connect(function()
		holder = tool.Parent
		local s = handle:FindFirstChild("Unsheath")
		if s then
			s:Play()
		end
	end)
	-- putting the sword away ends any swing pose straight away
	tool.Unequipped:Connect(function()
		local set = holder and tracks[holder]
		if set then
			for _, track in pairs(set) do
				track:Stop(0.05)
			end
		end
		holder = nil
	end)
	return tool
end

local function playAnim(character, kind)
	local hum = character:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	local set = tracks[character]
	if not set then
		set = {}
		for k, id in pairs({ Slash = SLASH_ANIM, Lunge = LUNGE_ANIM }) do
			local a = Instance.new("Animation")
			a.AnimationId = id
			local ok, track = pcall(function()
				return animator:LoadAnimation(a)
			end)
			if ok and track then
				track.Priority = Enum.AnimationPriority.Action
				set[k] = track
			end
		end
		tracks[character] = set
		character.Destroying:Connect(function()
			tracks[character] = nil
		end)
	end
	local track = set[kind]
	if track then
		track.Looped = false
		track:Play(0.05)
		-- never let the swing pose hang around after the swing is over
		local length = if kind == "Lunge" then Config.Combat.LungeTime else Config.Combat.SlashTime
		task.delay(length + 0.1, function()
			if track.IsPlaying then
				track:Stop(0.1)
			end
		end)
	end
end

local function getState(player)
	local s = state[player]
	if not s then
		s = { lastClick = 0, lastSlash = 0, lastLunge = 0 }
		state[player] = s
	end
	return s
end

local function equippedTool(player)
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("SwordId") then
		return tool
	end
	return nil
end

local function startAttack(player, tool, kind)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	local s = getState(player)
	local now = os.clock()
	s.attack = {
		tool = tool,
		kind = kind,
		damage = if kind == "Lunge" then Config.Combat.Lunge else Config.Combat.Slash,
		untilT = now + (if kind == "Lunge" then Config.Combat.LungeTime else Config.Combat.SlashTime),
		hit = {},
	}
	playAnim(char, kind)
	local handle = tool:FindFirstChild("Handle")
	local snd = handle and handle:FindFirstChild(kind)
	if snd then
		snd:Play()
	end
	if kind == "Lunge" then
		s.lastLunge = now
		local idle = tool:GetAttribute("IdleGrip") or tool.Grip
		tool.Grip = idle * SwordModel.LUNGE_TURN
		task.delay(Config.Combat.LungeTime, function()
			if tool.Parent then
				tool.Grip = idle
			end
		end)
	else
		s.lastSlash = now
	end
end

function Swords.activate(player, tool)
	if equippedTool(player) ~= tool then
		return
	end
	local s = getState(player)
	local now = os.clock()
	if s.attack and s.attack.kind == "Lunge" and now < s.attack.untilT then
		return
	end
	if now - s.lastClick < Config.Combat.LungeWindow and now - s.lastLunge >= Config.Combat.LungeCooldown then
		startAttack(player, tool, "Lunge")
	elseif now - s.lastSlash >= Config.Combat.SlashCooldown then
		startAttack(player, tool, "Slash")
	end
	s.lastClick = now
end

function Swords.lunge(player)
	local tool = equippedTool(player)
	if not tool then
		return
	end
	local s = getState(player)
	local now = os.clock()
	if now - s.lastLunge >= Config.Combat.LungeCooldown and not (s.attack and s.attack.kind == "Lunge" and now < s.attack.untilT) then
		startAttack(player, tool, "Lunge")
	end
end

function Swords.damage(attacker, victimHum, amount, swordId)
	if victimHum.Health <= 0 then
		return
	end
	local victimChar = victimHum.Parent
	if victimChar:FindFirstChildOfClass("ForceField") or victimHum:GetAttribute("God") then
		return
	end
	-- some swords hit harder (e.g. ENVY does double damage)
	local def = swordId and Config.Swords[swordId]
	if def and def.DamageMult then
		amount *= def.DamageMult
	end
	victimHum:SetAttribute("LastHitBy", attacker.UserId)
	victimHum:SetAttribute("LastHitSword", swordId)
	victimHum:SetAttribute("LastHitTime", os.clock())
	victimHum:TakeDamage(amount)
	local root = victimChar:FindFirstChild("HumanoidRootPart")
	local victim = Players:GetPlayerFromCharacter(victimChar)
	if Swords.onHit and victim and root then
		Swords.onHit(attacker, victim, amount, root.Position)
	end
end

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude

local idleHits = {} -- [attacker][humanoid] = last time (classic touch damage when not swinging)

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		local box = tool and tool:GetAttribute("SwordId") and (tool:FindFirstChild("Hitbox") or tool:FindFirstChild("Handle"))
		if box and not AntiCheat.checkSword(player, tool) then
			box = nil
		end
		if box then
			local s = state[player]
			local a = s and s.attack
			if a and (now > a.untilT or a.tool ~= tool) then
				s.attack = nil
				a = nil
			end
			overlap.FilterDescendantsInstances = { char }
			for _, p in ipairs(workspace:GetPartsInPart(box, overlap)) do
				local model = p:FindFirstAncestorOfClass("Model")
				local hum = model and model:FindFirstChildOfClass("Humanoid")
				-- like the classic LinkedSword in Sword Fights on the Heights: every body part the
				-- blade touches takes the damage (torso + arm + leg in one slash = 3 hits)
				if hum and hum.Health > 0 and p.Parent == model then
					local victim = Players:GetPlayerFromCharacter(model)
					local dummy = not victim and model:GetAttribute("ShowcaseDummy") -- showcase NPCs
					if ((victim and victim ~= player and Swords.canDamage(player, victim)) or dummy) and AntiCheat.checkReach(player, p) then
						if a then
							if not a.hit[p] then
								a.hit[p] = true
								Swords.damage(player, hum, a.damage, tool:GetAttribute("SwordId"))
							end
						else
							idleHits[player] = idleHits[player] or {}
							local last = idleHits[player][p] or 0
							if now - last > 0.4 then
								idleHits[player][p] = now
								Swords.damage(player, hum, Config.Combat.Idle, tool:GetAttribute("SwordId"))
							end
						end
					end
				end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(p)
	state[p] = nil
	idleHits[p] = nil
end)

return Swords
