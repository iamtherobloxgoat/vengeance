-- Swords (ModuleScript under GameServer)
-- Builds the sword Tool and runs classic Roblox sword combat on the server:
-- click = slash (10), click twice fast = lunge (30, small hop, blade points forward).
-- Every sword fights the same; only the look and kill effect change.
-- Who can hurt whom is decided by Swords.canDamage (set by the Round module).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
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

local function gripCFrames(h)
	local gz = -h / 2 + 0.5
	return CFrame.new(0, 0, gz, 0, 0, 1, 1, 0, 0, 0, 1, 0), CFrame.new(0, 0, gz, 0, -1, 0, -1, 0, 0, 0, 0, -1)
end

function Swords.makeTool(def, level, uid)
	local H = Config.Combat.Length + 1.2
	local tool = Instance.new("Tool")
	tool.Name = def.Name .. " (Lv " .. level .. ")"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = def.Rarity .. " · Level " .. level
	tool:SetAttribute("SwordId", def.Id)
	tool:SetAttribute("ItemId", uid)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1.5, 1.5, H)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.Massless = true
	handle.CFrame = CFrame.new()
	handle.Parent = tool
	SwordModel.decorate(handle, def)
	tool.Grip = gripCFrames(H)

	for name, id in pairs(SOUNDS) do
		local snd = Instance.new("Sound")
		snd.Name = name
		snd.SoundId = id
		snd.Volume = 0.7
		snd.Parent = handle
	end
	tool.Equipped:Connect(function()
		handle.Unsheath:Play()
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
	if set[kind] then
		set[kind]:Play(0.05)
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
			Debris:AddItem(lv, 0.18)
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
								Swords.damage(player, hum, a.damage, a.tool:GetAttribute("SwordId"))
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
