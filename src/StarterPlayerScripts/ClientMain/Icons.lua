-- Icons (ModuleScript under ClientMain)
-- Sword cards drawn with frames (cheap on phones): a tilted sword in its colours on a rarity tile.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Icons = {}

function Icons.sword(parent, def, size, pos)
	local rarity = Config.Rarities[def.Rarity]
	local tile = Ui.make("Frame", {
		Size = size or UDim2.new(0, 70, 0, 70),
		Position = pos or UDim2.new(),
		BackgroundColor3 = rarity.Color:Lerp(Color3.new(0, 0, 0), 0.65),
		Parent = parent,
	})
	Ui.corner(tile, 10)
	Ui.make("UIGradient", {
		Color = ColorSequence.new(rarity.Color:Lerp(Color3.new(0, 0, 0), 0.4), rarity.Color:Lerp(Color3.new(0, 0, 0), 0.8)),
		Rotation = 90,
		Parent = tile,
	})
	local rot = Ui.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Rotation = 45, Parent = tile })
	local blade = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.64), Size = UDim2.new(0.12, 0, 0.5, 0), BackgroundColor3 = def.Blade, Parent = rot })
	Ui.corner(blade, 4)
	local guard = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.66), Size = UDim2.new(0.42, 0, 0.08, 0), BackgroundColor3 = def.Guard, Parent = rot })
	Ui.corner(guard, 3)
	Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.69), Size = UDim2.new(0.08, 0, 0.17, 0), BackgroundColor3 = Color3.fromRGB(70, 48, 30), Parent = rot })
	if rarity.Order >= 3 then
		Ui.make("UIStroke", { Color = def.Blade, Thickness = 2, Transparency = 0.3, Parent = blade })
	end
	Ui.make("UIStroke", { Color = rarity.Color, Thickness = if rarity.Order >= 4 then 2.5 else 1.5, Parent = tile })
	return tile
end

-- full inventory-style card: icon + name + rarity + level. Returns card, button
function Icons.card(parent, def, xp, order)
	local rarity = Config.Rarities[def.Rarity]
	local card = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, LayoutOrder = order or 0, Parent = parent })
	Ui.corner(card, 12)
	Icons.sword(card, def, UDim2.new(1, -12, 0, 62), UDim2.new(0, 6, 0, 6))
	Ui.text(card, def.Name, { Size = UDim2.new(1, -8, 0, 15), Position = UDim2.new(0, 4, 0, 71), Font = Enum.Font.GothamBold })
	local lvl = if xp then Config.levelFromXp(xp) else nil
	Ui.text(card, def.Rarity .. (if lvl then ("  ·  Lv " .. lvl) else ""), { Size = UDim2.new(1, -8, 0, 12), Position = UDim2.new(0, 4, 0, 87), TextColor3 = rarity.Color, Font = Enum.Font.GothamBold })
	local button = Ui.make("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = card })
	return card, button
end

function Icons.sortItems(items)
	table.sort(items, function(a, b)
		local da, db = Config.getSword(a.s), Config.getSword(b.s)
		local ra, rb = Config.Rarities[da.Rarity].Order, Config.Rarities[db.Rarity].Order
		if ra ~= rb then
			return ra > rb
		end
		if (a.x or 0) ~= (b.x or 0) then
			return (a.x or 0) > (b.x or 0)
		end
		return da.Name < db.Name
	end)
	return items
end

return Icons
