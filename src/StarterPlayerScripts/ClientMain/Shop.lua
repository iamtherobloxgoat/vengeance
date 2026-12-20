-- Shop (ModuleScript under ClientMain)
-- Two tabs: game passes and coin packs (Robux). Icons come from the products themselves.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Shop = {}

local player = Players.LocalPlayer

local function commas(n)
	local s = tostring(n)
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- loads the product's icon into `img` in the background
local function loadIcon(img, id, infoType)
	if id == 0 then
		return
	end
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(id, infoType)
		end)
		if ok and info then
			local icon = info.IconImageAssetId
			if icon and icon ~= 0 then
				img.Image = "rbxassetid://" .. icon
			end
		end
	end)
end

local function card(parent, order)
	local c = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, LayoutOrder = order, Parent = parent })
	Ui.corner(c, 10)
	Ui.stroke(c)
	return c
end

local function priceButton(parent, onClick)
	local b = Ui.button(parent, "", Ui.Colors.Green, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -20, 0, 34),
		TextScaled = false,
		TextSize = 17,
		Font = Ui.Fonts.Heavy,
	}, onClick)
	return b
end

function Shop.build(gui)
	local frame, body = Ui.window(gui, "SHOP", UDim2.new(0, 640, 0, 340))

	-- tabs
	local tabs = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), Parent = body })
	Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = tabs })
	local pages = {}
	local tabButtons = {}
	local function show(name)
		for n, pg in pairs(pages) do
			pg.Visible = n == name
		end
		for n, b in pairs(tabButtons) do
			b.BackgroundColor3 = if n == name then Ui.Colors.Panel3 else Ui.Colors.Panel
			b.TextColor3 = if n == name then Ui.Colors.Text else Ui.Colors.Dim
		end
	end
	for i, name in ipairs({ "Passes", "Coins" }) do
		tabButtons[name] = Ui.button(tabs, name, Ui.Colors.Panel, { Size = UDim2.new(0, 92, 1, 0), LayoutOrder = i, TextScaled = false, TextSize = 16 }, function()
			show(name)
		end)
		local pg = Ui.make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 42), Size = UDim2.new(1, 0, 1, -42), Visible = false, Parent = body })
		Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), Parent = pg })
		pages[name] = pg
	end

	-- passes
	local passButtons = {}
	for i, key in ipairs(Config.PassOrder) do
		local pass = Config.Passes[key]
		local c = card(pages.Passes, i)
		c.Size = UDim2.new(0.25, -8, 1, 0)
		local img = Ui.make("ImageLabel", { BackgroundColor3 = Ui.Colors.Panel3, Size = UDim2.new(0, 64, 0, 64), Position = UDim2.new(0.5, -32, 0, 12), Parent = c })
		Ui.corner(img, 10)
		loadIcon(img, pass.Id, Enum.InfoType.GamePass)
		Ui.text(c, pass.Name, { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.new(0, 8, 0, 84), Font = Ui.Fonts.Heavy })
		Ui.text(c, pass.Desc, { Size = UDim2.new(1, -16, 0, 54), Position = UDim2.new(0, 8, 0, 108), TextScaled = false, TextSize = 13, TextWrapped = true, Font = Ui.Fonts.Medium, TextColor3 = Ui.Colors.Dim, TextYAlignment = Enum.TextYAlignment.Top })
		passButtons[key] = priceButton(c, function()
			if pass.Id ~= 0 and not player:GetAttribute("Pass_" .. key) then
				MarketplaceService:PromptGamePassPurchase(player, pass.Id)
			end
		end)
	end

	-- coin packs
	for i, pack in ipairs(Config.CoinPacks) do
		local c = card(pages.Coins, i)
		c.Size = UDim2.new(0.25, -8, 1, 0)
		if pack.Tag then
			local tag = Ui.make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0, 86, 0, 18), BackgroundColor3 = Ui.Colors.Accent, Text = pack.Tag, TextScaled = false, TextSize = 11, Font = Ui.Fonts.Heavy, Parent = c })
			Ui.corner(tag, 9)
		end
		local img = Ui.make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.new(0, 72, 0, 72), Position = UDim2.new(0.5, -36, 0, 32), Parent = c })
		loadIcon(img, pack.ProductId, Enum.InfoType.Product)
		Ui.text(c, commas(pack.Coins), { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0, 8, 0, 112), Font = Ui.Fonts.Heavy, TextColor3 = Ui.Colors.Gold })
		Ui.text(c, "coins", { Size = UDim2.new(1, -16, 0, 16), Position = UDim2.new(0, 8, 0, 138), Font = Ui.Fonts.Medium, TextColor3 = Ui.Colors.Dim })
		local b = priceButton(c, function()
			if pack.ProductId ~= 0 then
				MarketplaceService:PromptProductPurchase(player, pack.ProductId)
			end
		end)
		if pack.ProductId == 0 then
			b.Text, b.BackgroundColor3, b.TextColor3 = "Coming soon", Ui.Colors.Panel3, Ui.Colors.Dim
		else
			b.Text = "R$ " .. pack.Robux
		end
	end

	local function refresh()
		for key, b in pairs(passButtons) do
			local pass = Config.Passes[key]
			if player:GetAttribute("Pass_" .. key) then
				b.Text, b.BackgroundColor3, b.TextColor3 = "Owned", Ui.Colors.Panel3, Ui.Colors.Green
			elseif pass.Id == 0 then
				b.Text, b.BackgroundColor3, b.TextColor3 = "Coming soon", Ui.Colors.Panel3, Ui.Colors.Dim
			else
				b.Text, b.BackgroundColor3, b.TextColor3 = "R$ " .. pass.Price, Ui.Colors.Green, Ui.Colors.Text
			end
		end
	end
	frame:GetPropertyChangedSignal("Visible"):Connect(refresh)
	player.AttributeChanged:Connect(refresh)
	refresh()
	show("Passes")
	return frame
end

return Shop
