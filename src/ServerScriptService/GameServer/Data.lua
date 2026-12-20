-- Data (ModuleScript under GameServer)
-- Saves coins, owned swords, equipped sword, kill effect, kills and wins.
-- Mirrors them to player attributes so the client UI can read them:
--   Coins, Equipped, KillEffect, Owned (JSON list), and leaderstats Kills / Wins.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))

local Data = {}

local store
do
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = s
	else
		warn("[Data] DataStores unavailable (turn on Studio API access to test saving):", s)
	end
end

local profiles = {} -- [Player] = table
local loaded = {} -- [Player] = true when the load finished (even if it failed)
local canSave = {} -- [Player] = true only if the load worked, so a failed load never wipes a save

local function default()
	return { Coins = Config.Coins.Start, Owned = { Classic = true }, Equipped = "Classic", KillEffect = "None", Kills = 0, Wins = 0 }
end

local function key(player)
	return "p_" .. player.UserId
end

local function mirror(player)
	local d = profiles[player]
	if not d then
		return
	end
	player:SetAttribute("Coins", d.Coins)
	player:SetAttribute("Equipped", d.Equipped)
	player:SetAttribute("KillEffect", d.KillEffect)
	local list = {}
	for id in pairs(d.Owned) do
		table.insert(list, id)
	end
	player:SetAttribute("Owned", HttpService:JSONEncode(list))
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Kills.Value = d.Kills
		ls.Wins.Value = d.Wins
	end
end

function Data.load(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local kills = Instance.new("IntValue")
	kills.Name = "Kills"
	kills.Parent = ls
	local wins = Instance.new("IntValue")
	wins.Name = "Wins"
	wins.Parent = ls
	ls.Parent = player

	local d = default()
	local ok = true
	if store and player.UserId > 0 then
		local saved
		for attempt = 1, 3 do
			ok, saved = pcall(function()
				return store:GetAsync(key(player))
			end)
			if ok then
				break
			end
			task.wait(attempt)
		end
		if ok and type(saved) == "table" then
			for k, v in pairs(saved) do
				d[k] = v
			end
			d.Owned = type(saved.Owned) == "table" and saved.Owned or { Classic = true }
			d.Owned.Classic = true
		elseif not ok then
			warn("[Data] Couldn't load " .. player.Name .. "'s save; progress this session won't be saved.")
		end
	end
	if not player.Parent then
		return
	end
	profiles[player] = d
	loaded[player] = true
	canSave[player] = ok and store ~= nil and player.UserId > 0
	mirror(player)
end

function Data.get(player)
	return profiles[player]
end

function Data.waitFor(player)
	for _ = 1, 60 do
		if loaded[player] or not player.Parent then
			break
		end
		task.wait(0.25)
	end
	return profiles[player]
end

function Data.save(player)
	local d = profiles[player]
	if not d or not canSave[player] then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync(key(player), d)
	end)
	if not ok then
		warn("[Data] Save failed for " .. player.Name .. ":", err)
	end
end

function Data.addCoins(player, amount)
	local d = profiles[player]
	if not d then
		return
	end
	d.Coins = math.max(0, math.floor(d.Coins + amount))
	mirror(player)
end

function Data.addStat(player, stat, amount)
	local d = profiles[player]
	if not d then
		return
	end
	d[stat] = (d[stat] or 0) + (amount or 1)
	mirror(player)
end

function Data.owns(player, swordId)
	local d = profiles[player]
	return d ~= nil and d.Owned[swordId] == true
end

function Data.grant(player, swordId)
	local d = profiles[player]
	if d then
		d.Owned[swordId] = true
		mirror(player)
	end
end

function Data.set(player, field, value)
	local d = profiles[player]
	if d then
		d[field] = value
		mirror(player)
	end
end

function Data.release(player)
	Data.save(player)
	profiles[player] = nil
	loaded[player] = nil
	canSave[player] = nil
end

-- autosave
task.spawn(function()
	while true do
		task.wait(120)
		for _, p in ipairs(Players:GetPlayers()) do
			task.spawn(Data.save, p)
		end
	end
end)

game:BindToClose(function()
	if RunService:IsStudio() then
		task.wait(1)
	end
	local pending = 0
	for _, p in ipairs(Players:GetPlayers()) do
		pending += 1
		task.spawn(function()
			Data.save(p)
			pending -= 1
		end)
	end
	local t = os.clock()
	while pending > 0 and os.clock() - t < 20 do
		task.wait(0.1)
	end
end)

return Data
