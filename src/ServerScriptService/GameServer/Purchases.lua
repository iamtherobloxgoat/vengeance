-- Purchases (ModuleScript under GameServer)
-- The one place Robux developer products are handled (coin packs, 3x crates, donations).
-- It's hooked up the moment the server starts, so a purchase is never left "pending"
-- (a pending purchase stops the player buying that same item again).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Data = require(script.Parent:WaitForChild("Data"))
local ChatAnnounce = require(script.Parent:WaitForChild("ChatAnnounce"))

local Purchases = {}

local handlers = {} -- functions(player, productId) -> true when they handled it
local ready = false

function Purchases.addHandler(fn)
	table.insert(handlers, fn)
end

-- call once every module has added its handler
function Purchases.ready()
	ready = true
end

local function remember(d, id)
	d.Receipts = d.Receipts or {}
	table.insert(d.Receipts, id)
	while #d.Receipts > 100 do
		table.remove(d.Receipts, 1)
	end
end

function Purchases.init()
	MarketplaceService.ProcessReceipt = function(info)
		-- wait (briefly) for the rest of the server to finish starting
		local t0 = os.clock()
		while not ready and os.clock() - t0 < 15 do
			task.wait(0.2)
		end
		local player = Players:GetPlayerByUserId(info.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet -- granted next time they join
		end
		local d = Data.get(player)
		local t1 = os.clock()
		while not d and player.Parent and os.clock() - t1 < 15 do
			task.wait(0.25)
			d = Data.get(player)
		end
		if not d then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		d.Receipts = d.Receipts or {}
		if table.find(d.Receipts, info.PurchaseId) then
			return Enum.ProductPurchaseDecision.PurchaseGranted -- already given
		end
		for _, fn in ipairs(handlers) do
			local ok, handled = pcall(fn, player, info.ProductId)
			if not ok then
				warn("[Purchases] " .. tostring(handled))
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			if handled then
				remember(d, info.PurchaseId)
				Data.save(player)
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		warn("[Purchases] Unknown product " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

-- donations ---------------------------------------------------------------------------------
function Purchases.initDonations(R)
	Purchases.addHandler(function(player, productId)
		for _, don in ipairs(Config.Donations) do
			if don.ProductId ~= 0 and don.ProductId == productId then
				Data.addDonation(player, don.Robux)
				R.Notify:FireClient(player, "Thank you for donating R$ " .. don.Robux .. "!", Color3.fromRGB(255, 120, 200))
				R.Announce:FireAllClients(player.DisplayName .. " just donated R$ " .. don.Robux .. "!")
				ChatAnnounce.say(player.DisplayName .. " donated R$ " .. ChatAnnounce.commas(don.Robux) .. "! Thank you!", Color3.fromRGB(255, 120, 200))
				return true
			end
		end
		return false
	end)
	-- starting totals for the Most Donated board
	task.spawn(function()
		for name, amount in pairs(Config.DonationSeeds or {}) do
			local ok, id = pcall(function()
				return Players:GetUserIdFromNameAsync(name)
			end)
			if ok and id then
				Data.SeedByUserId[id] = amount
				local board = Data.Boards.Donated
				if board then
					pcall(function()
						board:UpdateAsync(tostring(id), function(old)
							return math.max(old or 0, amount)
						end)
					end)
				end
			end
		end
	end)
end

return Purchases
