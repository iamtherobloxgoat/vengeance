-- Shop (ModuleScript under ClientMain)
-- SWORDS (buy with coins / equip), PASSES (Robux game passes), EFFECTS (kill effects).

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Shop = {}

local player = Players.LocalPlayer

local EFFECT_TEXT = { Frost = "❄️ Slows enemies", Venom = "☠️ Poisons enemies", Burn = "🔥 Sets enemies on fire", Drain = "🩸 Heals you on hit" }

local function owned()
	local ok, list = pcall(function()
		return HttpService:JSONDecode(player:GetAttribute("Owned") or "[]")
	end)
	local set = {}
	if ok then
		for _, id in ipairs(list) do
			set[id] = true
		end
	end
	return set
end

local function swordIcon(parent, sword)
	local holder = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 70, 0, 70), Position = UDim2.new(0, 8, 0, 8), Parent = parent })
	local rot = Ui.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Rotation = 45, Parent = holder })
	local len = math.clamp(sword.Length / 4.2, 0.6, 1) * 0.72
	local blade = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.66), Size = UDim2.new(0, 9, len, 0), BackgroundColor3 = sword.Blade, Parent = rot })
	Ui.corner(blade, 4)
	local guard = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.68), Size = UDim2.new(0, 30, 0, 6), BackgroundColor3 = sword.Guard, Parent = rot })
	Ui.corner(guard, 3)
	Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.new(0, 6, 0.18, 0), BackgroundColor3 = Color3.fromRGB(90, 60, 35), Parent = rot })
	if sword.Material == Enum.Material.Neon then
		Ui.make("UIStroke", { Color = sword.Blade, Thickness = 2, Transparency = 0.4, Parent = blade })
	end
end

local function statBar(parent, y, name, frac, color)
	Ui.text(parent, name, { Size = UDim2.new(0, 56, 0, 13), Position = UDim2.new(0, 86, 0, y), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.Colors.Dim, Font = Enum.Font.Gotham })
	local bg = Ui.make("Frame", { Size = UDim2.new(1, -152, 0, 8), Position = UDim2.new(0, 144, 0, y + 3), BackgroundColor3 = Color3.fromRGB(15, 15, 20), Parent = parent })
	Ui.corner(bg, 4)
	local fill = Ui.make("Frame", { Size = UDim2.fromScale(math.clamp(frac, 0.05, 1), 1), BackgroundColor3 = color, Parent = bg })
	Ui.corner(fill, 4)
end

function Shop.build(gui, remotes)
	local frame, body = Ui.window(gui, "SHOP", UDim2.new(0, 680, 0, 400))

	local tabs = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), Parent = body })
	Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = tabs })
	local pages = {}
	local tabButtons = {}
	local function page(name)
		local s = Ui.make("ScrollingFrame", {
			Name = name,
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 0, 0, 42),
			Size = UDim2.new(1, 0, 1, -42),
			ScrollBarThickness = 6,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
			Parent = body,
		})
		Ui.make("UIGridLayout", { CellSize = UDim2.new(0.5, -6, 0, 132), CellPadding = UDim2.new(0, 10, 0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
		pages[name] = s
		return s
	end
	local function show(name)
		for n, p in pairs(pages) do
			p.Visible = n == name
			tabButtons[n].BackgroundColor3 = if n == name then Ui.Colors.Gold else Ui.Colors.Panel2
			tabButtons[n].TextColor3 = if n == name then Color3.fromRGB(30, 20, 0) else Ui.Colors.Text
		end
	end
	for _, name in ipairs({ "SWORDS", "PASSES", "EFFECTS" }) do
		tabButtons[name] = Ui.button(tabs, name, Ui.Colors.Panel2, { Size = UDim2.new(0, 130, 1, 0), Font = Enum.Font.GothamBlack }, function()
			show(name)
		end)
		page(name)
	end

	-- Swords ---------------------------------------------------------------------
	local swordButtons = {}
	for i, sword in ipairs(Config.Swords) do
		local card = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, LayoutOrder = i, Parent = pages.SWORDS })
		Ui.corner(card, 12)
		Ui.stroke(card, if sword.Pass then Ui.Colors.Gold else Ui.Colors.Stroke, if sword.Pass then 2 else 1.5)
		swordIcon(card, sword)
		Ui.text(card, sword.Name, { Size = UDim2.new(1, -94, 0, 20), Position = UDim2.new(0, 86, 0, 8), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack })
		statBar(card, 33, "Damage", (sword.Lunge - 25) / 9, Ui.Colors.Red)
		statBar(card, 50, "Speed", (0.36 - sword.Cooldown) / 0.1, Ui.Colors.Green)
		statBar(card, 67, "Reach", (sword.Length - 2.5) / 1.8, Ui.Colors.Blue)
		Ui.text(card, EFFECT_TEXT[sword.Effect] or (if sword.Pass then "⭐ Game pass sword" else ""), {
			Size = UDim2.new(1, -94, 0, 14),
			Position = UDim2.new(0, 86, 0, 83),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.Colors.Gold,
			Font = Enum.Font.Gotham,
		})
		swordButtons[sword.Id] = Ui.button(card, "", Ui.Colors.Green, {
			Size = UDim2.new(1, -16, 0, 26),
			Position = UDim2.new(0, 8, 1, -32),
			Font = Enum.Font.GothamBlack,
		}, function()
			local own = owned()
			if sword.Pass then
				if player:GetAttribute("Pass_" .. sword.Pass) then
					remotes.Equip:FireServer(sword.Id)
				elseif Config.Passes[sword.Pass].Id ~= 0 then
					MarketplaceService:PromptGamePassPurchase(player, Config.Passes[sword.Pass].Id)
				end
			elseif own[sword.Id] then
				remotes.Equip:FireServer(sword.Id)
			else
				remotes.Buy:FireServer(sword.Id)
			end
		end)
	end
	local function refreshSwords()
		local own = owned()
		local equipped = player:GetAttribute("Equipped")
		local coins = player:GetAttribute("Coins") or 0
		for _, sword in ipairs(Config.Swords) do
			local b = swordButtons[sword.Id]
			local has = if sword.Pass then player:GetAttribute("Pass_" .. sword.Pass) == true else own[sword.Id] == true
			if equipped == sword.Id then
				b.Text, b.BackgroundColor3 = "EQUIPPED", Ui.Colors.Panel
			elseif has then
				b.Text, b.BackgroundColor3 = "EQUIP", Ui.Colors.Blue
			elseif sword.Pass then
				local pass = Config.Passes[sword.Pass]
				b.Text = if pass.Id ~= 0 then ("GET PASS  R$" .. pass.Price) else "COMING SOON"
				b.BackgroundColor3 = Ui.Colors.Gold
			else
				b.Text = "🪙 " .. sword.Price
				b.BackgroundColor3 = if coins >= sword.Price then Ui.Colors.Green else Color3.fromRGB(90, 60, 60)
			end
			b.TextColor3 = if b.BackgroundColor3 == Ui.Colors.Gold then Color3.fromRGB(30, 20, 0) else Ui.Colors.Text
		end
	end

	-- Passes ----------------------------------------------------------------------
	local passButtons = {}
	for i, key in ipairs(Config.PassOrder) do
		local pass = Config.Passes[key]
		local card = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, LayoutOrder = i, Parent = pages.PASSES })
		Ui.corner(card, 12)
		Ui.stroke(card, Ui.Colors.Gold, 2)
		Ui.text(card, pass.Name, { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0, 10, 0, 10), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextColor3 = Ui.Colors.Gold })
		Ui.text(card, pass.Desc, {
			Size = UDim2.new(1, -20, 0, 48),
			Position = UDim2.new(0, 10, 0, 38),
			TextScaled = false,
			TextSize = 14,
			TextWrapped = true,
			Font = Enum.Font.Gotham,
			TextColor3 = Ui.Colors.Dim,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		passButtons[key] = Ui.button(card, "", Ui.Colors.Gold, { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.new(0, 8, 1, -36), Font = Enum.Font.GothamBlack }, function()
			if pass.Id ~= 0 and not player:GetAttribute("Pass_" .. key) then
				MarketplaceService:PromptGamePassPurchase(player, pass.Id)
			end
		end)
	end
	local function refreshPasses()
		for key, b in pairs(passButtons) do
			local pass = Config.Passes[key]
			if player:GetAttribute("Pass_" .. key) then
				b.Text, b.BackgroundColor3, b.TextColor3 = "OWNED ✓", Ui.Colors.Green, Ui.Colors.Text
			elseif pass.Id == 0 then
				b.Text, b.BackgroundColor3, b.TextColor3 = "COMING SOON", Ui.Colors.Panel, Ui.Colors.Dim
			else
				b.Text, b.BackgroundColor3, b.TextColor3 = "BUY  R$" .. pass.Price, Ui.Colors.Gold, Color3.fromRGB(30, 20, 0)
			end
		end
	end

	-- Kill effects ------------------------------------------------------------------
	local fxButtons = {}
	local FX_ICON = { None = "🚫", Lightning = "⚡", Confetti = "🎉", Vaporize = "👻" }
	for i, fx in ipairs(Config.KillEffects) do
		local card = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, LayoutOrder = i, Parent = pages.EFFECTS })
		Ui.corner(card, 12)
		Ui.stroke(card)
		Ui.text(card, FX_ICON[fx.Id] or "✨", { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 10) })
		Ui.text(card, fx.Name, { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.new(0, 10, 0, 56), Font = Enum.Font.GothamBlack })
		fxButtons[fx.Id] = Ui.button(card, "", Ui.Colors.Blue, { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.new(0, 8, 1, -36), Font = Enum.Font.GothamBlack }, function()
			if fx.Id == "None" or player:GetAttribute("Pass_KillEffects") then
				remotes.SetKillFx:FireServer(fx.Id)
			else
				show("PASSES")
			end
		end)
	end
	local function refreshFx()
		local current = player:GetAttribute("KillEffect") or "None"
		local has = player:GetAttribute("Pass_KillEffects") == true
		for id, b in pairs(fxButtons) do
			if current == id then
				b.Text, b.BackgroundColor3 = "SELECTED", Ui.Colors.Panel
			elseif id == "None" or has then
				b.Text, b.BackgroundColor3 = "SELECT", Ui.Colors.Blue
			else
				b.Text, b.BackgroundColor3 = "🔒 NEEDS PASS", Color3.fromRGB(70, 60, 80)
			end
		end
	end

	local function refreshAll()
		refreshSwords()
		refreshPasses()
		refreshFx()
	end
	player.AttributeChanged:Connect(function(name)
		if frame.Visible and (name == "Owned" or name == "Equipped" or name == "Coins" or name == "KillEffect" or string.sub(name, 1, 5) == "Pass_") then
			refreshAll()
		end
	end)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			refreshAll()
		end
	end)
	show("SWORDS")
	return frame
end

return Shop
