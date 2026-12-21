-- Leaderboards (ModuleScript under GameServer)
-- Fills the lobby boards (top WINS, TIME, KILLS and MOST DONATED) from OrderedDataStores every minute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Data = require(script.Parent:WaitForChild("Data"))
local Lobby = require(script.Parent:WaitForChild("Lobby"))

local Leaderboards = {}

local names = {}

local function nameOf(userId)
	if names[userId] then
		return names[userId]
	end
	local ok, n = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	names[userId] = if ok then n else ("User " .. userId)
	return names[userId]
end

local function fmt(stat, v)
	if stat == "Time" then
		local h = v // 3600
		local m = (v % 3600) // 60
		return if h > 0 then string.format("%dh %dm", h, m) else string.format("%dm", m)
	end
	local str = tostring(v)
	str = (str:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
	if stat == "Donated" then
		return "R$ " .. str
	end
	return str
end

local function refresh()
	for stat, store in pairs(Data.Boards) do
		local ok, pages = pcall(function()
			return store:GetSortedAsync(false, 10, 1) -- 1 and up only, so old 0 entries never show
		end)
		if ok and pages then
			local entries = {}
			for _, e in ipairs(pages:GetCurrentPage()) do
				local id = tonumber(e.key)
				if id then
					table.insert(entries, { id = id, name = nameOf(id), value = fmt(stat, e.value) })
				end
			end
			Lobby.setBoard(stat, entries)
		end
	end
end

function Leaderboards.start()
	task.spawn(function()
		task.wait(5)
		while true do
			refresh()
			task.wait(Config.LeaderboardRefresh)
		end
	end)
end

return Leaderboards
