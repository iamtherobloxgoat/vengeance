-- Trading (ModuleScript under GameServer)
-- Send a trade request from a player's profile -> they accept -> both add swords ->
-- both press READY -> 3 second countdown -> swords swap. Any change resets READY.
-- Only works in the lobby. The Classic Sword can't be traded.

local Players = game:GetService("Players")

local Data = require(script.Parent:WaitForChild("Data"))

local Trading = {}

local R
local trades = {} -- [Player] = trade
local requests = {} -- [target] = { [from] = expiresAt }
local MAX_ITEMS = 8

local function inLobby(p)
	return not p:GetAttribute("InRound")
end

local function itemInfo(player, uid)
	local it = Data.item(player, uid)
	return it and { u = uid, s = it.s, x = it.x } or nil
end

local function push(t)
	for _, me in ipairs({ t.a, t.b }) do
		local other = if me == t.a then t.b else t.a
		local mine, theirs = {}, {}
		for _, uid in ipairs(t.offer[me]) do
			local info = itemInfo(me, uid)
			if info then
				table.insert(mine, info)
			end
		end
		for _, uid in ipairs(t.offer[other]) do
			local info = itemInfo(other, uid)
			if info then
				table.insert(theirs, info)
			end
		end
		R.TradeUpdate:FireClient(me, {
			partner = other.Name,
			mine = mine,
			theirs = theirs,
			myReady = t.ready[me] == true,
			theirReady = t.ready[other] == true,
			countdown = t.countdown,
		})
	end
end

local function close(t, reason)
	for _, p in ipairs({ t.a, t.b }) do
		if trades[p] == t then
			trades[p] = nil
			if p.Parent then
				R.TradeUpdate:FireClient(p, nil, reason)
			end
		end
	end
end

local function resetReady(t)
	t.ready = {}
	t.countdown = nil
	t.token += 1
end

function Trading.request(from, target)
	if typeof(target) ~= "Instance" or not target:IsA("Player") or target == from or not target.Parent then
		return
	end
	if trades[from] or trades[target] then
		R.Notify:FireClient(from, "One of you is already trading", Color3.fromRGB(255, 90, 90))
		return
	end
	if not inLobby(from) or not inLobby(target) then
		R.Notify:FireClient(from, "You can only trade in the lobby", Color3.fromRGB(255, 90, 90))
		return
	end
	-- they already asked us? then this counts as accepting
	if requests[from] and requests[from][target] and requests[from][target] > os.clock() then
		Trading.respond(from, target, true)
		return
	end
	requests[target] = requests[target] or {}
	requests[target][from] = os.clock() + 20
	R.TradeIncoming:FireClient(target, from)
	R.Notify:FireClient(from, "Trade request sent to " .. target.Name, Color3.new(1, 1, 1))
end

function Trading.respond(target, from, accept)
	if typeof(from) ~= "Instance" or not from:IsA("Player") then
		return
	end
	local list = requests[target]
	if not list or not list[from] or list[from] < os.clock() then
		return
	end
	list[from] = nil
	if not accept then
		R.Notify:FireClient(from, target.Name .. " declined your trade", Color3.fromRGB(255, 90, 90))
		return
	end
	if trades[from] or trades[target] or not from.Parent or not inLobby(from) or not inLobby(target) then
		return
	end
	local t = { a = from, b = target, offer = { [from] = {}, [target] = {} }, ready = {}, token = 0 }
	trades[from] = t
	trades[target] = t
	push(t)
end

function Trading.action(player, action, uid)
	local t = trades[player]
	if not t then
		return
	end
	if action == "cancel" then
		close(t, player.Name .. " cancelled the trade")
		return
	end
	if not inLobby(t.a) or not inLobby(t.b) then
		close(t, "Trade cancelled (a round started)")
		return
	end
	local offer = t.offer[player]
	if action == "add" and type(uid) == "string" then
		local it = Data.item(player, uid)
		if it and not it.l and not table.find(offer, uid) and #offer < MAX_ITEMS then
			table.insert(offer, uid)
			resetReady(t)
		end
	elseif action == "remove" and type(uid) == "string" then
		local i = table.find(offer, uid)
		if i then
			table.remove(offer, i)
			resetReady(t)
		end
	elseif action == "ready" then
		t.ready[player] = not t.ready[player]
		if not t.ready[player] then
			t.countdown = nil
			t.token += 1
		end
		if t.ready[t.a] and t.ready[t.b] then
			t.token += 1
			local token = t.token
			t.countdown = 3
			push(t)
			task.spawn(function()
				for n = 3, 1, -1 do
					t.countdown = n
					push(t)
					task.wait(1)
					if t.token ~= token or trades[t.a] ~= t then
						return
					end
				end
				if #t.offer[t.a] == 0 and #t.offer[t.b] == 0 then
					close(t, "Nothing was traded")
					return
				end
				local ok = Data.swap(t.a, t.offer[t.a], t.b, t.offer[t.b])
				close(t, if ok then "Trade complete!" else "Trade failed, nothing changed")
				if ok then
					task.spawn(Data.save, t.a)
					task.spawn(Data.save, t.b)
				end
			end)
			return
		end
	end
	push(t)
end

function Trading.cancelFor(player, reason)
	local t = trades[player]
	if t then
		close(t, reason)
	end
end

function Trading.init(remotes)
	R = remotes
	Players.PlayerRemoving:Connect(function(p)
		Trading.cancelFor(p, p.Name .. " left the game")
		requests[p] = nil
	end)
end

return Trading
