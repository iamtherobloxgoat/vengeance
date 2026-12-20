-- Icons (ModuleScript under ClientMain)
-- Sword cards drawn with frames (cheap on phones): a tilted sword in its colours on a rarity tile.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Icons = {}

function Icons.sword(parent, def, size, pos)
	local rarity = Config.Rarities[def.Rarity]
	local plain = rarity.Order == 1
	local tile = Ui.make("Frame", {
		Size = size or UDim2.new(0, 70, 0, 70),
		Position = pos or UDim2.new(),
		BackgroundColor3 = Color3.fromRGB(30, 37, 78),
		ClipsDescendants = true,
		Parent = parent,
	})
	Ui.corner(tile, 10)
	-- rarity glow rising from the bottom
	local glow = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rarity.Color, Parent = tile })
	Ui.make("UIGradient", {
		Rotation = -90,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.6, 0.95), NumberSequenceKeypoint.new(1, 1) }),
		Parent = glow,
	})
	local rot = Ui.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95, 0.95), Rotation = 45, Parent = tile })
	local steel = if plain then Color3.fromRGB(185, 190, 200) else Color3.fromRGB(44, 46, 56)
	local accent = if plain then Color3.fromRGB(140, 105, 60) else def.Blade
	local blade = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.66), Size = UDim2.new(0.09, 0, 0.5, 0), BackgroundColor3 = steel, Parent = rot })
	if not plain then
		Ui.make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.3, 0, 1, 0), BackgroundColor3 = accent, Parent = blade })
	end
	local tip = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.16), Size = UDim2.new(0.064, 0, 0.064, 0), SizeConstraint = Enum.SizeConstraint.RelativeXX, Rotation = 45, BackgroundColor3 = steel, Parent = rot })
	local _ = tip
	local guard = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.675), Size = UDim2.new(0.34, 0, 0.045, 0), BackgroundColor3 = accent, Parent = rot })
	Ui.corner(guard, 3)
	Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.new(0.06, 0, 0.15, 0), BackgroundColor3 = Color3.fromRGB(20, 20, 26), Parent = rot })
	local pommel = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.87), Size = UDim2.new(0.08, 0, 0.08, 0), SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = accent, Parent = rot })
	Ui.corner(pommel, 20)
	Ui.make("UIStroke", { Color = rarity.Color, Thickness = if rarity.Order >= 4 then 2 else 1.2, Transparency = 0.2, Parent = tile })
	return tile
end

-- full inventory-style card: icon + name + rarity + level. Returns card, button
function Icons.card(parent, def, xp, order)
	local rarity = Config.Rarities[def.Rarity]
	local card = Ui.make("Frame", { BackgroundColor3 = Color3.fromRGB(32, 40, 84), LayoutOrder = order or 0, Parent = parent })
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
