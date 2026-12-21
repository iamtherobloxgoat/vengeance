-- Icons (ModuleScript under ClientMain)
-- Sword cards drawn with frames (cheap on phones): a tilted sword in its colours on a rarity tile.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local SwordModel = require(ReplicatedStorage:WaitForChild("SwordModel"))

local Icons = {}

-- a real 3D picture of the sword (a ViewportFrame showing the actual model), on a clean tile
function Icons.sword(parent, def, size, pos, hidden)
	local rarity = Config.Rarities[def.Rarity]
	local tile = Ui.make("Frame", {
		Size = size or UDim2.new(0, 70, 0, 70),
		Position = pos or UDim2.new(),
		BackgroundColor3 = Color3.fromRGB(24, 26, 31),
		ClipsDescendants = true,
		Parent = parent,
	})
	Ui.corner(tile, 10)
	-- soft rarity glow behind the sword
	local glow = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.9, 0.9), BackgroundColor3 = rarity.Color, BackgroundTransparency = 0.82, Parent = tile })
	Ui.corner(glow, 200)
	local vp = Ui.make("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(170, 170, 185),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-1, -1, -1),
		Parent = tile,
	})
	local ok = pcall(function()
		SwordModel.waitForMeshes(6)
		local handle, grip = SwordModel.build(def, 1)
		for _, d in ipairs(handle:GetDescendants()) do
			if d:IsA("ParticleEmitter") or d:IsA("Sparkles") or d:IsA("Trail") or d:IsA("PointLight") then
				d:Destroy()
			end
		end
		handle.Anchored = true
		for _, p in ipairs(handle:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Anchored = true
			end
		end
		SwordModel.place(handle, SwordModel.uprightCFrame(Vector3.zero, grip, math.rad(-45), def) * CFrame.Angles(0, 0, math.rad(90))) -- flat side to the camera
		handle.Parent = vp
		local lo, hi = SwordModel.bounds(def)
		local extent = math.max(3.9, (hi - lo) * 0.95)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		local dist = (extent / 2) / math.tan(math.rad(15)) * 1.05
		cam.CFrame = CFrame.lookAt(Vector3.new(0, 0, dist), Vector3.zero)
		cam.Parent = vp
		vp.CurrentCamera = cam
	end)
	if not ok then
		vp:Destroy()
	elseif hidden then
		vp.ImageColor3 = Color3.new(0, 0, 0) -- silhouette for swords you haven't found
		glow.Visible = false
	end
	Ui.make("UIStroke", { Color = rarity.Color, Thickness = 1, Transparency = 0.45, Parent = tile })
	return tile
end

-- full inventory-style card: icon + name + rarity + level. Returns card, button
function Icons.card(parent, def, xp, order)
	local rarity = Config.Rarities[def.Rarity]
	local card = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, LayoutOrder = order or 0, Parent = parent })
	Ui.corner(card, 12)
	Icons.sword(card, def, UDim2.new(1, -12, 0, 62), UDim2.new(0, 6, 0, 6))
	Ui.text(card, def.Name, { Size = UDim2.new(1, -8, 0, 15), Position = UDim2.new(0, 4, 0, 71), Font = Enum.Font.BuilderSansBold })
	local lvl = if xp then Config.levelFromXp(xp) else nil
	Ui.text(card, def.Rarity .. (if lvl then ("  ·  Lv " .. lvl) else ""), { Size = UDim2.new(1, -8, 0, 12), Position = UDim2.new(0, 4, 0, 87), TextColor3 = rarity.Color, Font = Enum.Font.BuilderSansBold })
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
