-- CrateUi (ModuleScript under ClientMain)
-- The CRATES window (also opened from the chests in the lobby): the 5 swords inside with their
-- real 3D pictures and chances, BUY 1 / BUY 3, a spinning reel for one and a reveal for three.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Icons = require(script.Parent:WaitForChild("Icons"))

local CrateUi = {}

local player = Players.LocalPlayer
local BLUE = Color3.fromRGB(58, 98, 210)
local RED = Ui.Colors.Green -- Robux buttons are green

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

local function pill(parent, text, color, pos, size)
	local p = Ui.make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = pos,
		Size = size,
		BackgroundColor3 = color,
		Text = text,
		Font = Enum.Font.BuilderSansBold,
		TextColor3 = Color3.new(1, 1, 1),
		Parent = parent,
	})
	Ui.corner(p, 20)
	Ui.pad(p, 2)
	return p
end

local function bigButton(parent, label, price, color, pos, onClick)
	local b = Ui.button(parent, "", color, { Size = UDim2.new(0, 170, 0, 54), Position = pos, AnchorPoint = Vector2.new(0.5, 0) }, onClick)
	b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 8)
	Ui.text(b, label, { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.new(0, 8, 0, 5), Font = Enum.Font.BuilderSansExtraBold })
	Ui.text(b, price, { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 8, 0, 30), Font = Enum.Font.BuilderSansBold, TextColor3 = Color3.fromRGB(225, 228, 235) })
	return b
end

function CrateUi.build(gui, remotes, notify)
	local frame, body = Ui.window(gui, "CRATES", UDim2.new(0, 740, 0, 430))
	local list = Ui.make("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.new(0, 190, 1, 0), ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = body })
	Ui.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local right = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, Position = UDim2.new(0, 200, 0, 0), Size = UDim2.new(1, -200, 1, 0), Parent = body })
	Ui.corner(right, 10)
	local content = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = right })

	local current = Config.Crates[1]
	local crateButtons = {}
	local busy = false

	-- result overlay
	local overlay = Ui.make("Frame", { Visible = false, BackgroundColor3 = Color3.fromRGB(16, 20, 42), Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = right })
	Ui.corner(overlay, 10)
	local stage = Ui.make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -20, 0, 130), Position = UDim2.new(0, 10, 0, 50), ZIndex = 21, Parent = overlay })
	local resultTitle = Ui.text(overlay, "", { Size = UDim2.new(1, -20, 0, 30), Position = UDim2.new(0, 10, 0, 196), Font = Enum.Font.BuilderSansExtraBold, ZIndex = 22 })
	local resultSub = Ui.text(overlay, "", { Size = UDim2.new(1, -20, 0, 18), Position = UDim2.new(0, 10, 0, 230), Font = Enum.Font.BuilderSansBold, ZIndex = 22 })
	local marker = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.new(0, 3, 0, 142), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 25, Visible = false, Parent = overlay })
	local againButton = Ui.button(overlay, "OPEN MORE", BLUE, { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.new(0, 160, 0, 42), Position = UDim2.new(0.5, -90, 1, -16), Font = Enum.Font.BuilderSansExtraBold, ZIndex = 24, Visible = false })
	local backButton = Ui.button(overlay, "DONE", Ui.Colors.Panel2, { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.new(0, 160, 0, 42), Position = UDim2.new(0.5, 90, 1, -16), Font = Enum.Font.BuilderSansExtraBold, ZIndex = 24, Visible = false })
	againButton.Activated:Connect(function()
		overlay.Visible = false
	end)
	backButton.Activated:Connect(function()
		overlay.Visible = false
	end)

	local function lift(t)
		t.ZIndex = 22
		for _, d in ipairs(t:GetDescendants()) do
			if d:IsA("GuiObject") then
				d.ZIndex = 23
			end
		end
	end

	local function render()
		for _, c in ipairs(content:GetChildren()) do
			c:Destroy()
		end
		for id, b in pairs(crateButtons) do
			b.BackgroundColor3 = if id == current.Id then Color3.fromRGB(52, 62, 120) else Ui.Colors.Panel2
		end
		Ui.text(content, string.upper(current.Name), { Size = UDim2.new(1, -24, 0, 26), Position = UDim2.new(0, 12, 0, 12), Font = Enum.Font.BuilderSansExtraBold, TextXAlignment = Enum.TextXAlignment.Left })
		local row = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 170), Position = UDim2.new(0, 10, 0, 50), Parent = content })
		Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), Parent = row })
		for i, id in ipairs(current.Pool) do
			local def = Config.getSword(id)
			local rc = Config.Rarities[def.Rarity].Color
			local cell = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 92, 1, 0), LayoutOrder = i, Parent = row })
			Ui.text(cell, def.Name, { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0, 0), Font = Enum.Font.BuilderSansBold })
			Icons.sword(cell, def, UDim2.new(0, 90, 0, 104), UDim2.new(0, 1, 0, 20))
			pill(cell, chance(def.Rarity), rc:Lerp(Color3.new(0, 0, 0), 0.25), UDim2.new(0.5, 0, 0, 130), UDim2.new(0, 64, 0, 18))
			Ui.text(cell, def.Rarity, { Size = UDim2.new(1, 0, 0, 13), Position = UDim2.new(0, 0, 0, 152), Font = Enum.Font.BuilderSansBold, TextColor3 = rc })
		end
		bigButton(content, "BUY 1", "$" .. current.Price, BLUE, UDim2.new(0.5, -95, 1, -76), function()
			CrateUi.open(current)
		end)
		bigButton(content, "BUY 3", if current.ProductId ~= 0 then ("R$ " .. current.Robux) else "coming soon", RED, UDim2.new(0.5, 95, 1, -76), function()
			if current.ProductId ~= 0 then
				MarketplaceService:PromptProductPurchase(player, current.ProductId)
			else
				notify("Robux BUY 3 is coming soon", Ui.Colors.Dim)
			end
		end)
	end

	function CrateUi.show(crateId)
		current = Config.getCrate(crateId) or current
		overlay.Visible = false
		render()
		Ui.open(frame)
	end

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
		resultTitle.Text = if #results == 1 then ("You got " .. bd.Name .. "!") else ("You got " .. table.concat(names, ", "))
		resultTitle.TextColor3 = if #results == 1 then rc else Color3.new(1, 1, 1)
		resultSub.Text = if #results == 1 then string.upper(bd.Rarity) else ("Best: " .. bd.Name .. " (" .. bd.Rarity .. ")")
		resultSub.TextColor3 = rc
		againButton.Visible = true
		backButton.Visible = true
	end

	local function reveal(crate, res)
		busy = true
		for _, c in ipairs(stage:GetChildren()) do
			c:Destroy()
		end
		resultTitle.Text = ""
		resultSub.Text = ""
		againButton.Visible = false
		backButton.Visible = false
		overlay.Visible = true

		if #res.results == 1 then
			-- spinning reel
			marker.Visible = true
			local result = Config.getSword(res.results[1].sword)
			local CELL, COUNT, WIN = 104, 30, 25
			local reel = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, COUNT * CELL, 1, 0), ZIndex = 21, Parent = stage })
			for i = 1, COUNT do
				local def = if i == WIN then result else Config.getSword(crate.Id .. "_" .. randomRarity())
				local t = Icons.sword(reel, def, UDim2.new(0, CELL - 10, 0, 120), UDim2.new(0, (i - 1) * CELL + 5, 0, 5))
				lift(t)
			end
			local stageWidth = 740 - 28 - 200 - 20
			local target = -((WIN - 1) * CELL + CELL / 2 - stageWidth / 2) + math.random(-30, 30)
			local tw = TweenService:Create(reel, TweenInfo.new(4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0, target, 0, 0) })
			tw:Play()
			tw.Completed:Wait()
		else
			-- reveal three
			marker.Visible = false
			local holder = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 21, Parent = stage })
			Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 16), Parent = holder })
			for _, r in ipairs(res.results) do
				local cell = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 110, 1, 0), ZIndex = 21, Parent = holder })
				local t = Icons.sword(cell, Config.getSword(r.sword), UDim2.new(0, 110, 0, 126), UDim2.new(0, 0, 0, 2))
				lift(t)
				local sc = Ui.make("UIScale", { Scale = 0.2, Parent = t })
				TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				task.wait(0.45)
			end
		end
		showResult(res.results)
		busy = false
	end

	function CrateUi.open(crate)
		if busy then
			return
		end
		busy = true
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

	-- BUY 3 bought with Robux: the server sends the 3 swords
	remotes.CrateResult.OnClientEvent:Connect(function(crateId, results)
		local crate = Config.getCrate(crateId)
		if not crate then
			return
		end
		current = crate
		render()
		Ui.open(frame)
		task.spawn(reveal, crate, { ok = true, results = results })
	end)

	for i, crate in ipairs(Config.Crates) do
		local b = Ui.button(list, "", Ui.Colors.Panel2, { Size = UDim2.new(1, -4, 0, 46), LayoutOrder = i }, function()
			if not busy then
				current = crate
				overlay.Visible = false
				render()
			end
		end)
		local dot = Ui.make("Frame", { Size = UDim2.new(0, 8, 0, 8), Position = UDim2.new(0, 12, 0.5, -4), BackgroundColor3 = crate.Color, Parent = b })
		Ui.corner(dot, 4)
		Ui.text(b, crate.Name, { Size = UDim2.new(1, -36, 0, 18), Position = UDim2.new(0, 28, 0, 6), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.BuilderSansBold })
		Ui.text(b, "$" .. crate.Price, { Size = UDim2.new(1, -36, 0, 14), Position = UDim2.new(0, 28, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(120, 230, 140), Font = Enum.Font.BuilderSansMedium })
		crateButtons[crate.Id] = b
	end
	render()

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local id = prompt:GetAttribute("CrateId")
		if id then
			CrateUi.show(id)
		end
	end)
	return frame
end

return CrateUi
