-- CrateUi (ModuleScript under ClientMain)
-- Walk onto a crate's stage in the lobby and its card appears: the 5 swords inside with their
-- pictures and chances (Legendary and Godly show "???" until you own them), and two buttons:
-- Open 1 (coins, key E) and Open 3 (Robux, key Q). Hide/Show folds the card away.
-- The crate button in the top bar opens the same card anywhere, with arrows to flip through crates.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Icons = require(script.Parent:WaitForChild("Icons"))

local CrateUi = {}

local player = Players.LocalPlayer

local function commas(n)
	local s = tostring(n)
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function chance(r)
	local c = Config.Rarities[r].Chance
	if player:GetAttribute("Pass_Lucky") then
		c = if r == "Godly" then c * 2 elseif r == "Legendary" then c * 1.5 else c
	end
	return (if c < 10 then string.format("%.1f", c) else tostring(math.floor(c + 0.5))) .. "%"
end

local function randomRarity()
	local total = 0
	for _, r in ipairs(Config.RarityOrder) do
		total += Config.Rarities[r].Chance
	end
	local roll = math.random() * total
	for _, r in ipairs(Config.RarityOrder) do
		roll -= Config.Rarities[r].Chance
		if roll <= 0 then
			return r
		end
	end
	return "Common"
end

local function owned()
	local set = {}
	local ok, list = pcall(function()
		return HttpService:JSONDecode(player:GetAttribute("Inventory") or "[]")
	end)
	if ok then
		for _, it in ipairs(list) do
			set[it.s] = true
		end
	end
	return set
end

-- a flat, wide action button: optional keycap on the left, label in the middle
local function actionButton(parent, xScale, color, textColor, key, onClick)
	local b = Ui.button(parent, "", color, { Position = UDim2.new(xScale, if xScale > 0 then 5 else 0, 0, 0), Size = UDim2.new(0.5, -5, 1, 0) }, onClick)
	local label = Ui.text(b, "", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -70, 0, 18), Font = Ui.Fonts.Heavy, TextColor3 = textColor })
	if key then
		local cap = Ui.make("TextLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.new(0, 24, 0, 24), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.82, Text = key, TextScaled = false, TextSize = 13, Font = Ui.Fonts.Heavy, TextColor3 = textColor, Parent = b })
		Ui.corner(cap, 6)
	end
	return b, label
end

function CrateUi.build(gui, remotes, notify)
	local current = Config.Crates[1]
	local mode = nil -- nil, "near" or "browse"
	local busy = false
	local cardShown = true

	local root = Ui.make("Frame", { Name = "CrateStation", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = gui })

	-- the card ---------------------------------------------------------------------------------
	local CARD_Y, CARD_W, CARD_H = 84, 540, 214
	local card = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, CARD_Y), Size = UDim2.new(0, CARD_W, 0, CARD_H), BackgroundColor3 = Ui.Colors.Panel, BackgroundTransparency = 0.04, Parent = root })
	Ui.corner(card, 12)
	Ui.stroke(card)
	local accent = Ui.make("Frame", { Position = UDim2.new(0, 18, 0, 0), Size = UDim2.new(0, 44, 0, 3), Parent = card })
	Ui.corner(accent, 2)
	local title = Ui.text(card, "", { Size = UDim2.new(1, -150, 0, 22), Position = UDim2.new(0, 18, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, Font = Ui.Fonts.Heavy, TextColor3 = Ui.Colors.Text })
	local subtitle = Ui.text(card, "", { Size = UDim2.new(1, -150, 0, 15), Position = UDim2.new(0, 18, 0, 38), TextXAlignment = Enum.TextXAlignment.Left, Font = Ui.Fonts.Medium, TextColor3 = Ui.Colors.Dim })
	local grid = Ui.make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 16, 0, 66), Size = UDim2.new(1, -32, 0, 134), Parent = card })
	Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })

	-- browse mode controls (top bar button): arrows + close
	local prevB = Ui.button(card, "<", Ui.Colors.Panel2, { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -114, 0, 14), TextScaled = false, TextSize = 16, Font = Ui.Fonts.Heavy, TextColor3 = Ui.Colors.Dim })
	local nextB = Ui.button(card, ">", Ui.Colors.Panel2, { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -80, 0, 14), TextScaled = false, TextSize = 16, Font = Ui.Fonts.Heavy, TextColor3 = Ui.Colors.Dim })
	local closeB = Ui.button(card, "", Ui.Colors.Panel2, { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -46, 0, 14) })
	Ui.cross(closeB, 12, Ui.Colors.Dim)

	-- buttons ----------------------------------------------------------------------------------
	local buttons = Ui.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, CARD_Y + CARD_H + 10), Size = UDim2.new(0, CARD_W, 0, 48), Parent = root })
	local keyboard = UserInputService.KeyboardEnabled
	local _, buy1Label = actionButton(buttons, 0, Color3.fromRGB(238, 239, 242), Color3.fromRGB(20, 21, 26), if keyboard then "E" else nil, function()
		CrateUi.buy1()
	end)
	local _, buy3Label = actionButton(buttons, 0.5, Ui.Colors.Green, Color3.new(1, 1, 1), if keyboard then "Q" else nil, function()
		CrateUi.buy3()
	end)

	local toggle = Ui.button(root, "Hide", Ui.Colors.Panel, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, CARD_W / 2, 0, CARD_Y - 6), Size = UDim2.new(0, 64, 0, 26), BackgroundTransparency = 0.1, TextScaled = false, TextSize = 13, Font = Ui.Fonts.Bold, TextColor3 = Ui.Colors.Dim }, function()
		cardShown = not cardShown
		card.Visible = cardShown
		CrateUi.refreshToggle()
	end)
	Ui.stroke(toggle)
	function CrateUi.refreshToggle()
		toggle.Text = if cardShown then "Hide" else "Show"
	end

	-- result overlay -----------------------------------------------------------------------------
	local overlay = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 560, 0, 300), BackgroundColor3 = Ui.Colors.Panel, Visible = false, ZIndex = 30, Parent = gui })
	Ui.corner(overlay, 12)
	Ui.stroke(overlay)
	local overlayStroke = Ui.make("Frame", { Position = UDim2.new(0, 18, 0, 0), Size = UDim2.new(0, 44, 0, 3), ZIndex = 31, Parent = overlay }) -- accent strip
	Ui.corner(overlayStroke, 2)
	local stage = Ui.make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -20, 0, 140), Position = UDim2.new(0, 10, 0, 22), ZIndex = 31, Parent = overlay })
	local marker = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.new(0, 3, 0, 156), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 35, Visible = false, Parent = overlay })
	local resultTitle = Ui.text(overlay, "", { Size = UDim2.new(1, -20, 0, 30), Position = UDim2.new(0, 10, 0, 176), Font = Ui.Fonts.Heavy, ZIndex = 32 })
	local resultSub = Ui.text(overlay, "", { Size = UDim2.new(1, -20, 0, 18), Position = UDim2.new(0, 10, 0, 208), Font = Ui.Fonts.Bold, ZIndex = 32 })
	local doneB = Ui.button(overlay, "Nice", Ui.Colors.Panel3, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(0, 150, 0, 40), TextScaled = false, TextSize = 18, Font = Ui.Fonts.Heavy, ZIndex = 33, Visible = false }, function()
		overlay.Visible = false
	end)

	local function lift(t, z)
		t.ZIndex = z
		for _, d in ipairs(t:GetDescendants()) do
			if d:IsA("GuiObject") then
				d.ZIndex = z + 1
			end
		end
	end

	-- render the card for the current crate ------------------------------------------------------
	local function render()
		for _, c in ipairs(grid:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local col = current.Color
		accent.BackgroundColor3 = col
		overlayStroke.BackgroundColor3 = col
		title.Text = current.Name
		subtitle.Text = "Godly chance " .. chance("Godly")
		local have = owned()
		for i, id in ipairs(current.Pool) do
			local def = Config.getSword(id)
			local rc = Config.Rarities[def.Rarity].Color
			local hidden = (def.Rarity == "Godly" or def.Rarity == "Legendary") and not have[id]
			local slot = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, Size = UDim2.new(0, 92, 1, 0), LayoutOrder = i, Parent = grid })
			Ui.corner(slot, 10)
			local tile = Icons.sword(slot, def, UDim2.new(1, 0, 0, 76), UDim2.new(0, 0, 0, 0), hidden)
			tile.BackgroundTransparency = 1
			local st = tile:FindFirstChildOfClass("UIStroke")
			if st then
				st:Destroy()
			end
			local bar = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.new(0, 28, 0, 2), BackgroundColor3 = rc, Parent = slot })
			Ui.corner(bar, 1)
			Ui.text(slot, if hidden then "???" else def.Name, { Size = UDim2.new(1, -10, 0, 14), Position = UDim2.new(0, 5, 0, 88), Font = Ui.Fonts.Bold, TextColor3 = if hidden then Ui.Colors.Dim else Ui.Colors.Text, TextTruncate = Enum.TextTruncate.AtEnd })
			Ui.text(slot, chance(def.Rarity), { Size = UDim2.new(1, -10, 0, 13), Position = UDim2.new(0, 5, 0, 108), Font = Ui.Fonts.Medium, TextColor3 = rc })
		end
		buy1Label.Text = "Open 1  ·  " .. commas(current.Price) .. " coins"
		buy3Label.Text = if current.ProductId ~= 0 then ("Open 3  ·  R$ " .. current.Robux) else "Open 3  ·  soon"
		local browse = mode == "browse"
		prevB.Visible, nextB.Visible, closeB.Visible = browse, browse, browse
	end

	local function setMode(m, crate)
		mode = m
		if crate then
			current = crate
		end
		root.Visible = m ~= nil
		if m then
			cardShown = true
			card.Visible = true
			CrateUi.refreshToggle()
			render()
		end
	end

	local function step(dir)
		for i, c in ipairs(Config.Crates) do
			if c == current then
				current = Config.Crates[(i - 1 + dir) % #Config.Crates + 1]
				break
			end
		end
		render()
	end
	prevB.Activated:Connect(function()
		step(-1)
	end)
	nextB.Activated:Connect(function()
		step(1)
	end)
	closeB.Activated:Connect(function()
		setMode(nil)
	end)

	-- opening ----------------------------------------------------------------------------------
	local function showResult(results)
		local names = {}
		local best = results[1]
		for _, r in ipairs(results) do
			local d = Config.getSword(r.sword)
			table.insert(names, d.Name)
			if Config.Rarities[d.Rarity].Order > Config.Rarities[Config.getSword(best.sword).Rarity].Order then
				best = r
			end
		end
		local bd = Config.getSword(best.sword)
		local rc = Config.Rarities[bd.Rarity].Color
		resultTitle.Text = if #results == 1 then bd.Name else table.concat(names, "  ·  ")
		resultTitle.TextColor3 = if #results == 1 then rc else Color3.new(1, 1, 1)
		resultSub.Text = if #results == 1 then (bd.Rarity .. "  ·  " .. (bd.KillName or "")) else ("Best: " .. bd.Name .. " (" .. bd.Rarity .. ")")
		resultSub.TextColor3 = rc
		doneB.Visible = true
		render()
	end

	local function reveal(crate, res)
		busy = true
		for _, c in ipairs(stage:GetChildren()) do
			c:Destroy()
		end
		overlayStroke.BackgroundColor3 = crate.Color
		resultTitle.Text = ""
		resultSub.Text = ""
		doneB.Visible = false
		overlay.Visible = true
		if #res.results == 1 then
			marker.Visible = true
			local result = Config.getSword(res.results[1].sword)
			local CELL, COUNT, WIN = 112, 30, 25
			local reel = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, COUNT * CELL, 1, 0), ZIndex = 31, Parent = stage })
			for i = 1, COUNT do
				local def = if i == WIN then result else Config.getSword(crate.Id .. "_" .. randomRarity())
				local t = Icons.sword(reel, def, UDim2.new(0, CELL - 10, 0, 130), UDim2.new(0, (i - 1) * CELL + 5, 0, 5))
				lift(t, 32)
			end
			local width = 540
			local target = -((WIN - 1) * CELL + CELL / 2 - width / 2) + math.random(-30, 30)
			local tw = TweenService:Create(reel, TweenInfo.new(4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0, target, 0, 0) })
			tw:Play()
			tw.Completed:Wait()
		else
			marker.Visible = false
			local holder = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 31, Parent = stage })
			Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 16), Parent = holder })
			for _, r in ipairs(res.results) do
				local cell = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 130, 1, 0), ZIndex = 31, Parent = holder })
				local t = Icons.sword(cell, Config.getSword(r.sword), UDim2.new(0, 130, 0, 134), UDim2.new(0, 0, 0, 2))
				lift(t, 32)
				local sc = Ui.make("UIScale", { Scale = 0.2, Parent = t })
				TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				task.wait(0.45)
			end
		end
		showResult(res.results)
		busy = false
	end

	function CrateUi.buy1()
		if busy or not mode then
			return
		end
		busy = true
		local crate = current
		local ok, res = pcall(function()
			return remotes.OpenCrate:InvokeServer(crate.Id)
		end)
		busy = false
		if not ok or not res or not res.ok then
			notify(res and res.msg or "Couldn't open the crate", Ui.Colors.Red)
			return
		end
		reveal(crate, res)
	end

	function CrateUi.buy3()
		if busy or not mode then
			return
		end
		if current.ProductId ~= 0 then
			MarketplaceService:PromptProductPurchase(player, current.ProductId)
		else
			notify("BUY 3 with Robux is coming soon", Ui.Colors.Dim)
		end
	end

	function CrateUi.browse()
		if mode == "browse" then
			setMode(nil)
		else
			setMode("browse", current)
		end
	end

	-- BUY 3 bought with Robux: the server sends the 3 swords
	remotes.CrateResult.OnClientEvent:Connect(function(crateId, results)
		local crate = Config.getCrate(crateId)
		if crate then
			task.spawn(reveal, crate, { ok = true, results = results })
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not root.Visible then
			return
		end
		if input.KeyCode == Enum.KeyCode.Q then
			CrateUi.buy3()
		elseif input.KeyCode == Enum.KeyCode.E then
			CrateUi.buy1()
		end
	end)

	player.AttributeChanged:Connect(function(name)
		if root.Visible and (name == "Inventory" or name == "Pass_Lucky") then
			render()
		end
	end)

	-- show the card while standing on a crate's stage
	task.spawn(function()
		while true do
			task.wait(0.15)
			if mode ~= "browse" then
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local found = nil
				if hrp then
					for _, s in ipairs(CollectionService:GetTagged("CrateStation")) do
						local off = hrp.Position - s.Position
						if Vector2.new(off.X, off.Z).Magnitude < 8.5 and math.abs(off.Y) < 7 then
							found = Config.getCrate(s:GetAttribute("CrateId"))
							break
						end
					end
				end
				if found and (mode ~= "near" or found ~= current) then
					setMode("near", found)
				elseif not found and mode == "near" then
					setMode(nil)
				end
			end
		end
	end)

	return root
end

return CrateUi
