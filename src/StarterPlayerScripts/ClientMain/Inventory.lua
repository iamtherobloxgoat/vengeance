-- Inventory (ModuleScript under ClientMain)
-- Your swords: tap one to see its level, coins per kill and kill effect, then EQUIP it.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Icons = require(script.Parent:WaitForChild("Icons"))

local Inventory = {}

local player = Players.LocalPlayer

local EFFECT_NAMES = {
	Poof = "Poof", Sparks = "Sparks", Shatter = "Shatter", Lightning = "Lightning Strike", Leaves = "Nature's Grasp",
	Splash = "Tidal Splash", Flame = "Flame Pillar", Freeze = "Deep Freeze", BlackHole = "Black Hole", Stars = "Starburst", Ascend = "Ascension",
}
Inventory.EffectNames = EFFECT_NAMES

function Inventory.items()
	local ok, list = pcall(function()
		return HttpService:JSONDecode(player:GetAttribute("Inventory") or "[]")
	end)
	return if ok then list else {}
end

function Inventory.build(gui, remotes)
	local frame, body = Ui.window(gui, "INVENTORY", UDim2.new(0, 720, 0, 420))

	local grid = Ui.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -230, 1, 0),
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	Ui.make("UIGridLayout", { CellSize = UDim2.new(0, 92, 0, 104), CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })

	local detail = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, Position = UDim2.new(1, -220, 0, 0), Size = UDim2.new(0, 220, 1, 0), Parent = body })
	Ui.corner(detail, 12)
	local count = Ui.text(body, "", { Size = UDim2.new(0, 200, 0, 18), Position = UDim2.new(0, 120, 0, -42), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.Colors.Dim, Font = Enum.Font.BuilderSansMedium })

	local selected = nil

	local function showDetail(item)
		for _, c in ipairs(detail:GetChildren()) do
			if not c:IsA("UICorner") then
				c:Destroy()
			end
		end
		if not item then
			Ui.text(detail, "Tap a sword", { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0, 10, 0.45, 0), TextColor3 = Ui.Colors.Dim })
			return
		end
		local def = Config.getSword(item.s)
		local rarity = Config.Rarities[def.Rarity]
		local lvl = Config.levelFromXp(item.x)
		Icons.sword(detail, def, UDim2.new(0, 120, 0, 120), UDim2.new(0.5, -60, 0, 10))
		Ui.text(detail, def.Name, { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.new(0, 8, 0, 136), Font = Enum.Font.BuilderSansExtraBold })
		Ui.text(detail, def.Rarity, { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 8, 0, 160), TextColor3 = rarity.Color })
		Ui.text(detail, "Level " .. lvl .. (if lvl >= #Config.Levels then " (MAX)" else ""), { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 8, 0, 184) })
		local bar = Ui.make("Frame", { Size = UDim2.new(1, -24, 0, 10), Position = UDim2.new(0, 12, 0, 206), BackgroundColor3 = Color3.fromRGB(15, 15, 20), Parent = detail })
		Ui.corner(bar, 5)
		local cur, nxt = Config.Levels[lvl], Config.Levels[lvl + 1]
		local frac = if nxt then (item.x - cur) / (nxt - cur) else 1
		local fill = Ui.make("Frame", { Size = UDim2.fromScale(math.clamp(frac, 0.03, 1), 1), BackgroundColor3 = rarity.Color, Parent = bar })
		Ui.corner(fill, 5)
		Ui.text(detail, if nxt then (item.x .. " / " .. nxt .. " kills") else (item.x .. " kills"), { Size = UDim2.new(1, -16, 0, 14), Position = UDim2.new(0, 8, 0, 220), TextColor3 = Ui.Colors.Dim, Font = Enum.Font.BuilderSansMedium })
		Ui.text(detail, Config.killCoins(lvl) .. " coins per kill", { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 8, 0, 242), TextColor3 = Ui.Colors.Gold })
		Ui.text(detail, "Kill effect: " .. (EFFECT_NAMES[def.Effect] or def.Effect) .. (if def.Big then " (HUGE)" else ""), { Size = UDim2.new(1, -16, 0, 16), Position = UDim2.new(0, 8, 0, 264), TextColor3 = Ui.Colors.Gold, Font = Enum.Font.BuilderSansMedium })
		if item.l then
			Ui.text(detail, "Starter sword · can't be traded", { Size = UDim2.new(1, -16, 0, 14), Position = UDim2.new(0, 8, 0, 284), TextColor3 = Ui.Colors.Dim, Font = Enum.Font.BuilderSansMedium })
		end
		local equipped = player:GetAttribute("Equipped") == item.u
		Ui.button(detail, if equipped then "EQUIPPED" else "EQUIP", if equipped then Ui.Colors.Panel else Ui.Colors.Green, {
			Size = UDim2.new(1, -20, 0, 40),
			Position = UDim2.new(0, 10, 1, -50),
			Font = Enum.Font.BuilderSansExtraBold,
		}, function()
			if not equipped then
				remotes.Equip:FireServer(item.u)
			end
		end)
	end

	local function refresh()
		for _, c in ipairs(grid:GetChildren()) do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		local items = Icons.sortItems(Inventory.items())
		count.Text = #items .. " swords"
		local equippedId = player:GetAttribute("Equipped")
		local found = nil
		for i, item in ipairs(items) do
			local def = Config.getSword(item.s)
			local card, button = Icons.card(grid, def, item.x, i)
			if item.u == equippedId then
				local badge = Ui.text(card, "EQUIPPED", { Size = UDim2.new(1, -12, 0, 14), Position = UDim2.new(0, 6, 0, 8), BackgroundTransparency = 0.2, BackgroundColor3 = Ui.Colors.Green, Font = Enum.Font.BuilderSansExtraBold, ZIndex = 2 })
				Ui.corner(badge, 6)
			end
			if selected and item.u == selected then
				found = item
				Ui.stroke(card, Ui.Colors.Gold, 2.5)
			end
			button.Activated:Connect(function()
				selected = item.u
				refresh()
			end)
		end
		showDetail(found)
	end

	player.AttributeChanged:Connect(function(name)
		if frame.Visible and (name == "Inventory" or name == "Equipped") then
			refresh()
		end
	end)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			refresh()
		end
	end)
	return frame
end

return Inventory
