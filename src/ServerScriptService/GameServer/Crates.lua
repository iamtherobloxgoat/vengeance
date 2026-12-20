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

-- BUY 3 with Robux (Developer Products). Called from ProcessReceipt.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

function Crates.init(R)
	MarketplaceService.ProcessReceipt = function(info)
		local player = Players:GetPlayerByUserId(info.PlayerId)
		local d = player and Data.get(player)
		if not d then
			return Enum.ProductPurchaseDecision.NotProcessedYet -- try again when they're back
		end
		-- never grant the same purchase twice
		d.Receipts = d.Receipts or {}
		if table.find(d.Receipts, info.PurchaseId) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		for _, pack in ipairs(Config.CoinPacks) do
			if pack.ProductId ~= 0 and pack.ProductId == info.ProductId then
				Data.addCoins(player, pack.Coins)
				table.insert(d.Receipts, info.PurchaseId)
				while #d.Receipts > 50 do
					table.remove(d.Receipts, 1)
				end
				Data.save(player)
				R.CoinsBought:FireClient(player, pack.Coins)
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		local crate
		for _, c in ipairs(Config.Crates) do
			if c.ProductId ~= 0 and c.ProductId == info.ProductId then
				crate = c
			end
		end
		if not crate then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local results = roll(player, crate, 3)
		table.insert(d.Receipts, info.PurchaseId)
		while #d.Receipts > 50 do
			table.remove(d.Receipts, 1)
		end
		Data.save(player)
		R.CrateResult:FireClient(player, crate.Id, results)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return Crates
