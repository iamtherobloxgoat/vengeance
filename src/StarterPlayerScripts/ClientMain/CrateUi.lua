-- CrateUi (ModuleScript under ClientMain)
-- Walk onto a crate's stage in the lobby and its card appears: the 5 swords inside with their
-- pictures and chances (Legendary and Godly show "???" until you own them), and two round buttons:
-- BUY 3 (Robux, key Q) and BUY 1 (coins, key E). SHOW/HIDE folds the card away.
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
local RED = Color3.fromRGB(232, 64, 64)
local BLUE = Color3.fromRGB(60, 120, 245)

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

-- a big round button with a label above and the price below
local function roundButton(parent, label, key, color, xOffset, onClick)
	local holder = Ui.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, xOffset, 0, 0), Size = UDim2.new(0, 120, 0, 136), Parent = parent })
	Ui.text(holder, label, {
		Size = UDim2.new(1, 0, 0, 30),
		Font = Ui.Fonts.Heavy,
		TextColor3 = color,
		TextStrokeTransparency = 0,
		TextStrokeColor3 = Color3.fromRGB(16, 16, 22),
	})
	local b = Ui.button(holder, "", color, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30), Size = UDim2.new(0, 82, 0, 82) }, onClick)
	b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	Ui.make("UIStroke", { Color = color:Lerp(Color3.new(0, 0, 0), 0.55), Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	Ui.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)), Parent = b })
	local keyText = Ui.text(b, key, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 44, 0, 44), Font = Ui.Fonts.Heavy, TextColor3 = color:Lerp(Color3.new(0, 0, 0), 0.45) })
	local price = Ui.text(holder, "", {
		Size = UDim2.new(1, 20, 0, 24),
		Position = UDim2.new(0, -10, 0, 112),
		Font = Ui.Fonts.Heavy,
		TextStrokeTransparency = 0,
		TextStrokeColor3 = Color3.fromRGB(16, 16, 22),
	})
	return holder, price, keyText
end

function CrateUi.build(gui, remotes, notify)
	local current = Config.Crates[1]
	local mode = nil -- nil, "near" or "browse"
	local busy = false
	local cardShown = true

	local root = Ui.make("Frame", { Name = "CrateStation", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = gui })

	-- the card ---------------------------------------------------------------------------------
	local card = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92), Size = UDim2.new(0, 480, 0, 262), BackgroundColor3 = Color3.fromRGB(20, 22, 34), BackgroundTransparency = 0.06, Parent = root })
	Ui.corner(card, 18)
	local cardStroke = Ui.make("UIStroke", { Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card })
	local cardGrad = Ui.make("UIGradient", { Rotation = 90, Parent = card })
	local title = Ui.text(card, "", { Size = UDim2.new(1, -110, 0, 22), Position = UDim2.new(0, 18, 0, 12), TextXAlignment = Enum.TextXAlignment.Left, Font = Ui.Fonts.Heavy })
	local grid = Ui.make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 40), Size = UDim2.new(1, -20, 1, -48), Parent = card })
	Ui.make("UIGridLayout", { CellSize = UDim2.new(0, 146, 0, 104), CellPadding = UDim2.new(0, 6, 0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })

	-- browse mode controls (top bar button): arrows + close
	local prevB = Ui.button(card, "<", Ui.Colors.Panel2, { Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(1, -104, 0, 9), TextScaled = false, TextSize = 18, Font = Ui.Fonts.Heavy })
	local nextB = Ui.button(card, ">", Ui.Colors.Panel2, { Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(1, -72, 0, 9), TextScaled = false, TextSize = 18, Font = Ui.Fonts.Heavy })
	local closeB = Ui.button(card, "", Ui.Colors.Panel2, { Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(1, -38, 0, 9) })
	Ui.cross(closeB, 12, Ui.Colors.Dim)

	-- buttons ----------------------------------------------------------------------------------
	local buttons = Ui.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 362), Size = UDim2.new(0, 300, 0, 140), Parent = root })
	local keyboard = UserInputService.KeyboardEnabled
	local buy3, buy3Price = roundButton(buttons, "BUY 3", if keyboard then "Q" else "3", RED, -72, function()
		CrateUi.buy3()
	end)
	local buy1, buy1Price = roundButton(buttons, "BUY 1", if keyboard then "E" else "1", BLUE, 72, function()
		CrateUi.buy1()
	end)
	local _ = buy3
	local _2 = buy1

	local toggle = Ui.button(root, "HIDE", Ui.Colors.Panel, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.new(0, 96, 0, 38), BackgroundTransparency = 0.1, TextScaled = false, TextSize = 18, Font = Ui.Fonts.Heavy }, function()
		cardShown = not cardShown
		card.Visible = cardShown
		CrateUi.refreshToggle()
	end)
	Ui.stroke(toggle)
	function CrateUi.refreshToggle()
		toggle.Text = if cardShown then "HIDE" else "SHOW"
	end

	-- result overlay -----------------------------------------------------------------------------
	local overlay = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 560, 0, 300), BackgroundColor3 = Color3.fromRGB(20, 22, 34), Visible = false, ZIndex = 30, Parent = gui })
	Ui.corner(overlay, 18)
	local overlayStroke = Ui.make("UIStroke", { Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = overlay })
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
		cardStroke.Color = col
		overlayStroke.Color = col
		cardGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 210))
		title.Text = current.Name
		title.TextColor3 = col:Lerp(Color3.new(1, 1, 1), 0.4)
		local have = owned()
		for i, id in ipairs(current.Pool) do
			local def = Config.getSword(id)
			local rc = Config.Rarities[def.Rarity].Color
			local hidden = (def.Rarity == "Godly" or def.Rarity == "Legendary") and not have[id]
			local cell = Ui.make("Frame", { BackgroundTransparency = 1, LayoutOrder = i, Parent = grid })
			Ui.text(cell, if hidden then "???" else def.Name, { Size = UDim2.new(1, 0, 0, 16), Font = Ui.Fonts.Heavy, TextStrokeTransparency = 0.3 })
			local tile = Icons.sword(cell, def, UDim2.new(0, 120, 0, 64), UDim2.new(0.5, -60, 0, 16), hidden)
			tile.BackgroundTransparency = 1
			local st = tile:FindFirstChildOfClass("UIStroke")
			if st then
				st:Destroy()
			end
			local pill = Ui.make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 82), Size = UDim2.new(0, 58, 0, 18), BackgroundColor3 = rc:Lerp(Color3.new(0, 0, 0), 0.3), Text = chance(def.Rarity), TextScaled = false, TextSize = 12, Font = Ui.Fonts.Heavy, TextColor3 = Color3.new(1, 1, 1), Parent = cell })
			Ui.corner(pill, 9)
		end
		buy1Price.Text = commas(current.Price) .. " coins"
		buy1Price.TextColor3 = Ui.Colors.Gold
		buy3Price.Text = if current.ProductId ~= 0 then ("R$ " .. current.Robux) else "soon"
		buy3Price.TextColor3 = Color3.new(1, 1, 1)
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
		overlayStroke.Color = crate.Color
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
