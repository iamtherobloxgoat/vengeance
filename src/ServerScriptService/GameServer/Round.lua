-- Round (ModuleScript under GameServer)
-- The game loop:  Waiting (not enough players) -> Voting (mode + map) -> "X Starting In"
--   -> teleport to the map -> 10 s Grace Period (no damage, grab coins) -> Fighting -> winner -> back to lobby.
-- Modes: Forced To Fight (FFA + a storm that 1-taps you), Teams (Red/Blue), FFA, Duos (teams of 2).
-- Status for the UI lives in attributes on ReplicatedStorage.GameState:
--   Phase, Title, Sub, SubRed, EndsAt (server time), Mode, Map, VoteOptions (JSON), VoteCounts (JSON)
-- Player attributes: InRound, Alive, Squad.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Data = require(script.Parent:WaitForChild("Data"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local Swords = require(script.Parent:WaitForChild("Swords"))
local KillFx = require(script.Parent:WaitForChild("KillFx"))
local Maps = require(script.Parent:WaitForChild("Maps"))
local Lobby = require(script.Parent:WaitForChild("Lobby"))

local Round = {}

local R
local GameState
local rng = Random.new()

local phase = "Waiting"
local alive = {} -- [Player] = true
local participants = {}
local spawnFor = {} -- [Player] = CFrame
local votes = {} -- [Player] = { Mode = id, Map = name }
local forceStart = false
local skipVote = false
local stopRound = false
local soloRound = false
local currentMap
local coinsFolder
local storm

-- status -----------------------------------------------------------------------------------
local function status(title, sub, seconds, red)
	GameState:SetAttribute("Title", title)
	GameState:SetAttribute("Sub", sub or "")
	GameState:SetAttribute("SubRed", red == true)
	GameState:SetAttribute("EndsAt", if seconds then workspace:GetServerTimeNow() + seconds else 0)
end

local function setPhase(p)
	phase = p
	GameState:SetAttribute("Phase", p)
end

local function modeDef(id)
	for _, m in ipairs(Config.Modes) do
		if m.Id == id then
			return m
		end
	end
	return Config.Modes[1]
end

local function award(player, base, reason)
	local amount = math.floor(base * Passes.coinMultiplier(player))
	Data.addCoins(player, amount)
	R.Coins:FireClient(player, amount, reason)
end

local function waitUntil(seconds, cancel)
	local t = os.clock() + seconds
	while os.clock() < t do
		if cancel and cancel() then
			return false
		end
		task.wait(0.2)
	end
	return true
end

local function readyPlayers()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if Data.get(p) and not p:GetAttribute("AFK") then
			table.insert(list, p)
		end
	end
	return list
end

-- spawning ------------------------------------------------------------------------------------
Round.looks = {} -- [Player] = HumanoidDescription (filled by GameServer when they join)

-- spawns the player's R6 body; GameServer dresses it in their avatar right after (with retries)
function Round.spawn(player)
	if player.Parent then
		player:LoadCharacter()
	end
end

local function giveSword(player, character)
	local d = Data.waitFor(player)
	if not d then
		return
	end
	local item, uid = Data.equippedItem(player)
	if not item then
		return
	end
	local def = Config.getSword(item.s)
	local tool = Swords.makeTool(def, Config.levelFromXp(item.x), uid)
	tool.Activated:Connect(function()
		Swords.activate(player, tool)
	end)
	tool.Parent = player:FindFirstChildOfClass("Backpack")
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:EquipTool(tool)
	end
end

function Round.onCharacter(player, character)
	local hum = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not hum or not root then
		return
	end
	hum.MaxHealth = Config.PlayerHealth
	hum.Health = Config.PlayerHealth
	hum.WalkSpeed = Config.WalkSpeed
	hum.Died:Connect(function()
		Round.onDied(player, character, hum)
	end)
	task.wait()
	if not character.Parent then
		return
	end
	local cf = alive[player] and spawnFor[player]
	if cf then
		character:PivotTo(cf)
		-- make sure the teleport stuck (retry a few times if the body is still far from the spawn)
		task.spawn(function()
			for _ = 1, 4 do
				task.wait(0.6)
				local r = character.Parent and character:FindFirstChild("HumanoidRootPart")
				if not r or not alive[player] then
					return
				end
				if (r.Position - cf.Position).Magnitude > 150 then
					character:PivotTo(cf)
				else
					return
				end
			end
		end)
		-- no swords until the grace period is over (handed out when the fight starts)
		if phase == "Fighting" then
			giveSword(player, character)
		end
	else
		local spawns = Lobby.Spawns
		character:PivotTo(if #spawns > 0 then spawns[rng:NextInteger(1, #spawns)] else CFrame.new(0, 10, 100))
	end
end

-- damage rules ------------------------------------------------------------------------------------
function Round.canDamage(a, v)
	-- practice mat in the lobby: anyone on it can fight anyone else on it (no coins or stats)
	if not alive[a] and not alive[v] and a:GetAttribute("Practice") and v:GetAttribute("Practice") then
		return true
	end
	return phase == "Fighting" and alive[a] == true and alive[v] == true and a:GetAttribute("Squad") ~= v:GetAttribute("Squad")
end

-- practice mat: hand out a sword while you stand on it, take it away when you step off
local function onMat(root)
	local m = Lobby.Mat
	if not m then
		return false
	end
	local rel = m.CFrame:PointToObjectSpace(root.Position)
	return math.abs(rel.X) <= m.Size.X / 2 and math.abs(rel.Z) <= m.Size.Z / 2 and rel.Y > -2 and rel.Y < 12
end

local function removeSwords(player)
	for _, container in ipairs({ player.Character, player:FindFirstChildOfClass("Backpack") }) do
		if container then
			for _, t in ipairs(container:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("SwordId") then
					t:Destroy()
				end
			end
		end
	end
end

task.spawn(function()
	while true do
		task.wait(0.3)
		for _, p in ipairs(Players:GetPlayers()) do
			local char = p.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 and not alive[p] then
				local on = onMat(root)
				if on and not p:GetAttribute("Practice") then
					p:SetAttribute("Practice", true)
					task.spawn(function()
						removeSwords(p)
						if R then
							R.Notify:FireClient(p, "Practice mode: fight anyone on the mat", Color3.fromRGB(255, 120, 130))
						end
						local item, uid = Data.equippedItem(p)
						if item and p:GetAttribute("Practice") and p.Character == char then
							local def = Config.getSword(item.s)
							local tool = Swords.makeTool(def, Config.levelFromXp(item.x), uid)
							tool.Activated:Connect(function()
								Swords.activate(p, tool)
							end)
							tool.Parent = p:FindFirstChildOfClass("Backpack")
							hum:EquipTool(tool)
						end
					end)
				elseif not on and p:GetAttribute("Practice") then
					p:SetAttribute("Practice", false)
					removeSwords(p)
				end
			elseif p:GetAttribute("Practice") and (alive[p] or not hum or hum.Health <= 0) then
				p:SetAttribute("Practice", false)
			end
		end
	end
end)

-- deaths and kills ---------------------------------------------------------------------------------
local function eliminate(player)
	if not alive[player] then
		return
	end
	alive[player] = nil
	player:SetAttribute("Alive", false)
	player:SetAttribute("InRound", false)
end

local function registerKill(killer, victim, victimChar)
	local tool = killer.Character and killer.Character:FindFirstChildOfClass("Tool")
	local uid = tool and tool:GetAttribute("ItemId")
	local item = uid and Data.item(killer, uid)
	local def = Config.getSword(item and item.s or "Classic")
	local level = 1
	local leveled = false
	if item then
		level, leveled = Data.addXp(killer, uid)
	end
	Data.addStat(killer, "Kills", 1)
	award(killer, Config.killCoins(level), "Kill")
	if leveled then
		R.Notify:FireClient(killer, def.Name .. " reached Level " .. level .. "! (+" .. Config.killCoins(level) .. " per kill)", Config.Rarities[def.Rarity].Color)
		if tool then
			tool.Name = def.Name .. " (Lv " .. level .. ")"
		end
	end
	KillFx.play(def, victimChar, killer)
	R.Feed:FireAllClients(killer.Name, victim.Name, def.Name, def.Rarity)
end

function Round.onDied(player, character, hum)
	local byId = hum:GetAttribute("LastHitBy")
	local t = hum:GetAttribute("LastHitTime") or 0
	local killer = byId and Players:GetPlayerByUserId(byId)
	if alive[player] then
		if killer and killer ~= player and alive[killer] and os.clock() - t < 10 then
			registerKill(killer, player, character)
		else
			R.Feed:FireAllClients("", player.Name, "died", "Common")
		end
		eliminate(player)
	end
	task.delay(Config.RespawnTime, function()
		if player.Parent and player.Character == character then
			Round.spawn(player)
		end
	end)
end

-- squads and teleport ----------------------------------------------------------------------------
local function assignSquads(list, mode)
	for i = #list, 2, -1 do
		local j = rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	local squads = {}
	for i, p in ipairs(list) do
		local s
		if mode == "Teams" then
			s = if i % 2 == 1 then "Red" else "Blue"
		elseif mode == "Duos" then
			s = "Duo " .. math.ceil(i / 2)
		else
			s = p.Name
		end
		p:SetAttribute("Squad", s)
		squads[s] = squads[s] or {}
		table.insert(squads[s], p)
	end
	-- spread squads around the spawn ring; teammates spawn next to each other
	local spawns = currentMap.spawns
	local names = {}
	for s in pairs(squads) do
		table.insert(names, s)
	end
	table.sort(names)
	for j, s in ipairs(names) do
		local start = math.floor((j - 1) * #spawns / #names)
		for k, p in ipairs(squads[s]) do
			spawnFor[p] = spawns[(start + k - 1) % #spawns + 1]
		end
	end
end

local function aliveSquads()
	local set, n, last = {}, 0, nil
	for p in pairs(alive) do
		if p.Parent then
			local s = p:GetAttribute("Squad")
			if not set[s] then
				set[s] = true
				n += 1
				last = s
			end
		else
			alive[p] = nil
		end
	end
	return n, last
end

local function countAlive()
	local n = 0
	for p in pairs(alive) do
		if p.Parent then
			n += 1
		end
	end
	return n
end

-- map coins ---------------------------------------------------------------------------------------
local GOLD = Color3.fromRGB(255, 195, 45)

local function basicPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Metal
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	return p
end

local function dollarSign(part, faces, color)
	for _, side in ipairs(faces) do
		local sg = Instance.new("SurfaceGui")
		sg.Face = side
		sg.CanvasSize = Vector2.new(100, 100)
		sg.LightInfluence = 1
		sg.Parent = part
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Text = "$"
		t.Font = Enum.Font.BuilderSansExtraBold
		t.TextScaled = true
		t.TextColor3 = color
		t.Parent = sg
	end
end

local function coinDisc(m, cf, d)
	local coin = basicPart({ Name = "Disc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, d, d), CFrame = cf, Color = GOLD, Reflectance = 0.35 })
	coin.Parent = m
	local face = basicPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.36, d * 0.73, d * 0.73), CFrame = cf, Color = Color3.fromRGB(235, 165, 30), Reflectance = 0.25 })
	face.Parent = m
	dollarSign(face, { Enum.NormalId.Right, Enum.NormalId.Left }, Color3.fromRGB(255, 225, 120))
	return coin
end

local function pickKind()
	local list = Config.Round.Pickups
	local total = 0
	for _, k in ipairs(list) do
		total += k.Weight
	end
	local r = math.random() * total
	for _, k in ipairs(list) do
		r -= k.Weight
		if r <= 0 then
			return k
		end
	end
	return list[1]
end

-- one pickup on the map: a coin, a stack of coins or a money bag (worth more)
local function spawnCoin()
	if not coinsFolder then
		return
	end
	local kind = pickKind()
	local pos = Maps.randomGround() + Vector3.new(0, 2, 0)
	local m = Instance.new("Model")
	m.Name = "CoinModel"
	m:SetAttribute("Bob", true)
	local hit -- the part players touch
	if kind.Kind == "Coin" then
		m:SetAttribute("Spin", 2.2)
		hit = coinDisc(m, CFrame.new(pos), 2.2)
	elseif kind.Kind == "Stack" then
		m:SetAttribute("Spin", 1.2)
		for i = 0, 3 do
			coinDisc(m, CFrame.new(pos + Vector3.new(0, -0.7 + i * 0.34, 0)) * CFrame.Angles(0, i * 0.5, math.rad(90)), 2)
		end
		hit = basicPart({ Name = "Hit", Size = Vector3.new(2.4, 2.4, 2.4), CFrame = CFrame.new(pos), Transparency = 1, CanTouch = true })
		hit.Parent = m
	else
		m:SetAttribute("Spin", 0.8)
		local sack = Color3.fromRGB(176, 128, 72)
		local body = basicPart({ Name = "Sack", Shape = Enum.PartType.Ball, Size = Vector3.new(2.8, 2.6, 2.8), CFrame = CFrame.new(pos - Vector3.new(0, 0.3, 0)), Color = sack, Material = Enum.Material.Fabric })
		body.Parent = m
		basicPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 1.1, 1.1), CFrame = CFrame.new(pos + Vector3.new(0, 1.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = sack, Material = Enum.Material.Fabric }).Parent = m
		basicPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1.25, 1.25), CFrame = CFrame.new(pos + Vector3.new(0, 0.95, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = GOLD, Reflectance = 0.3 }).Parent = m
		basicPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 0.6, 1.4), CFrame = CFrame.new(pos + Vector3.new(0, 1.7, 0)), Color = sack, Material = Enum.Material.Fabric }).Parent = m
		local tag = basicPart({ Size = Vector3.new(1.3, 1.3, 0.05), CFrame = CFrame.new(pos + Vector3.new(0, -0.2, -1.38)), Transparency = 1 })
		tag.Parent = m
		dollarSign(tag, { Enum.NormalId.Front, Enum.NormalId.Back }, GOLD)
		local tag2 = tag:Clone()
		tag2.CFrame = CFrame.new(pos + Vector3.new(0, -0.2, 1.38))
		tag2.Parent = m
		hit = body
		hit.CanTouch = true
		local shine = Instance.new("PointLight")
		shine.Color = GOLD
		shine.Range = 8
		shine.Brightness = 1.2
		shine.Parent = body
	end
	hit.CanTouch = true
	m.PrimaryPart = hit
	local glint = Instance.new("ParticleEmitter")
	glint.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	glint.Color = ColorSequence.new(Color3.fromRGB(255, 240, 180))
	glint.LightEmission = 1
	glint.Rate = if kind.Kind == "Bag" then 8 elseif kind.Kind == "Stack" then 5 else 3
	glint.Lifetime = NumberRange.new(0.4, 0.7)
	glint.Speed = NumberRange.new(0, 0.5)
	glint.Size = NumberSequence.new(if kind.Kind == "Bag" then 0.6 else 0.4, 0)
	glint.Parent = hit
	local taken = false
	hit.Touched:Connect(function(other)
		if taken then
			return
		end
		local p = Players:GetPlayerFromCharacter(other.Parent)
		if p and alive[p] then
			taken = true
			local amount = math.floor(kind.Value * Passes.coinMultiplier(p))
			Data.addCoins(p, amount)
			R.CoinPickup:FireClient(p, amount, hit.Position)
			m:Destroy()
		end
	end)
	m.Parent = coinsFolder
end

-- storm (Forced To Fight) ---------------------------------------------------------------------------
local function startStorm()
	-- a ring of purple walls that closes in; inside the ring is clear, outside it you die
	local s = Instance.new("Model")
	s.Name = "Storm"
	s.Parent = workspace
	storm = s
	local SEGMENTS = 48
	local walls = {}
	for i = 1, SEGMENTS do
		local w = Instance.new("Part")
		w.Anchored = true
		w.CanCollide = false
		w.CanQuery = false
		w.CanTouch = false
		w.CastShadow = false
		w.Material = Enum.Material.ForceField
		w.Color = Color3.fromRGB(190, 60, 255)
		w.Transparency = 0.1
		w.Parent = s
		walls[i] = w
	end
	local t0 = os.clock()
	task.spawn(function()
		while storm == s and s.Parent do
			local k = math.clamp((os.clock() - t0) / Config.Storm.CloseTime, 0, 1)
			local r = Config.Storm.StartRadius + (Config.Storm.EndRadius - Config.Storm.StartRadius) * k
			local c = currentMap.center
			local len = 2 * math.pi * r / SEGMENTS + 0.5
			for i, w in ipairs(walls) do
				local a = (i / SEGMENTS) * math.pi * 2
				w.Size = Vector3.new(len, 140, 1)
				w.CFrame = CFrame.new(c + Vector3.new(math.cos(a) * r, 60, math.sin(a) * r)) * CFrame.Angles(0, -a + math.pi / 2, 0)
			end
			GameState:SetAttribute("StormRadius", r)
			for p in pairs(alive) do
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					local d = Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Magnitude
					if d > r then
						hum.Health = 0 -- the storm 1-taps you
						R.Notify:FireClient(p, "The storm got you!", Color3.fromRGB(190, 60, 255))
					end
				end
			end
			task.wait(0.2)
		end
	end)
end

-- voting --------------------------------------------------------------------------------------------
local voteOptions = { Modes = {}, Maps = {} }

local function publishVotes()
	local counts = { Modes = {}, Maps = {} }
	for _, v in pairs(votes) do
		if v.Mode then
			counts.Modes[v.Mode] = (counts.Modes[v.Mode] or 0) + 1
		end
		if v.Map then
			counts.Maps[v.Map] = (counts.Maps[v.Map] or 0) + 1
		end
	end
	GameState:SetAttribute("VoteCounts", HttpService:JSONEncode(counts))
	return counts
end

function Round.vote(player, kind, id)
	if phase ~= "Voting" or type(id) ~= "string" then
		return
	end
	votes[player] = votes[player] or {}
	if kind == "Mode" then
		for _, m in ipairs(voteOptions.Modes) do
			if m.Id == id and m.Enabled then
				votes[player].Mode = id
			end
		end
	elseif kind == "Map" and table.find(voteOptions.Maps, id) then
		votes[player].Map = id
	end
	publishVotes()
end

local function pickWinner(counts, options)
	local best, bestN = {}, -1
	for _, o in ipairs(options) do
		local n = counts[o] or 0
		if n > bestN then
			best, bestN = { o }, n
		elseif n == bestN then
			table.insert(best, o)
		end
	end
	return best[rng:NextInteger(1, #best)]
end

-- the loop ---------------------------------------------------------------------------------------------
local function runRound()
	local players = readyPlayers()

	-- Voting
	setPhase("Voting")
	votes = {}
	local maps = table.clone(Config.Maps)
	for i = #maps, 2, -1 do
		local j = rng:NextInteger(1, i)
		maps[i], maps[j] = maps[j], maps[i]
	end
	voteOptions = { Modes = {}, Maps = { maps[1], maps[2], maps[3] } }
	for _, m in ipairs(Config.Modes) do
		table.insert(voteOptions.Modes, { Id = m.Id, Enabled = soloRound or #players >= m.MinPlayers })
	end
	GameState:SetAttribute("VoteOptions", HttpService:JSONEncode(voteOptions))
	publishVotes()
	status("Voting", nil, Config.Round.VoteTime)
	skipVote = false
	waitUntil(Config.Round.VoteTime, function()
		return skipVote
	end)
	local counts = publishVotes()
	local enabled = {}
	for _, m in ipairs(voteOptions.Modes) do
		if m.Enabled then
			table.insert(enabled, m.Id)
		end
	end
	local modeId = pickWinner(counts.Modes, enabled)
	local mapName = pickWinner(counts.Maps, voteOptions.Maps)
	local mode = modeDef(modeId)
	GameState:SetAttribute("Mode", mode.Name)
	GameState:SetAttribute("Map", mapName)

	-- Announce
	setPhase("Starting")
	R.Announce:FireAllClients("Mode selected " .. mode.Name .. " on map " .. mapName)
	status(mode.Name .. " Starting In", nil, Config.Round.Announce)
	currentMap = Maps.build(mapName)
	waitUntil(Config.Round.Announce)

	-- Teleport everyone who's ready
	participants = readyPlayers()
	if #participants < (if soloRound then 1 else Config.Round.MinPlayers) then
		Maps.clear()
		Maps.resetLighting()
		return
	end
	alive = {}
	spawnFor = {}
	assignSquads(participants, mode.Id)
	for _, p in ipairs(participants) do
		alive[p] = true
		p:SetAttribute("Practice", false)
		p:SetAttribute("Alive", true)
		p:SetAttribute("InRound", true)
		task.spawn(Round.spawn, p)
	end
	coinsFolder = Instance.new("Folder")
	coinsFolder.Name = "MapCoins"
	coinsFolder.Parent = workspace
	for _ = 1, Config.Round.MapCoins do
		spawnCoin()
	end

	-- Grace period
	setPhase("Grace")
	status("Grace Period", nil, Config.Round.Grace)
	-- speed boost for everyone during the grace period
	task.spawn(function()
		while phase == "Grace" do
			for p in pairs(alive) do
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					hum.WalkSpeed = Config.Round.GraceSpeed
				end
			end
			task.wait(0.3)
		end
		for p in pairs(alive) do
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = Config.WalkSpeed
			end
		end
	end)
	R.Big:FireAllClients("GRACE PERIOD", Color3.fromRGB(120, 255, 140), "Grab coins! Swords come out in " .. Config.Round.Grace .. " seconds")
	waitUntil(Config.Round.Grace)

	-- Fight: hand everyone their sword now
	setPhase("Fighting")
	stopRound = false
	for p in pairs(alive) do
		local char = p.Character
		local hasSword = false
		for _, holder in ipairs({ char, p:FindFirstChildOfClass("Backpack") }) do
			for _, t in ipairs(holder and holder:GetChildren() or {}) do
				if t:IsA("Tool") and t:GetAttribute("SwordId") then
					hasSword = true
				end
			end
		end
		if char and not hasSword then
			task.spawn(giveSword, p, char)
		end
	end
	R.Big:FireAllClients("FIGHT!", Color3.fromRGB(255, 80, 80), mode.Name)
	if mode.Id == "FTF" then
		startStorm()
	end
	local started = os.clock()
	local lastCoin = os.clock()
	local winnerSquad = nil
	while true do
		task.wait(0.25)
		local left = Config.Round.RoundTime - (os.clock() - started)
		local n = countAlive()
		status(n .. " Players Left", nil, left)
		if os.clock() - lastCoin > 6 then
			lastCoin = os.clock()
			spawnCoin()
		end
		local squads, last = aliveSquads()
		if stopRound then
			break
		end
		if not soloRound and squads <= 1 then
			winnerSquad = last
			break
		end
		if soloRound and squads == 0 then
			break
		end
		if left <= 0 then
			break
		end
	end

	-- Results
	setPhase("Ended")
	if storm then
		storm:Destroy()
		storm = nil
	end
	if winnerSquad then
		local winners = {}
		for _, p in ipairs(participants) do
			if p.Parent and p:GetAttribute("Squad") == winnerSquad then
				table.insert(winners, p)
				Data.addStat(p, "Wins", 1)
				award(p, Config.Coins.Win, "Win")
			end
		end
		local names = {}
		for _, p in ipairs(winners) do
			table.insert(names, p.Name)
		end
		local title = if mode.Id == "Teams" then (string.upper(winnerSquad) .. " TEAM WINS!") else (table.concat(names, " & ") .. " WON!")
		R.Big:FireAllClients(title, Color3.fromRGB(255, 210, 60), mode.Name .. " on " .. mapName)
		local ids = {}
		for _, p in ipairs(winners) do
			table.insert(ids, p.UserId)
		end
		R.Victory:FireAllClients(ids, Config.Round.EndDelay)
		status(title, "Back to the lobby soon", Config.Round.EndDelay)
	else
		R.Big:FireAllClients("NO WINNER", Color3.new(1, 1, 1), "Time's up")
		status("No Winner", "Back to the lobby soon", Config.Round.EndDelay)
	end
	waitUntil(Config.Round.EndDelay)

	-- Back to the lobby
	for p in pairs(alive) do
		eliminate(p)
		task.spawn(Round.spawn, p)
	end
	alive = {}
	spawnFor = {}
	for _, p in ipairs(Players:GetPlayers()) do
		p:SetAttribute("Squad", nil)
		p:SetAttribute("Alive", false)
		p:SetAttribute("InRound", false)
	end
	if coinsFolder then
		coinsFolder:Destroy()
		coinsFolder = nil
	end
	Maps.clear()
	Maps.resetLighting()
	GameState:SetAttribute("StormRadius", 0)
end

local function loop()
	while true do
		setPhase("Waiting")
		local players = readyPlayers()
		if #players >= Config.Round.MinPlayers or forceStart then
			soloRound = forceStart and #players < Config.Round.MinPlayers
			forceStart = false
			local ok, err = pcall(runRound)
			if not ok then
				warn("[Round] error:", err)
				if storm then
					storm:Destroy()
					storm = nil
				end
				Maps.clear()
				Maps.resetLighting()
				for p in pairs(alive) do
					eliminate(p)
					task.spawn(Round.spawn, p)
				end
				alive = {}
			end
			soloRound = false
			setPhase("Intermission")
			status("Intermission", nil, Config.Round.Intermission)
			waitUntil(Config.Round.Intermission)
		else
			status("Invite Your Friends", "NOT ENOUGH PLAYERS", nil, true)
			task.wait(1)
		end
	end
end

-- admin hooks
function Round.forceStart()
	-- only starts a round when none is running; never skips the vote
	if phase == "Waiting" then
		forceStart = true
	end
end

function Round.endRound()
	stopRound = true
end

function Round.phase()
	return phase
end

function Round.isAlive(p)
	return alive[p] == true
end

function Round.onLeave(player)
	alive[player] = nil
	votes[player] = nil
	spawnFor[player] = nil
end

function Round.init(remotes)
	R = remotes
	KillFx.init(remotes)
	GameState = Instance.new("Folder")
	GameState.Name = "GameState"
	GameState.Parent = ReplicatedStorage
	Swords.canDamage = Round.canDamage
	task.spawn(loop)
end

local _ = Debris
return Round
