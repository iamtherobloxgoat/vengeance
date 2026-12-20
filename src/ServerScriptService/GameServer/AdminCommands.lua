-- AdminCommands (ModuleScript under GameServer)
-- Runs the buttons from the ADMIN panel. Every call checks Admin.isAdmin again.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Admin = require(script.Parent:WaitForChild("Admin"))
local Data = require(script.Parent:WaitForChild("Data"))
local Modes = require(script.Parent:WaitForChild("Modes"))

local AdminCommands = {}

local function findPlayer(text)
	if type(text) ~= "string" or text == "" then
		return nil
	end
	text = string.lower(text)
	for _, p in ipairs(Players:GetPlayers()) do
		if string.lower(p.Name) == text or string.lower(p.DisplayName) == text then
			return p
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if string.sub(string.lower(p.Name), 1, #text) == text or string.sub(string.lower(p.DisplayName), 1, #text) == text then
			return p
		end
	end
	return nil
end

local function root(p)
	return p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
end

local function hum(p)
	return p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
end

function AdminCommands.run(admin, R, cmd, targetName, value)
	if not Admin.isAdmin(admin) or type(cmd) ~= "string" then
		return
	end
	local target = findPlayer(targetName) or admin
	local function reply(text)
		R.Notify:FireClient(admin, text, Color3.fromRGB(255, 90, 90))
	end

	if cmd == "Coins" then
		local n = tonumber(value)
		if not n then
			return reply("Type an amount first")
		end
		Data.addCoins(target, math.clamp(math.floor(n), -1e9, 1e9))
		reply("Gave " .. math.floor(n) .. " coins to " .. target.Name)
	elseif cmd == "AllSwords" then
		for _, s in ipairs(Config.Swords) do
			if not s.Pass then
				Data.grant(target, s.Id)
			end
		end
		reply("Unlocked every sword for " .. target.Name)
	elseif cmd == "Kill" then
		local h = hum(target)
		if h then
			h.Health = 0
		end
		reply("Killed " .. target.Name)
	elseif cmd == "Heal" then
		local h = hum(target)
		if h then
			h.Health = h.MaxHealth
		end
		reply("Healed " .. target.Name)
	elseif cmd == "Bring" then
		local a, t = root(admin), root(target)
		if a and t and target ~= admin then
			target.Character:PivotTo(a.CFrame * CFrame.new(0, 0, -4))
		end
		reply("Brought " .. target.Name)
	elseif cmd == "Goto" then
		local a, t = root(admin), root(target)
		if a and t and target ~= admin then
			admin.Character:PivotTo(t.CFrame * CFrame.new(0, 0, 4))
		end
	elseif cmd == "God" then
		local h = hum(target)
		if h then
			h:SetAttribute("God", not h:GetAttribute("God"))
			reply("God mode " .. (if h:GetAttribute("God") then "ON" else "OFF") .. " for " .. target.Name)
		end
	elseif cmd == "Speed" then
		local h = hum(target)
		local n = tonumber(value) or Config.WalkSpeed
		if h then
			h.WalkSpeed = math.clamp(n, 0, 200)
		end
		reply(target.Name .. " speed = " .. math.clamp(n, 0, 200))
	elseif cmd == "Lobby" then
		Modes.toLobby(target)
	elseif cmd == "Kick" then
		if target == admin then
			return reply("Type someone else's name to kick")
		end
		if Admin.isAdmin(target) then
			return reply("You can't kick another admin")
		end
		target:Kick("Kicked by an admin")
		reply("Kicked " .. target.Name)
	elseif cmd == "Announce" then
		if type(value) ~= "string" or value == "" then
			return reply("Type a message in the amount box")
		end
		local text = string.sub(value, 1, 120)
		local ok, filtered = pcall(function()
			local result = game:GetService("TextService"):FilterStringAsync(text, admin.UserId)
			return result:GetNonChatStringForBroadcastAsync()
		end)
		if ok then
			R.Big:FireAllClients(filtered, Color3.fromRGB(255, 90, 90), "Announcement from " .. admin.Name)
		end
	elseif cmd == "EndRound" then
		Modes.endTeamRound()
		reply("Ended the team round")
	end
end

return AdminCommands
