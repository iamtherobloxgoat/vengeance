-- AntiCheat (ModuleScript under GameServer)
-- Everything is checked on the server, using where the server sees each player, so exploits
-- can't switch it off. Each thing that looks like cheating gives a strike and snaps the player
-- back to their last safe spot; strikes fade over time, so a lag spike won't get anyone kicked.
-- At Config.AntiCheat.KickAt strikes the player is kicked (set to 1: instant kick on anything).
--   Sword size:          a sword (hitbox or handle) even 1 stud bigger than it was made
--   Fly / infinite jump: in the air too long without falling, or jumping far higher than possible
--   Speed:               moving faster than their walk speed allows
--   Body size:           a character part even 1 stud bigger than normal
--   Teleport:            jumping a long way in one step
--   Reach:               a sword hit from further away than the blade can reach (the hit is ignored)
-- Damage can't be boosted: the server decides every hit's damage itself.
-- Server code that moves players on purpose (spawns, admin Bring/Goto) calls AntiCheat.exempt first.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))

local AC = {}

local S = Config.AntiCheat or {}
local KICK_AT = S.KickAt or 4
local DECAY = S.StrikeDecay or 20 -- seconds for one strike to fade
local FLY_TIME = S.FlyTime or 2.5
local MAX_RISE = S.MaxRise or 20 -- studs above where the jump started (a normal jump is about 7)
local TELEPORT = S.Teleport or 80
local REACH = S.MaxReach or 12

local state = {}

local function st(player)
	local s = state[player]
	if not s then
		s = { strikes = 0, lastDecay = os.clock(), exemptUntil = 0, speedHits = 0, cool = {} }
		state[player] = s
	end
	return s
end

function AC.exempt(player, seconds)
	local s = st(player)
	s.exemptUntil = math.max(s.exemptUntil, os.clock() + (seconds or 2))
	s.pos = nil
	s.airStart = nil
	s.speedHits = 0
end

local function snapBack(player)
	local s = st(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and s.safe then
		root.AssemblyLinearVelocity = Vector3.zero
		char:PivotTo(s.safe)
	end
	AC.exempt(player, 1)
end

-- reason: short text for the log and kick message; snap: send them back to the last safe spot
function AC.strike(player, reason, weight, snap)
	if S.Enabled == false or not player.Parent then
		return
	end
	local s = st(player)
	local now = os.clock()
	if s.cool[reason] and now - s.cool[reason] < 1 then
		return
	end
	s.cool[reason] = now
	s.strikes += weight or 1
	warn(string.format("[AntiCheat] %s: %s (strikes %.0f/%d)", player.Name, reason, s.strikes, KICK_AT))
	if s.strikes >= KICK_AT then
		player:Kick("You were kicked by the anticheat (" .. reason .. ").")
		return
	end
	if snap then
		snapBack(player)
	end
end

-- sword size: kick if the hitbox or handle is even 1 stud bigger than it was made
function AC.checkSword(player, tool)
	for _, name in ipairs({ "Hitbox", "Handle" }) do
		local p = tool:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			local normal = p:GetAttribute("ACSize")
			if not normal then
				p:SetAttribute("ACSize", p.Size)
			elseif p.Size.X > normal.X + 0.99 or p.Size.Y > normal.Y + 0.99 or p.Size.Z > normal.Z + 0.99 then
				AC.strike(player, "sword size", 1, false)
				return false
			end
		end
	end
	return true
end

-- sword hits: true if the hit is close enough to count
function AC.checkReach(attacker, part)
	local char = attacker.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	if (root.Position - part.Position).Magnitude > REACH then
		AC.strike(attacker, "reach", 1, false)
		return false
	end
	return true
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude

local function grounded(char, root)
	ray.FilterDescendantsInstances = { char }
	return workspace:Spherecast(root.Position, 1.6, Vector3.new(0, -7, 0), ray) ~= nil
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.25 or S.Enabled == false then
		return
	end
	acc = 0
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local s = st(player)
		-- strikes fade over time
		if now - s.lastDecay >= DECAY then
			s.lastDecay = now
			s.strikes = math.max(0, s.strikes - 1)
		end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not (hum and root) or hum.Health <= 0 or hum.Sit or root.Anchored or now < s.exemptUntil then
			s.pos = nil
			s.airStart = nil
			continue
		end
		local pos = root.Position
		if not s.pos then
			s.pos, s.t = pos, now
			s.safe = root.CFrame
			continue
		end
		local gap = now - s.t
		local d = pos - s.pos
		local flat = Vector3.new(d.X, 0, d.Z).Magnitude
		local maxSpeed = math.max(hum.WalkSpeed, Config.WalkSpeed) * 1.5 + 8

		if flat > TELEPORT then
			AC.strike(player, "teleporting", 2, true)
			continue
		elseif flat / gap > maxSpeed then
			s.speedHits += 1
			if s.speedHits >= 1 then
				s.speedHits = 0
				AC.strike(player, "speed", 1, true)
				continue
			end
		else
			s.speedHits = 0
		end

		-- body parts blown up (hitbox expanders)
		for _, part in ipairs(char:GetChildren()) do
			if part:IsA("BasePart") then
				local normal = part:GetAttribute("ACSize")
				if not normal then
					part:SetAttribute("ACSize", part.Size)
				elseif part.Size.X > normal.X + 0.99 or part.Size.Y > normal.Y + 0.99 or part.Size.Z > normal.Z + 0.99 then
					AC.strike(player, "body size", 1, false)
				end
			end
		end

		local state = hum:GetState()
		local swimming = state == Enum.HumanoidStateType.Swimming or state == Enum.HumanoidStateType.Climbing
		if swimming or grounded(char, root) then
			s.airStart = nil
			s.safe = root.CFrame
		else
			if not s.airStart then
				s.airStart, s.airY = now, pos.Y
			end
			if pos.Y - s.airY > MAX_RISE then
				AC.strike(player, "flying", 1, true)
				continue
			elseif now - s.airStart > FLY_TIME and pos.Y > s.airY - 6 then
				AC.strike(player, "flying", 1, true)
				continue
			end
		end
		s.pos, s.t = pos, now
	end
end)

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		AC.exempt(player, 3)
	end)
end)
for _, player in ipairs(Players:GetPlayers()) do
	player.CharacterAdded:Connect(function()
		AC.exempt(player, 3)
	end)
end
Players.PlayerRemoving:Connect(function(player)
	state[player] = nil
end)

return AC
