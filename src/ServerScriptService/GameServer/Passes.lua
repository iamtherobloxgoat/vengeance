-- Passes (ModuleScript under GameServer)
-- Game pass ownership, mirrored to attributes ("Pass_VIP" = true) so the client can read it.
-- Admins own every pass.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Admin = require(script.Parent:WaitForChild("Admin"))
local ChatAnnounce = require(script.Parent:WaitForChild("ChatAnnounce"))

local Passes = {}

local owned = {} -- [Player] = { [key] = true }

local function ownsOnRoblox(player, key)
	if Config.TestPassesInStudio and RunService:IsStudio() then
		return true
	end
	local pass = Config.Passes[key]
	if not pass or pass.Id == 0 then
		return false
	end
	local ok, result = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
	end)
	return ok and result == true
end

local function give(player, key)
	owned[player] = owned[player] or {}
	owned[player][key] = true
	player:SetAttribute("Pass_" .. key, true)
	if key == "VIP" and player.Character then
		Passes.applyCharacter(player, player.Character)
	end
end

function Passes.load(player)
	owned[player] = {}
	local admin = Admin.isAdmin(player)
	for key in pairs(Config.Passes) do
		if admin or ownsOnRoblox(player, key) then
			give(player, key)
		end
	end
end

function Passes.has(player, key)
	return owned[player] ~= nil and owned[player][key] == true
end

function Passes.coinMultiplier(player)
	local m = 1
	if Passes.has(player, "DoubleCoins") then
		m *= 2
	end
	if Passes.has(player, "VIP") then
		m *= 1.25
	end
	return m
end

function Passes.applyCharacter(player, character)
	if not Passes.has(player, "VIP") then
		return
	end
	local head = character:WaitForChild("Head", 5)
	if not head or head:FindFirstChild("VipTag") then
		return
	end
	local tag = Instance.new("BillboardGui")
	tag.Name = "VipTag"
	tag.Size = UDim2.new(2.4, 0, 0.8, 0)
	tag.StudsOffset = Vector3.new(0, 2.4, 0)
	tag.MaxDistance = 70
	tag.PlayerToHideFrom = player
	tag.Parent = head
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
	t.Text = "VIP"
	t.Font = Enum.Font.BuilderSansExtraBold
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(40, 25, 0)
	t.Parent = tag
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = t
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
	if not bought then
		return
	end
	for key, pass in pairs(Config.Passes) do
		if pass.Id ~= 0 and pass.Id == passId then
			give(player, key)
			ChatAnnounce.say(player.DisplayName .. " bought the " .. pass.Name .. " pass!", Color3.fromRGB(255, 205, 60))
		end
	end
end)

Players.PlayerRemoving:Connect(function(p)
	owned[p] = nil
end)

return Passes
