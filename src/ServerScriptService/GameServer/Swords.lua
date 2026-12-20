-- Swords (ModuleScript under GameServer)
-- Builds each sword as a Tool out of parts and runs classic Roblox sword combat on the server:
-- click = slash, click twice fast = lunge (small hop, the blade points forward, big damage).
-- Who can hurt whom is decided by Swords.canDamage, which GameServer sets (zones, teams, duels).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))

local Swords = {}

Swords.canDamage = function(_attacker: Player, _victim: Player): boolean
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

local state = {} -- [Player] = { lastClick, lastSlash, lastLunge, attack = {tool, kind, damage, untilT, hit} }
local tracks = {} -- [Model] = { Slash = AnimationTrack, Lunge = AnimationTrack }

local function gripCFrames(handleLength)
	local gz = -handleLength / 2 + 0.5
	local idle = CFrame.new(0, 0, gz, 0, 0, 1, 1, 0, 0, 0, 1, 0)
	local out = CFrame.new(0, 0, gz, 0, -1, 0, -1, 0, 0, 0, 0, -1)
	return idle, out
end

local function weldPart(handle, props)
	local p = Instance.new("Part")
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "Offset" then
			(p :: any)[k] = v
		end
	end
	p.CFrame = handle.CFrame * props.Offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = p
	w.Parent = p
	p.Parent = handle
	return p
end

function Swords.makeTool(sword)
	local L = sword.Length
	local H = L + 1.2
	local tool = Instance.new("Tool")
	tool.Name = sword.Name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = sword.Name
	tool:SetAttribute("SwordId", sword.Id)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1.5, 1.5, H)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.Massless = true
	handle.CFrame = CFrame.new()
	handle.Parent = tool

	local idle = gripCFrames(H)
	tool.Grip = idle

	local bladeZ = 0.6
	local blade = weldPart(handle, {
		Name = "Blade",
		Size = Vector3.new(0.55, 0.14, L),
		Offset = CFrame.new(0, 0, bladeZ),
		Color = sword.Blade,
		Material = sword.Material,
		Reflectance = if sword.Material == Enum.Material.Metal then 0.3 else 0,
	})
	weldPart(handle, {
		Name = "Tip",
		Size = Vector3.new(0.3, 0.12, 0.35),
		Offset = CFrame.new(0, 0, bladeZ + L / 2 + 0.17),
		Color = sword.Blade,
		Material = sword.Material,
	})
	weldPart(handle, {
		Name = "Guard",
		Size = Vector3.new(1.7, 0.3, 0.32),
		Offset = CFrame.new(0, 0, -H / 2 + 1.1),
		Color = sword.Guard,
		Material = Enum.Material.Metal,
	})
	weldPart(handle, {
		Name = "Grip",
		Size = Vector3.new(0.32, 0.32, 1),
		Offset = CFrame.new(0, 0, -H / 2 + 0.5),
		Color = Color3.fromRGB(60, 40, 25),
		Material = Enum.Material.Fabric,
	})
	weldPart(handle, {
		Name = "Pommel",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.45, 0.45, 0.45),
		Offset = CFrame.new(0, 0, -H / 2 - 0.05),
		Color = sword.Guard,
		Material = Enum.Material.Metal,
	})

	if sword.Sparkles then
		local s = Instance.new("Sparkles")
		s.SparkleColor = sword.Blade
		s.Parent = blade
	end
	if sword.Fire then
		local f = Instance.new("Fire")
		f.Size = 2
		f.Heat = 3
		f.Color = sword.Blade
		f.Parent = blade
	end
	if sword.Material == Enum.Material.Neon then
		local light = Instance.new("PointLight")
		light.Color = sword.Blade
		light.Range = 8
		light.Brightness = 1.2
		light.Parent = blade
	end
	-- swing trail (every sword gets a faint one, the Galaxy Blade a starry one)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0, -L / 2 + 0.3)
	a0.Parent = blade
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, 0, L / 2)
	a1.Parent = blade
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = if sword.Trail then 0.35 else 0.15
	trail.Color = ColorSequence.new(sword.Blade, if sword.Trail then sword.Guard else sword.Blade)
	trail.Transparency = NumberSequence.new(if sword.Trail then 0.1 else 0.55, 1)
	trail.LightEmission = 0.6
	trail.Parent = blade

	for name, id in pairs(SOUNDS) do
		local snd = Instance.new("Sound")
		snd.Name = name
		snd.SoundId = id
		snd.Volume = 0.7
		snd.Parent = handle
	end

	tool.Equipped:Connect(function()
		local s = handle:FindFirstChild("Unsheath")
		if s then
			s:Play()
		end
	end)
	return tool
end

local function playAnim(character, kind)
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local animator = hum:FindFirstChildOfClass("Animator")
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
	local t = set[kind]
	if t then
		t:Play(0.05)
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
	if not char then
		return nil
	end
	local tool = char:FindFirstChildOfClass("Tool")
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
	local sword = Config.getSword(tool:GetAttribute("SwordId"))
	local s = getState(player)
	local now = os.clock()
	s.attack = {
		tool = tool,
		kind = kind,
		sword = sword,
		damage = if kind == "Lunge" then sword.Lunge else sword.Slash,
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
		local idle, out = gripCFrames(handle.Size.Z)
		tool.Grip = out
		local root = char:FindFirstChild("HumanoidRootPart")
		local att = root and root:FindFirstChild("RootAttachment")
		if att then
			local lv = Instance.new("LinearVelocity")
			lv.Attachment0 = att
			lv.MaxForce = 30000
			lv.VectorVelocity = root.CFrame.LookVector * Config.Combat.LungeHop + Vector3.new(0, 9, 0)
			lv.Parent = root
			game:GetService("Debris"):AddItem(lv, 0.18)
		end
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
	local sword = Config.getSword(tool:GetAttribute("SwordId"))
	if s.attack and s.attack.kind == "Lunge" and now < s.attack.untilT then
		return
	end
	if now - s.lastClick < Config.Combat.LungeWindow and now - s.lastLunge >= Config.Combat.LungeCooldown then
		startAttack(player, tool, "Lunge")
	elseif now - s.lastSlash >= sword.Cooldown then
		startAttack(player, tool, "Slash")
	end
	s.lastClick = now
end

-- mobile LUNGE button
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

local function applyEffect(attacker, victimHum, sword, damage)
	local fx = sword.Effect
	if not fx then
		return
	end
	local e = Config.Effects[fx]
	local victimChar = victimHum.Parent
	if fx == "Frost" then
		victimHum:SetAttribute("FrozenUntil", os.clock() + e.Time)
		victimHum.WalkSpeed = e.Slow
		task.delay(e.Time + 0.05, function()
			if victimHum.Parent and os.clock() >= (victimHum:GetAttribute("FrozenUntil") or 0) then
				victimHum.WalkSpeed = Config.WalkSpeed
			end
		end)
	elseif fx == "Venom" or fx == "Burn" then
		local tag = "Dot_" .. fx
		if victimHum:GetAttribute(tag) then
			return
		end
		victimHum:SetAttribute(tag, true)
		local fire
		if fx == "Burn" then
			local torso = victimChar:FindFirstChild("Torso")
			if torso then
				fire = Instance.new("Fire")
				fire.Size = 3
				fire.Parent = torso
			end
		end
		task.spawn(function()
			for _ = 1, e.Ticks do
				task.wait(0.6)
				if victimHum.Health <= 0 or not victimHum.Parent then
					break
				end
				Swords.damage(attacker, victimHum, e.Tick, sword, true)
			end
			if victimHum.Parent then
				victimHum:SetAttribute(tag, nil)
			end
			if fire then
				fire:Destroy()
			end
		end)
	elseif fx == "Drain" then
		local hum = attacker.Character and attacker.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			hum.Health = math.min(hum.MaxHealth, hum.Health + damage * e.Percent)
		end
	end
end

function Swords.damage(attacker, victimHum, amount, sword, isTick)
	if victimHum.Health <= 0 then
		return
	end
	local victimChar = victimHum.Parent
	if victimChar:FindFirstChildOfClass("ForceField") or victimHum:GetAttribute("God") then
		return
	end
	victimHum:SetAttribute("LastHitBy", attacker.UserId)
	victimHum:SetAttribute("LastHitSword", sword.Id)
	victimHum:SetAttribute("LastHitTime", os.clock())
	victimHum:TakeDamage(amount)
	local root = victimChar:FindFirstChild("HumanoidRootPart")
	local victim = Players:GetPlayerFromCharacter(victimChar)
	if Swords.onHit and victim and root then
		Swords.onHit(attacker, victim, amount, root.Position)
	end
	if not isTick then
		applyEffect(attacker, victimHum, sword, amount)
	end
end

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for player, s in pairs(state) do
		local a = s.attack
		if a then
			if now > a.untilT or not a.tool.Parent or not player.Character then
				s.attack = nil
			else
				local handle = a.tool:FindFirstChild("Handle")
				if handle then
					overlap.FilterDescendantsInstances = { player.Character }
					for _, p in ipairs(workspace:GetPartsInPart(handle, overlap)) do
						local model = p:FindFirstAncestorOfClass("Model")
						local hum = model and model:FindFirstChildOfClass("Humanoid")
						if hum and not a.hit[hum] and hum.Health > 0 then
							local victim = Players:GetPlayerFromCharacter(model)
							if victim and victim ~= player and Swords.canDamage(player, victim) then
								a.hit[hum] = true
								Swords.damage(player, hum, a.damage, a.sword)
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
end)

return Swords
