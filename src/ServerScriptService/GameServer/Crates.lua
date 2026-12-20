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

-- returns { ok = true, sword = id, uid = id } or { ok = false, msg = "..." }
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
	local rarity = rollRarity(Passes.has(player, "Lucky"))
	local swordId = crate.Id .. "_" .. rarity
	local uid = Data.addItem(player, swordId)
	task.delay(0.5, function()
		busy[player] = nil
	end)
	if rarity == "Godly" or rarity == "Legendary" then
		task.spawn(Data.save, player)
	end
	return { ok = true, sword = swordId, uid = uid }
end

return Crates
