-- Admin (ModuleScript under GameServer)
-- Who is an admin: the game's owner (or top group rank) plus Config.Admins.
-- Every admin command is checked again here on the server, so a hacked client can't use the panel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))

local Admin = {}

local cache = {}

local function check(player)
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then
		return true
	end
	if game.CreatorType == Enum.CreatorType.Group and game.CreatorId > 0 then
		local ok, rank = pcall(function()
			return player:GetRankInGroup(game.CreatorId)
		end)
		if ok and rank >= (Config.Admins.GroupRank or 255) then
			return true
		end
	end
	if table.find(Config.Admins.UserIds, player.UserId) then
		return true
	end
	local name = string.lower(player.Name)
	for _, n in ipairs(Config.Admins.Usernames) do
		if string.lower(n) == name then
			return true
		end
	end
	return false
end

function Admin.isAdmin(player)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return false
	end
	local v = cache[player]
	if v == nil then
		v = check(player)
		cache[player] = v
		player:SetAttribute("IsAdmin", v)
	end
	return v
end

Players.PlayerRemoving:Connect(function(p)
	cache[p] = nil
end)

return Admin
