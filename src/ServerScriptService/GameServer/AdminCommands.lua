-- AdminCommands (ModuleScript under GameServer)
-- Runs the ADMIN panel buttons. Every call checks Admin.isAdmin again.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Admin = require(script.Parent:WaitForChild("Admin"))
local AntiCheat = require(script.Parent:WaitForChild("AntiCheat"))
local Data = require(script.Parent:WaitForChild("Data"))
local Round = require(script.Parent:WaitForChild("Round"))
local Showcase = require(script.Parent:WaitForChild("Showcase"))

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

local function findSword(text)
	if type(text) ~= "string" or text == "" then
		return nil
	end
	text = string.lower(text)
	for _, s in ipairs(Config.SwordList) do
		if string.lower(s.Name) == text or string.lower(s.Id) == text then
			return s
		end
	end
	for _, s in ipairs(Config.SwordList) do
		if string.find(string.lower(s.Name), text, 1, true) then
			return s
		end
	end
	return nil
end

local function hum(p)
	return p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
end

local function root(p)
	return p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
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
			reply("Type an amount first")
			return
		end
		Data.addCoins(target, math.clamp(math.floor(n), -1e9, 1e9))
		reply("Gave $" .. math.floor(n) .. " to " .. target.Name)
	elseif cmd == "GiveSword" then
		local s = findSword(value)
		if not s then
			reply("Type a sword name in the box (e.g. Excalibur)")
			return
		end
		Data.addItem(target, s.Id)
		reply("Gave " .. s.Name .. " (" .. s.Rarity .. ") to " .. target.Name)
	elseif cmd == "Showcase" then
		Showcase.toggle(admin, R, Round, reply)
	elseif cmd == "ForceStart" then
		Round.forceStart()
		reply(if Round.phase() == "Waiting" then "Starting a round: vote for a mode and map!" else "A round is already running")
	elseif cmd == "EndRound" then
		Round.endRound()
		reply("Ending the round")
	elseif cmd == "Kill" then
		local h = hum(target)
		if h then
			h.Health = 0
		end
	elseif cmd == "Heal" then
		local h = hum(target)
		if h then
			h.Health = h.MaxHealth
		end
	elseif cmd == "God" then
		local h = hum(target)
		if h then
			h:SetAttribute("God", not h:GetAttribute("God"))
			reply("God mode " .. (if h:GetAttribute("God") then "ON" else "OFF") .. " for " .. target.Name)
		end
	elseif cmd == "Bring" then
		local a = root(admin)
		if a and root(target) and target ~= admin then
			AntiCheat.exempt(target, 2)
			target.Character:PivotTo(a.CFrame * CFrame.new(0, 0, -4))
		end
	elseif cmd == "Goto" then
		local t = root(target)
		if t and root(admin) and target ~= admin then
			AntiCheat.exempt(admin, 2)
			admin.Character:PivotTo(t.CFrame * CFrame.new(0, 0, 4))
		end
	elseif cmd == "Kick" then
		if target == admin or Admin.isAdmin(target) then
			reply("Type the name of someone who isn't an admin")
			return
		end
		target:Kick("Kicked by an admin")
	elseif cmd == "Announce" then
		if type(value) ~= "string" or value == "" then
			reply("Type a message in the box")
			return
		end
		local ok, filtered = pcall(function()
			return TextService:FilterStringAsync(string.sub(value, 1, 120), admin.UserId):GetNonChatStringForBroadcastAsync()
		end)
		if ok then
			R.Big:FireAllClients(filtered, Color3.fromRGB(255, 90, 90), "Announcement from " .. admin.Name)
		end
	end
end

return AdminCommands
