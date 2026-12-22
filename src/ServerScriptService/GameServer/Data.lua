-- Data (ModuleScript under GameServer)
-- Saves coins, the sword inventory (every sword has its own level), equipped sword,
-- kills, wins and time played. Mirrors everything to player attributes for the UI:
--   Coins, Kills, Wins, Time, Equipped (item id), Inventory (JSON list of {u, s, x, l})

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))

local Data = {}

local store
local boards = {}
do
	local ok, err = pcall(function()
		store = DataStoreService:GetDataStore(Config.DataStoreName)
		for _, stat in ipairs({ "Wins", "Kills", "Time", "Donated" }) do
			boards[stat] = DataStoreService:GetOrderedDataStore(Config.DataStoreName .. "_" .. stat)
		end
	end)
	if not ok then
		warn("[Data] DataStores unavailable (turn on Studio API access to test saving):", err)
		store = nil
	end
end
Data.Boards = boards
Data.SeedByUserId = {} -- filled at start-up from Config.DonationSeeds

local profiles = {}
local loaded = {}
local canSave = {}
local joinedAt = {}

local function newItem(d, swordId, locked)
	d.NextId = (d.NextId or 0) + 1
	local uid = tostring(d.NextId)
	d.Items[uid] = { s = swordId, x = 0, l = locked or nil }
	return uid
end

local function default()
	local d = { Coins = Config.Coins.Start, Items = {}, NextId = 0, Kills = 0, Wins = 0, Time = 0 }
	d.Equipped = newItem(d, "Classic", true) -- the Classic Sword can't be traded away
	return d
end

local function mirror(player)
	local d = profiles[player]
	if not d then
		return
	end
	player:SetAttribute("Coins", d.Coins)
	player:SetAttribute("Kills", d.Kills)
	player:SetAttribute("Wins", d.Wins)
	player:SetAttribute("Time", d.Time)
	player:SetAttribute("Equipped", d.Equipped)
	for k, v in pairs(d.Settings or {}) do
		player:SetAttribute("Set_" .. k, v)
	end
	player:SetAttribute("AFK", (d.Settings or {}).AFK == true)
	local list = {}
	for uid, it in pairs(d.Items) do
		table.insert(list, { u = uid, s = it.s, x = it.x, l = it.l })
	end
	player:SetAttribute("Inventory", HttpService:JSONEncode(list))
end
Data.mirror = mirror

function Data.load(player)
	joinedAt[player] = os.clock()
	local d = default()
	local ok = true
	if store and player.UserId > 0 then
		local saved
		for attempt = 1, 3 do
			ok, saved = pcall(function()
				return store:GetAsync("p_" .. player.UserId)
			end)
			if ok then
				break
			end
			task.wait(attempt)
		end
		if ok and type(saved) == "table" and type(saved.Items) == "table" then
			d = saved
			-- drop swords that no longer exist in the config
			for uid, it in pairs(d.Items) do
				if not Config.Swords[it.s] then
					d.Items[uid] = nil
				end
			end
			if not d.Items[d.Equipped or ""] then
				d.Equipped = next(d.Items) or newItem(d, "Classic", true)
			end
		elseif not ok then
			warn("[Data] Couldn't load " .. player.Name .. "'s save; this session won't be saved.")
		end
	end
	if not player.Parent then
		return
	end
	local seed = Data.SeedByUserId[player.UserId]
	if seed and (d.Donated or 0) < seed then
		d.Donated = seed
	end
	-- one-time gifts (Config.Gifts)
	local gifted = false
	d.Gifts = d.Gifts or {}
	for _, g in ipairs(Config.Gifts or {}) do
		if string.lower(g.User) == string.lower(player.Name) and not d.Gifts[g.Key] and Config.Swords[g.Sword] then
			newItem(d, g.Sword, g.Locked)
			d.Gifts[g.Key] = true
			gifted = true
		end
	end
	profiles[player] = d
	loaded[player] = true
	canSave[player] = ok and store ~= nil and player.UserId > 0
	mirror(player)
	if gifted then
		task.spawn(Data.save, player)
	end
end

-- Robux donated (for the Most Donated board)
function Data.addDonation(player, robux)
	local d = profiles[player]
	if not d then
		return
	end
	d.Donated = (d.Donated or 0) + robux
	player:SetAttribute("Donated", d.Donated)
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

local function addTime(player)
	local d = profiles[player]
	if d and joinedAt[player] then
		local now = os.clock()
		d.Time = (d.Time or 0) + math.floor(now - joinedAt[player])
		joinedAt[player] = now
	end
end

function Data.save(player)
	addTime(player)
	local d = profiles[player]
	if not d or not canSave[player] then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("p_" .. player.UserId, d)
	end)
	if not ok then
		warn("[Data] Save failed for " .. player.Name .. ":", err)
	end
	for stat, b in pairs(boards) do
		local v = math.floor(d[stat] or 0)
		if v > 0 then -- nobody goes on a board with 0 (e.g. Most Donated for people who never donated)
			pcall(function()
				b:SetAsync(tostring(player.UserId), v)
			end)
		end
	end
end

-- player settings (AFK, screen shake, volume...), saved with their profile
local SETTINGS = { AFK = "boolean", Shake = "boolean", KillFx = "boolean", Auras = "boolean", DmgNumbers = "boolean", Volume = "number" }
function Data.setSetting(player, key, value)
	local d = profiles[player]
	if not d or SETTINGS[key] == nil or type(value) ~= SETTINGS[key] then
		return
	end
	if key == "Volume" then
		value = math.clamp(math.floor(value + 0.5), 0, 100)
	end
	d.Settings = d.Settings or {}
	d.Settings[key] = value
	player:SetAttribute("Set_" .. key, value)
	if key == "AFK" then
		player:SetAttribute("AFK", value)
	end
end

function Data.addCoins(player, amount)
	local d = profiles[player]
	if d then
		d.Coins = math.max(0, math.floor(d.Coins + amount))
		mirror(player)
	end
end

function Data.addStat(player, stat, amount)
	local d = profiles[player]
	if d then
		d[stat] = (d[stat] or 0) + (amount or 1)
		mirror(player)
	end
end

function Data.addItem(player, swordId)
	local d = profiles[player]
	if not d then
		return nil
	end
	local uid = newItem(d, swordId)
	mirror(player)
	return uid
end

function Data.item(player, uid)
	local d = profiles[player]
	return d and d.Items[uid]
end

function Data.equippedItem(player)
	local d = profiles[player]
	if not d then
		return nil, nil
	end
	return d.Items[d.Equipped], d.Equipped
end

function Data.equip(player, uid)
	local d = profiles[player]
	if d and d.Items[uid] then
		d.Equipped = uid
		mirror(player)
		return true
	end
	return false
end

-- one kill with the equipped sword. Returns (newLevel, leveledUp)
function Data.addXp(player, uid)
	local d = profiles[player]
	local it = d and d.Items[uid]
	if not it then
		return 1, false
	end
	local before = Config.levelFromXp(it.x)
	it.x += (player:GetAttribute("Pass_DoubleXP") and 2 or 1)
	local after = Config.levelFromXp(it.x)
	mirror(player)
	return after, after > before
end

-- move items between two players (used by trading). Both lists are item ids.
function Data.swap(a, aItems, b, bItems)
	local da, db = profiles[a], profiles[b]
	if not da or not db then
		return false
	end
	for _, uid in ipairs(aItems) do
		local it = da.Items[uid]
		if not it or it.l then
			return false
		end
	end
	for _, uid in ipairs(bItems) do
		local it = db.Items[uid]
		if not it or it.l then
			return false
		end
	end
	local function move(from, to, uid)
		local it = from.Items[uid]
		from.Items[uid] = nil
		to.NextId = (to.NextId or 0) + 1
		to.Items[tostring(to.NextId)] = { s = it.s, x = it.x }
		if from.Equipped == uid then
			for id, other in pairs(from.Items) do
				if other.l then
					from.Equipped = id
				end
			end
			if not from.Items[from.Equipped] then
				from.Equipped = next(from.Items)
			end
		end
	end
	for _, uid in ipairs(aItems) do
		move(da, db, uid)
	end
	for _, uid in ipairs(bItems) do
		move(db, da, uid)
	end
	if not da.Items[da.Equipped or ""] then
		da.Equipped = newItem(da, "Classic", true)
	end
	if not db.Items[db.Equipped or ""] then
		db.Equipped = newItem(db, "Classic", true)
	end
	mirror(a)
	mirror(b)
	return true
end

-- gives one of every sword the player doesn't have yet (used for admins).
-- These copies are locked so they can't be traded away.
function Data.grantAll(player)
	local d = profiles[player]
	if not d then
		return
	end
	local have = {}
	for _, it in pairs(d.Items) do
		have[it.s] = true
	end
	for _, def in ipairs(Config.SwordList) do
		if not have[def.Id] then
			newItem(d, def.Id, true)
		end
	end
	mirror(player)
end

function Data.release(player)
	Data.save(player)
	profiles[player] = nil
	loaded[player] = nil
	canSave[player] = nil
	joinedAt[player] = nil
end

task.spawn(function()
	while true do
		task.wait(120)
		for _, p in ipairs(Players:GetPlayers()) do
			task.spawn(Data.save, p)
		end
	end
end)

-- time played ticks up on screen every 30 seconds
task.spawn(function()
	while true do
		task.wait(30)
		for _, p in ipairs(Players:GetPlayers()) do
			addTime(p)
			local d = profiles[p]
			if d then
				p:SetAttribute("Time", d.Time)
			end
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
