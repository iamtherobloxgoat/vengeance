-- Crates (ModuleScript under GameServer)
-- Opening a crate: pay its price, roll a rarity (Lucky pass = 2x Godly, 1.5x Legendary), get that sword.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Data = require(script.Parent:WaitForChild("Data"))
local Passes = require(script.Parent:WaitForChild("Passes"))

local Crates = {}

local rng = Random.new()
local busy = {}

local function rollRarity(lucky)
	local weights = {}
	local total = 0
	for _, r in ipairs(Config.RarityOrder) do
		local w = Config.Rarities[r].Chance
		if lucky and r == "Godly" then
			w *= 2
		elseif lucky and r == "Legendary" then
			w *= 1.5
		end
		weights[r] = w
		total += w
	end
	local roll = rng:NextNumber(0, total)
	for _, r in ipairs(Config.RarityOrder) do
		roll -= weights[r]
		if roll <= 0 then
			return r
		end
	end
	return "Common"
end

local ChatAnnounce = require(script.Parent:WaitForChild("ChatAnnounce"))

local function roll(player, crate, count)
	local lucky = Passes.has(player, "Lucky")
	local results = {}
	local good = false
	for _ = 1, count do
		local rarity = rollRarity(lucky)
		local swordId = crate.Id .. "_" .. rarity
		table.insert(results, { sword = swordId, uid = Data.addItem(player, swordId) })
		good = good or rarity == "Godly" or rarity == "Legendary"
	end
	if good then
		task.spawn(Data.save, player)
	end
	-- tell everyone in chat about Godly pulls (after the opener has seen it themselves)
	for _, r in ipairs(results) do
		local def = Config.getSword(r.sword)
		if def.Rarity == "Godly" then
			task.delay(2.9, ChatAnnounce.say, player.DisplayName .. " unboxed " .. def.Name .. " (GODLY) from the " .. crate.Name .. "!", Config.Rarities.Godly.Color)
		end
	end
	return results
end

-- BUY 1 with coins. Returns { ok = true, results = {...} } or { ok = false, msg = "..." }
function Crates.open(player, crateId)
	if busy[player] then
		return { ok = false, msg = "Slow down!" }
	end
	local crate = type(crateId) == "string" and Config.getCrate(crateId)
	local d = Data.get(player)
	if not crate or not d then
		return { ok = false, msg = "That crate doesn't exist" }
	end
	if d.Coins < crate.Price then
		return { ok = false, msg = "You need $" .. crate.Price .. " (you have $" .. d.Coins .. ")" }
	end
	busy[player] = true
	Data.addCoins(player, -crate.Price)
	local results = roll(player, crate, 1)
	task.delay(0.5, function()
		busy[player] = nil
	end)
	return { ok = true, results = results }
end

-- BUY 3 with Robux and coin packs (Developer Products), handled through Purchases.
function Crates.init(R, Purchases)
	Purchases.addHandler(function(player, productId)
		for _, pack in ipairs(Config.CoinPacks) do
			if pack.ProductId ~= 0 and pack.ProductId == productId then
				Data.addCoins(player, pack.Coins)
				R.CoinsBought:FireClient(player, pack.Coins)
				ChatAnnounce.say(player.DisplayName .. " bought " .. ChatAnnounce.commas(pack.Coins) .. " coins!", Color3.fromRGB(255, 205, 60))
				return true
			end
		end
		for _, c in ipairs(Config.Crates) do
			if c.ProductId ~= 0 and c.ProductId == productId then
				ChatAnnounce.say(player.DisplayName .. " bought 3x " .. c.Name .. "!", c.Color)
				local results = roll(player, c, 3)
				R.CrateResult:FireClient(player, c.Id, results)
				return true
			end
		end
		return false
	end)
end

return Crates
