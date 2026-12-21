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

local CHUNKY = Enum.Font.LuckiestGuy
local ROUND = Enum.Font.FredokaOne
local OUTLINE = Color3.fromRGB(14, 14, 24)

-- chunky outlined text (the cartoon game look)
local function chunky(parent, text, props)
	local stroke = props.Stroke or 2.5
	local clean = {}
	for k, v in pairs(props) do
		if k ~= "Stroke" then
			clean[k] = v
		end
	end
	local t = Ui.text(parent, text, clean)
	t.Font = props.Font or CHUNKY
	t.TextStrokeTransparency = 1
	if stroke > 0 then
		Ui.make("UIStroke", { Color = OUTLINE, Thickness = stroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = t })
	end
	return t
end

-- big round button: coloured label above, key letter inside, price below
local function roundButton(parent, label, key, color, xOffset, onClick)
	local holder = Ui.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, xOffset, 0, 0), Size = UDim2.new(0, 130, 0, 150), Parent = parent })
	local b = Ui.button(holder, "", color, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.new(0, 92, 0, 92), ZIndex = 2 }, onClick)
	b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	Ui.make("UIStroke", { Color = color:Lerp(Color3.new(0, 0, 0), 0.6), Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	Ui.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 185)), Parent = b })
	-- inner ring
	local ring = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -14, 1, -14), BackgroundTransparency = 1, ZIndex = 3, Parent = b })
	Ui.corner(ring, 100)
	Ui.make("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.75, Thickness = 2, Parent = ring })
	-- diagonal shine
	local shine = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.62, 0.42), Size = UDim2.new(0, 6, 0, 110), Rotation = 40, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35, ZIndex = 4, Parent = b })
	Ui.corner(shine, 3)
	b.ClipsDescendants = true
	chunky(b, key, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 50, 0, 50), TextColor3 = color:Lerp(Color3.new(0, 0, 0), 0.35), ZIndex = 5, Stroke = 0 })
	chunky(holder, label, { Size = UDim2.new(1, 0, 0, 30), TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.1), ZIndex = 6, Stroke = 3 })
	local price = chunky(holder, "", { Size = UDim2.new(1, 20, 0, 28), Position = UDim2.new(0, -10, 0, 118), TextColor3 = Color3.new(1, 1, 1), ZIndex = 6, Stroke = 3 })
	return holder, price
end

-- faint stars scattered on the card background
local function starfield(parent)
	local rng = Random.new(7)
	for _ = 1, 16 do
		local sz = rng:NextInteger(8, 22)
		local st = Ui.make("Frame", { Position = UDim2.new(rng:NextNumber(0.02, 0.95), 0, rng:NextNumber(0.05, 0.9), 0), Size = UDim2.new(0, sz, 0, sz), Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, Parent = parent })
		Ui.corner(st, 2)
	end
end

function CrateUi.build(gui, remotes, notify)
	local current = Config.Crates[1]
	local mode = nil -- nil, "near" or "browse"
	local busy = false
	local cardShown = true

	local root = Ui.make("Frame", { Name = "CrateStation", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = gui })

	-- the card ---------------------------------------------------------------------------------
	local CARD_Y, CARD_W, CARD_H = 92, 470, 268
	local card = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, CARD_Y), Size = UDim2.new(0, CARD_W, 0, CARD_H), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = root })
	Ui.corner(card, 20)
	Ui.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(44, 46, 120), Color3.fromRGB(22, 26, 62)), Parent = card })
	local border = Ui.make("UIStroke", { Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.new(1, 1, 1), Parent = card })
	local borderGrad = Ui.make("UIGradient", { Rotation = 45, Parent = border })
	starfield(card)
	local title = chunky(card, "", { Size = UDim2.new(1, -120, 0, 22), Position = UDim2.new(0, 16, 0, 10), TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2 })
	local grid = Ui.make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 36), Size = UDim2.new(1, -16, 1, -40), Parent = card })
	Ui.make("UIGridLayout", { CellSize = UDim2.new(0, 146, 0, 112), CellPadding = UDim2.new(0, 4, 0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })

	-- browse mode controls (top bar button): arrows + close
	local prevB = Ui.button(card, "<", Color3.fromRGB(30, 32, 80), { Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(1, -106, 0, 8), TextScaled = false, TextSize = 18, Font = CHUNKY })
	local nextB = Ui.button(card, ">", Color3.fromRGB(30, 32, 80), { Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(1, -74, 0, 8), TextScaled = false, TextSize = 18, Font = CHUNKY })
	local closeB = Ui.button(card, "", Color3.fromRGB(30, 32, 80), { Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(1, -40, 0, 8) })
	Ui.cross(closeB, 12, Color3.new(1, 1, 1))

	-- buttons ----------------------------------------------------------------------------------
	local buttons = Ui.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, CARD_Y + CARD_H - 4), Size = UDim2.new(0, 320, 0, 150), Parent = root })
	local keyboard = UserInputService.KeyboardEnabled
	local _, buy3Price = roundButton(buttons, "BUY 3", if keyboard then "Q" else "3", Color3.fromRGB(235, 60, 60), -78, function()
		CrateUi.buy3()
	end)
	local _, buy1Price = roundButton(buttons, "BUY 1", if keyboard then "E" else "1", Color3.fromRGB(55, 115, 245), 78, function()
		CrateUi.buy1()
	end)

	local toggle = Ui.button(root, "HIDE", Color3.fromRGB(26, 30, 66), { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.new(0, 110, 0, 40), TextScaled = false, TextSize = 22, Font = CHUNKY }, function()
		cardShown = not cardShown
		card.Visible = cardShown
		CrateUi.refreshToggle()
	end)
	toggle:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 12)
	function CrateUi.refreshToggle()
		toggle.Text = if cardShown then "HIDE" else "SHOW"
	end

	-- result overlay -----------------------------------------------------------------------------
	local overlay = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 560, 0, 300), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 30, Parent = gui })
	Ui.corner(overlay, 20)
	Ui.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(44, 46, 120), Color3.fromRGB(22, 26, 62)), Parent = overlay })
	local overlayBorder = Ui.make("UIStroke", { Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = overlay })
	local overlayStroke = {} -- setting .BackgroundColor3 recolours the border
	setmetatable(overlayStroke, { __newindex = function(_, _, v) overlayBorder.Color = v end })
	local stage = Ui.make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -20, 0, 140), Position = UDim2.new(0, 10, 0, 22), ZIndex = 31, Parent = overlay })
	local marker = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.new(0, 3, 0, 156), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 35, Visible = false, Parent = overlay })
	local resultTitle = chunky(overlay, "", { Size = UDim2.new(1, -20, 0, 30), Position = UDim2.new(0, 10, 0, 176), ZIndex = 32, Stroke = 2.5 })
	local resultSub = chunky(overlay, "", { Size = UDim2.new(1, -20, 0, 18), Position = UDim2.new(0, 10, 0, 210), Font = ROUND, ZIndex = 32, Stroke = 1.5 })
	local doneB = Ui.button(overlay, "NICE", Color3.fromRGB(55, 115, 245), { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(0, 150, 0, 40), TextScaled = false, TextSize = 18, Font = CHUNKY, ZIndex = 33, Visible = false }, function()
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
		-- border in the crate's colour (the top crates get a shimmering two-tone border)
		local second = if current.Id == "Divine" then Color3.fromRGB(255, 120, 220) elseif current.Id == "Celestial" then Color3.fromRGB(80, 230, 255) elseif current.Id == "Shadow" then Color3.fromRGB(255, 80, 200) else col:Lerp(Color3.new(1, 1, 1), 0.35)
		borderGrad.Color = ColorSequence.new(col, second)
		overlayStroke.BackgroundColor3 = col
		title.Text = string.upper(current.Name)
		title.TextColor3 = col:Lerp(Color3.new(1, 1, 1), 0.5)
		local have = owned()
		for i, id in ipairs(current.Pool) do
			local def = Config.getSword(id)
			local rc = Config.Rarities[def.Rarity].Color
			local hidden = (def.Rarity == "Godly" or def.Rarity == "Legendary") and not have[id]
			local cell = Ui.make("Frame", { BackgroundTransparency = 1, LayoutOrder = i, Parent = grid })
			chunky(cell, if hidden then "???" else def.Name, { Size = UDim2.new(1, -6, 0, 17), Position = UDim2.new(0, 3, 0, 0), Font = ROUND, TextColor3 = Color3.new(1, 1, 1), Stroke = 2 })
			local tile = Icons.sword(cell, def, UDim2.new(0, 110, 0, 70), UDim2.new(0.5, -55, 0, 17), false)
			tile.BackgroundTransparency = 1
			for _, c in ipairs(tile:GetChildren()) do
				if c:IsA("UIStroke") or (c:IsA("Frame") and not c:IsA("ViewportFrame")) then
					c:Destroy()
				end
			end
			local pill = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 89), Size = UDim2.new(0, 56, 0, 19), BackgroundColor3 = rc:Lerp(Color3.new(0, 0, 0), 0.55), Parent = cell })
			Ui.corner(pill, 6)
			chunky(pill, chance(def.Rarity), { Size = UDim2.new(1, -6, 1, -4), Position = UDim2.new(0, 3, 0, 2), Font = ROUND, TextColor3 = rc:Lerp(Color3.new(1, 1, 1), 0.25), Stroke = 1.5 })
		end
		buy1Price.Text = "$" .. commas(current.Price)
		buy3Price.Text = if current.ProductId ~= 0 then ("R$" .. current.Robux) else "SOON"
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
