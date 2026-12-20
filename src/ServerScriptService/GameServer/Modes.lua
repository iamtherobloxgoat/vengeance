-- Modes (ModuleScript under GameServer)
-- Zones and spawning, plus the three modes:
--   FFA   - everyone fights, kill streaks give bonus coins
--   Team  - Red vs Blue, first to Config.Teams.KillTarget kills (or most kills when time runs out)
--   Duel  - queue in the lobby, get matched 1v1 in a free duel arena, best of 3
-- Player attributes used by the UI: Zone, Queued, Streak, DuelOpp, DuelScore.
-- Shared state lives in attributes on ReplicatedStorage.GameState.

local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Map = require(script.Parent:WaitForChild("Map"))
local Data = require(script.Parent:WaitForChild("Data"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local Swords = require(script.Parent:WaitForChild("Swords"))
local KillFx = require(script.Parent:WaitForChild("KillFx"))

local Modes = {}

local R -- remotes, set in init
local GameState

local teamObjs = {}
local queue = {} -- players waiting for a duel
local matches = {} -- [arenaIndex] = match
local matchOf = {} -- [Player] = match

-- helpers ------------------------------------------------------------------------
local function notify(player, text, color)
	R.Notify:FireClient(player, text, color)
end

local function big(players, text, color, sub)
	for _, p in ipairs(players) do
		if p.Parent then
			R.Big:FireClient(p, text, color, sub)
		end
	end
end

local function playersIn(zone)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("Zone") == zone then
			table.insert(list, p)
		end
	end
	return list
end

local function award(player, base, reason)
	local amount = math.floor(base * Passes.coinMultiplier(player))
	Data.addCoins(player, amount)
	R.Coins:FireClient(player, amount, reason)
end

local function teamFor(name)
	return teamObjs[name]
end

local function setZone(player, zone)
	player:SetAttribute("Zone", zone)
	player:SetAttribute("Streak", 0)
	if zone == "Lobby" then
		player.Team = teamFor("Lobby")
	elseif zone == "FFA" then
		player.Team = teamFor("FFA")
	elseif zone == "Duel" then
		player.Team = teamFor("Duel")
	end
	-- Team zone sets Red/Blue itself
end

local function removeFromQueue(player)
	local i = table.find(queue, player)
	if i then
		table.remove(queue, i)
	end
	player:SetAttribute("Queued", false)
	GameState:SetAttribute("QueueCount", #queue)
end

function Modes.spawn(player)
	if player.Parent then
		player:LoadCharacter()
	end
end

-- placing a fresh character ------------------------------------------------------
local function spawnCFrame(player)
	local zone = player:GetAttribute("Zone")
	local list
	if zone == "FFA" then
		list = Map.Spawns.FFA
	elseif zone == "Team" then
		list = if player.Team == teamFor("Red") then Map.Spawns.Red else Map.Spawns.Blue
	elseif zone == "Duel" then
		local m = matchOf[player]
		if m then
			return Map.Spawns.Duel[m.arena][if m.a == player then 1 else 2]
		end
		list = Map.Spawns.Lobby
	else
		list = Map.Spawns.Lobby
	end
	if zone == "FFA" then
		-- pick the spawn farthest from other fighters
		local best, bestD = list[1], -1
		for _, cf in ipairs(list) do
			local nearest = math.huge
			for _, p in ipairs(playersIn("FFA")) do
				local r = p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r then
					nearest = math.min(nearest, (r.Position - cf.Position).Magnitude)
				end
			end
			if nearest > bestD then
				best, bestD = cf, nearest
			end
		end
		return best
	end
	return list[math.random(#list)]
end

local function giveSword(player, character)
	local d = Data.waitFor(player)
	local id = d and d.Equipped or "Classic"
	local sword = Config.getSword(id)
	if sword.Pass and not Passes.has(player, sword.Pass) then
		sword = Config.Swords[1]
	end
	local tool = Swords.makeTool(sword)
	tool.Activated:Connect(function()
		Swords.activate(player, tool)
	end)
	tool.Parent = player:FindFirstChildOfClass("Backpack") or character
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum and tool.Parent ~= character then
		hum:EquipTool(tool)
	end
end

function Modes.onCharacter(player, character)
	local hum = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not hum or not root then
		return
	end
	hum.MaxHealth = Config.PlayerHealth
	hum.Health = Config.PlayerHealth
	hum.WalkSpeed = Config.WalkSpeed
	hum.Died:Connect(function()
		Modes.onDied(player, character, hum)
	end)
	task.wait()
	if not character.Parent then
		return
	end
	character:PivotTo(spawnCFrame(player))
	local zone = player:GetAttribute("Zone")
	if zone ~= "Lobby" then
		giveSword(player, character)
		if zone ~= "Duel" then
			local ff = Instance.new("ForceField")
			ff.Parent = character
			game:GetService("Debris"):AddItem(ff, Config.SpawnShield)
		end
	end
end

-- who can hurt whom ----------------------------------------------------------------
function Modes.canDamage(a, v)
	local za, zv = a:GetAttribute("Zone"), v:GetAttribute("Zone")
	if za ~= zv or za == nil or za == "Lobby" then
		return false
	end
	if za == "Team" then
		return not GameState:GetAttribute("TeamIntermission") and a.Team ~= v.Team
	elseif za == "Duel" then
		local m = matchOf[a]
		return m ~= nil and m == matchOf[v] and m.live
	end
	return true
end

-- kills ------------------------------------------------------------------------------
local endTeamRound -- forward

local function registerKill(killer, victim, swordId, victimChar)
	local zone = killer:GetAttribute("Zone")
	Data.addStat(killer, "Kills", 1)
	award(killer, Config.Coins.Kill, "Kill")
	local sword = Config.getSword(swordId)
	R.Feed:FireAllClients(killer.Name, victim.Name, sword.Name, zone)

	local fx = killer:GetAttribute("KillEffect")
	if fx and fx ~= "None" and Passes.has(killer, "KillEffects") then
		KillFx.play(fx, victimChar)
	end

	if zone ~= "Duel" then
		local streak = (killer:GetAttribute("Streak") or 0) + 1
		killer:SetAttribute("Streak", streak)
		local bonus = Config.Coins.Streak[streak]
		if bonus then
			award(killer, bonus, streak .. " kill streak")
			big(playersIn(zone), killer.Name .. " is on a " .. streak .. " kill streak!", Color3.fromRGB(255, 170, 40))
		end
	end
	if zone == "Team" and not GameState:GetAttribute("TeamIntermission") then
		local attr = if killer.Team == teamFor("Red") then "RedScore" else "BlueScore"
		GameState:SetAttribute(attr, (GameState:GetAttribute(attr) or 0) + 1)
		if GameState:GetAttribute(attr) >= Config.Teams.KillTarget then
			endTeamRound()
		end
	end
end

function Modes.onDied(player, character, hum)
	local byId = hum:GetAttribute("LastHitBy")
	local t = hum:GetAttribute("LastHitTime") or 0
	local killer = byId and Players:GetPlayerByUserId(byId)
	if killer and killer ~= player and os.clock() - t < 10 and killer:GetAttribute("Zone") == player:GetAttribute("Zone") then
		registerKill(killer, player, hum:GetAttribute("LastHitSword"), character)
	end
	local streak = player:GetAttribute("Streak") or 0
	if streak >= 3 and killer and killer ~= player then
		R.Feed:FireAllClients(killer.Name, player.Name, "ended a " .. streak .. " streak", player:GetAttribute("Zone"))
	end
	player:SetAttribute("Streak", 0)

	if player:GetAttribute("Zone") == "Duel" and matchOf[player] then
		return -- the duel decides what happens next
	end
	task.delay(Config.RespawnTime, function()
		if player.Parent and player.Character == character then
			Modes.spawn(player)
		end
	end)
end

-- Teams -------------------------------------------------------------------------------
local function pickTeam()
	local red, blue = 0, 0
	for _, p in ipairs(playersIn("Team")) do
		if p.Team == teamFor("Red") then
			red += 1
		elseif p.Team == teamFor("Blue") then
			blue += 1
		end
	end
	if red == blue then
		return if math.random() < 0.5 then teamFor("Red") else teamFor("Blue")
	end
	return if red < blue then teamFor("Red") else teamFor("Blue")
end

endTeamRound = function()
	if GameState:GetAttribute("TeamIntermission") then
		return
	end
	GameState:SetAttribute("TeamIntermission", true)
	local red, blue = GameState:GetAttribute("RedScore") or 0, GameState:GetAttribute("BlueScore") or 0
	local winner = if red > blue then teamFor("Red") elseif blue > red then teamFor("Blue") else nil
	local everyone = playersIn("Team")
	if winner then
		big(everyone, string.upper(winner.Name) .. " WINS!", winner.TeamColor.Color, red .. " - " .. blue)
		for _, p in ipairs(everyone) do
			if p.Team == winner then
				award(p, Config.Coins.TeamWin, "Team win")
				Data.addStat(p, "Wins", 1)
			end
		end
	else
		big(everyone, "DRAW!", Color3.new(1, 1, 1), red .. " - " .. blue)
	end
	task.delay(Config.Teams.Intermission, function()
		GameState:SetAttribute("RedScore", 0)
		GameState:SetAttribute("BlueScore", 0)
		GameState:SetAttribute("TeamTime", Config.Teams.RoundTime)
		-- rebalance and respawn everyone for the new round
		local list = playersIn("Team")
		for i, p in ipairs(list) do
			p.Team = if i % 2 == 1 then teamFor("Red") else teamFor("Blue")
		end
		GameState:SetAttribute("TeamIntermission", false)
		for _, p in ipairs(list) do
			if p.Parent and p:GetAttribute("Zone") == "Team" then
				Modes.spawn(p)
			end
		end
		big(playersIn("Team"), "NEW ROUND", Color3.new(1, 1, 1), "First to " .. Config.Teams.KillTarget .. " kills")
	end)
end

function Modes.endTeamRound()
	endTeamRound()
end

-- Duels ---------------------------------------------------------------------------------
local endMatch -- forward

local function updateDuelAttrs(m)
	for _, p in ipairs({ m.a, m.b }) do
		local other = if p == m.a then m.b else m.a
		p:SetAttribute("DuelOpp", other.Name)
		p:SetAttribute("DuelScore", m.score[p] .. " - " .. m.score[other])
	end
end

local function runRound(m)
	if m.over then
		return
	end
	m.live = false
	m.round += 1
	local thisRound = m.round
	for _, p in ipairs({ m.a, m.b }) do
		if p.Parent then
			p:LoadCharacter()
		end
	end
	-- wait for both bodies, then freeze them for the countdown
	local hums = {}
	for _ = 1, 100 do
		local ready = true
		for _, p in ipairs({ m.a, m.b }) do
			local c = p.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			local r = c and c:FindFirstChild("HumanoidRootPart")
			if h and r then
				hums[p] = h
			end
			if not (h and r and c:FindFirstChildOfClass("Tool")) then
				ready = false
			end
		end
		if ready or m.over then
			break
		end
		task.wait(0.1)
	end
	if m.over or m.round ~= thisRound then
		return
	end
	task.wait(0.2)
	for p, h in pairs(hums) do
		local r = h.Parent and h.Parent:FindFirstChild("HumanoidRootPart")
		if r then
			r.Anchored = true
		end
		h.Died:Connect(function()
			if m.over or not m.live or m.round ~= thisRound then
				return
			end
			m.live = false
			local other = if p == m.a then m.b else m.a
			m.score[other] += 1
			updateDuelAttrs(m)
			if m.score[other] >= Config.Duels.RoundsToWin then
				endMatch(m, other, nil)
			else
				big({ m.a, m.b }, other.Name .. " wins the round", Color3.fromRGB(200, 140, 255), m.score[m.a] .. " - " .. m.score[m.b])
				task.delay(Config.Duels.BetweenRounds, function()
					runRound(m)
				end)
			end
		end)
	end
	for n = Config.Duels.Countdown, 1, -1 do
		big({ m.a, m.b }, tostring(n), Color3.new(1, 1, 1), "Round " .. thisRound)
		task.wait(1)
		if m.over or m.round ~= thisRound then
			return
		end
	end
	big({ m.a, m.b }, "FIGHT!", Color3.fromRGB(255, 80, 80))
	for _, h in pairs(hums) do
		local r = h.Parent and h.Parent:FindFirstChild("HumanoidRootPart")
		if r then
			r.Anchored = false
		end
	end
	m.live = true
end

endMatch = function(m, winner, reason)
	if m.over then
		return
	end
	m.over = true
	m.live = false
	local loser = if winner == m.a then m.b else m.a
	if winner.Parent then
		award(winner, Config.Coins.DuelWin, "Duel win")
		Data.addStat(winner, "Wins", 1)
		big({ winner }, "YOU WIN THE DUEL!", Color3.fromRGB(255, 210, 60), reason or (m.score[winner] .. " - " .. m.score[loser]))
	end
	if loser.Parent then
		big({ loser }, "DEFEAT", Color3.fromRGB(255, 80, 80), winner.Name .. " won " .. m.score[winner] .. " - " .. m.score[loser])
	end
	R.Feed:FireAllClients(winner.Name, loser.Name, "won a duel", "Duel")
	task.delay(3, function()
		matches[m.arena] = nil
		for _, p in ipairs({ m.a, m.b }) do
			if matchOf[p] == m then
				matchOf[p] = nil
				p:SetAttribute("DuelOpp", nil)
				p:SetAttribute("DuelScore", nil)
				if p.Parent and p:GetAttribute("Zone") == "Duel" then
					setZone(p, "Lobby")
					Modes.spawn(p)
				end
			end
		end
	end)
end

local function forfeit(player)
	local m = matchOf[player]
	if m and not m.over then
		local other = if player == m.a then m.b else m.a
		endMatch(m, other, "Your opponent left")
	end
end

local function startMatch(a, b, arena)
	local m = { a = a, b = b, arena = arena, score = { [a] = 0, [b] = 0 }, live = false, over = false, round = 0 }
	matches[arena] = m
	for _, p in ipairs({ a, b }) do
		removeFromQueue(p)
		matchOf[p] = m
		setZone(p, "Duel")
	end
	updateDuelAttrs(m)
	notify(a, "Duel found: you vs " .. b.Name, Color3.fromRGB(200, 140, 255))
	notify(b, "Duel found: you vs " .. a.Name, Color3.fromRGB(200, 140, 255))
	task.spawn(runRound, m)
end

task.spawn(function()
	while true do
		task.wait(1)
		-- drop anyone who left
		for i = #queue, 1, -1 do
			if not queue[i].Parent then
				table.remove(queue, i)
			end
		end
		while #queue >= 2 do
			local free
			for i = 1, Config.Duels.Arenas do
				if not matches[i] then
					free = i
					break
				end
			end
			if not free then
				break
			end
			startMatch(queue[1], queue[2], free)
		end
		if GameState then
			GameState:SetAttribute("QueueCount", #queue)
		end
	end
end)

-- choosing modes --------------------------------------------------------------------------
function Modes.choose(player, mode)
	if mode ~= "FFA" and mode ~= "Team" and mode ~= "Duel" then
		return
	end
	local zone = player:GetAttribute("Zone")
	if mode == "Duel" then
		if matchOf[player] then
			return
		end
		if player:GetAttribute("Queued") then
			removeFromQueue(player)
			notify(player, "Left the duel queue", Color3.new(1, 1, 1))
			return
		end
		if zone ~= "Lobby" then
			setZone(player, "Lobby")
			Modes.spawn(player)
		end
		table.insert(queue, player)
		player:SetAttribute("Queued", true)
		GameState:SetAttribute("QueueCount", #queue)
		notify(player, "Looking for an opponent...", Color3.fromRGB(200, 140, 255))
		return
	end
	if zone == mode then
		return
	end
	forfeit(player)
	removeFromQueue(player)
	setZone(player, mode)
	if mode == "Team" then
		player.Team = pickTeam()
		notify(player, "You're on " .. player.Team.Name .. "!", player.Team.TeamColor.Color)
	end
	Modes.spawn(player)
end

function Modes.toLobby(player)
	removeFromQueue(player)
	if player:GetAttribute("Zone") == "Lobby" then
		return
	end
	forfeit(player)
	setZone(player, "Lobby")
	Modes.spawn(player)
end

function Modes.onJoin(player)
	setZone(player, "Lobby")
	player:SetAttribute("Queued", false)
end

function Modes.onLeave(player)
	removeFromQueue(player)
	forfeit(player)
end

function Modes.init(remotes)
	R = remotes
	GameState = Instance.new("Folder")
	GameState.Name = "GameState"
	GameState:SetAttribute("RedScore", 0)
	GameState:SetAttribute("BlueScore", 0)
	GameState:SetAttribute("TeamTime", Config.Teams.RoundTime)
	GameState:SetAttribute("TeamTarget", Config.Teams.KillTarget)
	GameState:SetAttribute("TeamIntermission", false)
	GameState:SetAttribute("QueueCount", 0)
	GameState.Parent = ReplicatedStorage

	for _, t in ipairs(Teams:GetChildren()) do
		t:Destroy()
	end
	local function makeTeam(key, name, color)
		local t = Instance.new("Team")
		t.Name = name
		t.TeamColor = BrickColor.new(color)
		t.AutoAssignable = false
		t.Parent = Teams
		teamObjs[key] = t
	end
	makeTeam("Lobby", "Lobby", "Institutional white")
	makeTeam("FFA", "Free For All", "Neon orange")
	makeTeam("Duel", "Duels", "Royal purple")
	makeTeam("Red", "Red", "Really red")
	makeTeam("Blue", "Blue", "Really blue")

	-- portal pads in the lobby
	local cooldown = {}
	for mode, pad in pairs(Map.Pads) do
		pad.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if not player or player:GetAttribute("Zone") ~= "Lobby" then
				return
			end
			if cooldown[player] and os.clock() - cooldown[player] < 3 then
				return
			end
			cooldown[player] = os.clock()
			Modes.choose(player, mode)
		end)
	end

	-- team round clock (only runs while both teams have someone)
	task.spawn(function()
		while true do
			task.wait(1)
			if not GameState:GetAttribute("TeamIntermission") then
				local red, blue = 0, 0
				for _, p in ipairs(playersIn("Team")) do
					if p.Team == teamFor("Red") then
						red += 1
					else
						blue += 1
					end
				end
				if red > 0 and blue > 0 then
					local left = (GameState:GetAttribute("TeamTime") or 0) - 1
					GameState:SetAttribute("TeamTime", left)
					if left <= 0 then
						endTeamRound()
					end
				end
			end
		end
	end)
end

return Modes
