-- Maps (ModuleScript under GameServer)
-- Nine maps in a classic Roblox style: a flat baseplate you fight on, simple bright parts, and a
-- huge landmark behind the arena walls that you can look at but not go into.
--   Castle        : castle courtyard inside giant walls, massive keep behind
--   Beach         : sandy island, giant lighthouse and a docked pirate ship offshore
--   Volcano       : dark rock arena with lava pools, huge smoking volcano behind
--   Snowy Peaks   : snowfield with a frozen pond, ski lodge and stepped mountains around
--   Sky City      : city plaza with roads and cars, skyscrapers all around, one giant tower
--   Jungle Temple : jungle clearing with a river and ruins, massive step pyramid behind
--   Wild West     : dusty town square, storefronts, water tower and red mesas
--   Candy Land    : candy canes, lollipops and cupcakes, giant gingerbread house and rainbow
--   Haunted Manor : graveyard with pumpkins and a crypt, huge haunted mansion and moon
-- Maps.build(name) returns { model, center, radius, spawns = {CFrame} }.

local Lighting = game:GetService("Lighting")

local Maps = {}

local CENTER = Vector3.new(0, 0, 3000)
local RADIUS = 160

local terrain = workspace.Terrain
local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Include
local model
local rng = Random.new()
local M = Enum.Material
local C = Color3.fromRGB
local STUDS = "rbxassetid://6372755229"

-- helpers --------------------------------------------------------------------------------------
local function P(props, class)
	local p = Instance.new(class or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = M.SmoothPlastic
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	p.Parent = model
	return p
end

local function at(x, y, z)
	return CFrame.new(CENTER + Vector3.new(x, y, z))
end

-- box standing on y (its bottom at y)
local function box(x, y, z, sx, sy, sz, color, mat, rotY)
	return P({ Size = Vector3.new(sx, sy, sz), CFrame = at(x, y + sy / 2, z) * CFrame.Angles(0, rotY or 0, 0), Color = color, Material = mat or M.SmoothPlastic })
end

local function boxCF(cf, size, color, mat)
	return P({ Size = size, CFrame = cf, Color = color, Material = mat or M.SmoothPlastic })
end

-- vertical cylinder standing on y
local function cyl(x, y, z, r, h, color, mat)
	return P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, r * 2, r * 2), CFrame = at(x, y + h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = mat or M.SmoothPlastic })
end

local function ball(x, y, z, d, color, mat)
	return P({ Shape = Enum.PartType.Ball, Size = Vector3.new(d, d, d), CFrame = at(x, y, z), Color = color, Material = mat or M.SmoothPlastic })
end

local function wedge(cf, size, color, mat)
	return P({ Size = size, CFrame = cf, Color = color, Material = mat or M.SmoothPlastic }, "WedgePart")
end

local function studs(p, transparency)
	local t = Instance.new("Texture")
	t.Texture = STUDS
	t.Face = Enum.NormalId.Top
	t.StudsPerTileU = 4
	t.StudsPerTileV = 4
	t.Transparency = transparency or 0.75
	t.Parent = p
end

-- the floor you fight on: top surface at y = 0
local function baseplate(color, size)
	local b = box(0, -4, 0, size or 420, 4, size or 420, color, M.SmoothPlastic)
	b.Name = "Baseplate"
	studs(b)
	return b
end

local function decor(p) -- big background pieces: no collisions, no raycasts
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = true
	return p
end

local function boundary()
	for i = 1, 24 do
		local a = i / 24 * math.pi * 2
		local w = P({ Name = "Boundary", Size = Vector3.new(45, 160, 2), CFrame = at(math.cos(a) * (RADIUS + 8), 70, math.sin(a) * (RADIUS + 8)) * CFrame.Angles(0, -a + math.pi / 2, 0), Transparency = 1 })
		w.CanQuery = false
	end
end

local function sky(clock, ambient, tint)
	Lighting.ClockTime = clock
	Lighting.Brightness = 2.4
	Lighting.OutdoorAmbient = ambient
	Lighting.Ambient = C(120, 120, 130)
	Lighting.FogEnd = 100000
	local a = Lighting:FindFirstChild("MapAtmosphere") or Instance.new("Atmosphere")
	a.Name = "MapAtmosphere"
	a.Color = tint or C(200, 220, 255)
	a.Decay = (tint or C(200, 220, 255)):Lerp(Color3.new(0, 0, 0), 0.2)
	a.Haze = 0
	a.Density = 0.22
	a.Glare = 0
	a.Parent = Lighting
end

-- spread n items around a ring, avoiding the spawn rings at r = 105 and 125
local function ring(n, r, offset, fn)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + (offset or 0)
		fn(math.cos(a) * r, math.sin(a) * r, a, i)
	end
end

local function lava(x, z, sx, sz)
	local l = box(x, -0.3, z, sx, 0.5, sz, C(255, 110, 20), M.Neon)
	l.Name = "Lava"
	local light = Instance.new("PointLight")
	light.Color = l.Color
	light.Range = 18
	light.Brightness = 2
	light.Parent = l
	l.Touched:Connect(function(hit)
		local hum = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
		if hum and not hum:GetAttribute("God") then
			hum.Health = 0
		end
	end)
	return l
end

-- props ----------------------------------------------------------------------------------------
local WOOD = C(124, 92, 70)
local DARKWOOD = C(86, 62, 48)
local STONE = C(163, 162, 165)
local DARKSTONE = C(110, 110, 116)
local LEAF = C(75, 151, 75)

local function tree(x, z, s, leaf)
	s = s or 1
	cyl(x, 0, z, 0.9 * s, 8 * s, WOOD, M.Wood)
	ball(x, 10 * s, z, 9 * s, leaf or LEAF, M.Grass)
	ball(x + 2.5 * s, 8.5 * s, z + 1 * s, 6 * s, (leaf or LEAF):Lerp(Color3.new(0, 0, 0), 0.08), M.Grass)
	ball(x - 2.2 * s, 9 * s, z - 1.5 * s, 6 * s, (leaf or LEAF):Lerp(Color3.new(1, 1, 1), 0.06), M.Grass)
end

local function pine(x, z, s, snow)
	s = s or 1
	cyl(x, 0, z, 0.7 * s, 4 * s, DARKWOOD, M.Wood)
	local green = C(40, 110, 60)
	for i, r in ipairs({ 5, 4, 3, 1.8 }) do
		local y = 3 * s + (i - 1) * 3.2 * s
		cyl(x, y, z, r * s, 3.4 * s, green, M.Grass)
		if snow then
			cyl(x, y + 3.2 * s, z, (r - 0.4) * s, 0.5 * s, C(245, 248, 255), M.Snow)
		end
	end
end

local function palm(x, z, lean)
	local a = lean or rng:NextNumber(0, math.pi * 2)
	local dx, dz = math.cos(a), math.sin(a)
	local top
	for i = 0, 5 do
		local px, pz = x + dx * i * 0.6, z + dz * i * 0.6
		cyl(px, i * 2.6, pz, 0.8 - i * 0.05, 2.8, C(160, 120, 80), M.Wood)
		top = Vector3.new(px, (i + 1) * 2.6, pz)
	end
	for k = 1, 6 do
		local ang = k / 6 * math.pi * 2
		local cf = at(top.X, top.Y, top.Z) * CFrame.Angles(0, ang, 0) * CFrame.new(0, -0.6, -3.6) * CFrame.Angles(math.rad(-22), 0, 0)
		boxCF(cf, Vector3.new(1.8, 0.3, 7.5), C(60, 170, 70), M.Grass)
	end
	ball(top.X, top.Y - 0.6, top.Z, 1.4, C(110, 80, 50))
end

local function rock(x, z, s, color)
	s = s or 1
	box(x, -0.5, z, 5 * s, 4 * s, 4 * s, color or DARKSTONE, M.Slate, rng:NextNumber(0, 3))
	box(x + 1.5 * s, -0.5, z + 1 * s, 3 * s, 2.6 * s, 3 * s, (color or DARKSTONE):Lerp(Color3.new(1, 1, 1), 0.1), M.Slate, rng:NextNumber(0, 3))
end

local function crate(x, z, s)
	s = s or 1
	local c = box(x, 0, z, 4 * s, 4 * s, 4 * s, C(160, 120, 70), M.WoodPlanks, rng:NextNumber(-0.3, 0.3))
	for _, f in ipairs({ { 4.1, 0.6, 0.6 }, { 0.6, 0.6, 4.1 } }) do
		boxCF(c.CFrame * CFrame.new(0, 2 * s - 0.3 * s, 0), Vector3.new(f[1] * s, f[2] * s, f[3] * s), DARKWOOD)
		boxCF(c.CFrame * CFrame.new(0, -2 * s + 0.3 * s, 0), Vector3.new(f[1] * s, f[2] * s, f[3] * s), DARKWOOD)
	end
end

local function barrel(x, z)
	cyl(x, 0, z, 1.4, 3.6, C(140, 95, 60), M.Wood)
	cyl(x, 0.6, z, 1.5, 0.35, DARKSTONE)
	cyl(x, 2.7, z, 1.5, 0.35, DARKSTONE)
end

local function lamp(x, z, color)
	cyl(x, 0, z, 0.35, 11, C(40, 40, 46))
	local head = box(x, 11, z, 1.6, 1.4, 1.6, color or C(255, 236, 170), M.Neon)
	local l = Instance.new("PointLight")
	l.Range = 16
	l.Brightness = 1.2
	l.Color = head.Color
	l.Parent = head
end

local function bench(x, z, rot)
	local base = at(x, 0, z) * CFrame.Angles(0, rot or 0, 0)
	boxCF(base * CFrame.new(0, 1.6, 0), Vector3.new(6, 0.4, 1.8), WOOD, M.WoodPlanks)
	boxCF(base * CFrame.new(0, 2.8, 0.8), Vector3.new(6, 1.4, 0.3), WOOD, M.WoodPlanks)
	boxCF(base * CFrame.new(-2.5, 0.8, 0), Vector3.new(0.4, 1.6, 1.6), C(40, 40, 46))
	boxCF(base * CFrame.new(2.5, 0.8, 0), Vector3.new(0.4, 1.6, 1.6), C(40, 40, 46))
end

-- crenellated wall from (x1,z1) to (x2,z2)
local function castleWall(x1, z1, x2, z2, h, t, color)
	local dx, dz = x2 - x1, z2 - z1
	local len = math.sqrt(dx * dx + dz * dz)
	local cf = CFrame.lookAt(CENTER + Vector3.new((x1 + x2) / 2, h / 2, (z1 + z2) / 2), CENTER + Vector3.new(x2, h / 2, z2))
	decor(boxCF(cf, Vector3.new(t, h, len + 0.5), color, M.Cobblestone))
	local n = math.floor(len / 6)
	for i = 0, n - 1 do
		local off = -len / 2 + 3 + i * 6
		decor(boxCF(cf * CFrame.new(0, h / 2 + 1.5, off), Vector3.new(t + 0.4, 3, 3), color, M.Cobblestone))
	end
	-- a darker band near the bottom
	decor(boxCF(cf * CFrame.new(0, -h / 2 + 1.5, 0), Vector3.new(t + 0.6, 3, len + 0.6), color:Lerp(Color3.new(0, 0, 0), 0.15)))
end

local function coneRoof(x, y, z, r, h, color)
	local steps = 6
	for i = 0, steps - 1 do
		local rr = r * (1 - i / steps)
		decor(cyl(x, y + i * (h / steps), z, rr, h / steps + 0.05, color))
	end
	decor(cyl(x, y + h, z, 0.25, 6, C(60, 60, 66)))
	decor(box(x + 1.6, y + h + 3.6, z, 3, 2, 0.15, C(200, 40, 40)))
end

local function castleTower(x, z, r, h, color, roof)
	decor(cyl(x, 0, z, r, h, color, M.Cobblestone))
	decor(cyl(x, h, z, r + 1, 1.5, color:Lerp(Color3.new(0, 0, 0), 0.1), M.Cobblestone))
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		decor(box(x + math.cos(a) * r, h + 1.5, z + math.sin(a) * r, 2.4, 3, 2.4, color, M.SmoothPlastic, -a))
	end
	-- narrow windows
	for k = 1, 3 do
		local a = math.atan2(-z, -x) + (k - 2) * 0.6
		decor(box(x + math.cos(a) * (r - 0.3), h * 0.45 + k * 4, z + math.sin(a) * (r - 0.3), 1.2, 3, 1.2, C(30, 30, 36), M.SmoothPlastic, -a))
	end
	if roof then
		coneRoof(x, h + 1.5, z, r + 1.5, r * 1.6, roof)
	end
end

local function flag(x, y, z, color, rot)
	decor(cyl(x, y, z, 0.2, 10, C(60, 60, 66)))
	decor(boxCF(at(x, y + 8, z) * CFrame.Angles(0, rot or 0, 0) * CFrame.new(2.2, 0, 0), Vector3.new(4.4, 2.8, 0.15), color))
end

-- CASTLE ---------------------------------------------------------------------------------------
local function buildCastle()
	sky(14, C(150, 150, 165))
	baseplate(C(91, 154, 76))
	-- stone paths: a cross to the gate and keep, and a plaza round the fountain
	local path = C(180, 175, 165)
	box(0, 0, 0, 18, 0.2, 340, path)
	box(0, 0, 0, 340, 0.2, 18, path)
	cyl(0, 0, 0, 36, 0.25, path)
	-- fountain
	cyl(0, 0.25, 0, 13, 2.6, STONE)
	cyl(0, 0.3, 0, 11.5, 2.6, C(80, 160, 230))
	cyl(0, 0.3, 0, 2.2, 8, STONE)
	cyl(0, 8, 0, 5, 1.2, STONE)
	cyl(0, 8.4, 0, 4.2, 1, C(80, 160, 230))
	ball(0, 10.5, 0, 2.4, STONE)
	-- market stalls on the diagonals
	local stripes = { C(196, 40, 28), C(13, 105, 172), C(75, 151, 75), C(245, 205, 48) }
	ring(4, 58, math.pi / 4, function(x, z, a, i)
		local base = at(x, 0, z) * CFrame.Angles(0, -a + math.pi / 2, 0)
		boxCF(base * CFrame.new(0, 1.8, 0), Vector3.new(12, 3.6, 4), WOOD)
		for _, px in ipairs({ -5.6, 5.6 }) do
			for _, pz in ipairs({ -2.6, 2.6 }) do
				boxCF(base * CFrame.new(px, 4, pz), Vector3.new(0.6, 8, 0.6), DARKWOOD)
			end
		end
		for k = 0, 5 do
			local col = if k % 2 == 0 then stripes[i] else C(245, 245, 240)
			boxCF(base * CFrame.new(-5 + k * 2, 8.4, 0) * CFrame.Angles(math.rad(12), 0, 0), Vector3.new(2, 0.4, 7), col)
		end
	end)
	-- low stone walls for cover
	ring(6, 72, 0, function(x, z, a)
		local cf = at(x, 2.5, z) * CFrame.Angles(0, -a, 0)
		boxCF(cf, Vector3.new(3, 5, 16), STONE)
		boxCF(cf * CFrame.new(0, 3, -5), Vector3.new(3, 1.5, 5), STONE)
	end)
	-- trees between the paths
	ring(8, 145, math.pi / 8, function(x, z)
		tree(x, z, 1.3)
	end)
	ring(4, 95, math.pi / 4 + 0.35, function(x, z)
		tree(x, z, 1)
	end)
	-- banners along the paths
	for _, d in ipairs({ 30, 52 }) do
		for _, s in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
			flag(s[1] * d + s[2] * 12, 0, s[2] * d + s[1] * 12, C(196, 40, 28), math.atan2(s[2], s[1]))
		end
	end
	-- the castle walls all around (just outside the arena)
	local R, H = 182, 34
	for i = 0, 15 do
		local a1, a2 = i / 16 * math.pi * 2, (i + 1) / 16 * math.pi * 2
		castleWall(math.cos(a1) * R, math.sin(a1) * R, math.cos(a2) * R, math.sin(a2) * R, H, 8, STONE)
		castleTower(math.cos(a1) * R, math.sin(a1) * R, 8, H + 12, STONE, if i % 2 == 0 then C(30, 70, 150) else nil)
	end
	-- gatehouse (south)
	decor(box(0, 0, R, 30, H + 8, 14, DARKSTONE))
	decor(box(0, 0, R - 7.2, 16, 22, 0.6, C(40, 30, 26)))
	for k = -3, 3 do
		decor(box(k * 2.2, 0, R - 7.6, 0.5, 22, 0.5, C(60, 60, 66)))
	end
	castleTower(-18, R, 10, H + 18, STONE, C(196, 40, 28))
	castleTower(18, R, 10, H + 18, STONE, C(196, 40, 28))
	-- the massive keep (north, behind the walls)
	local KZ = -255
	decor(box(0, 0, KZ, 120, 86, 70, STONE))
	decor(box(0, 0, KZ + 35.5, 124, 6, 1, DARKSTONE))
	for k = 0, 4 do -- window rows
		for w = -3, 3 do
			decor(box(w * 15, 22 + k * 13, KZ + 35.3, 3, 7, 0.8, C(30, 30, 36)))
		end
	end
	decor(box(0, 0, KZ + 35.4, 18, 24, 1, C(70, 46, 34))) -- great door
	decor(box(0, 86, KZ, 124, 2, 74, DARKSTONE))
	for i = 0, 19 do
		decor(box(-60 + i * 6.3, 88, KZ + 35, 3, 4, 3, STONE))
	end
	for _, c in ipairs({ { -60, KZ + 35 }, { 60, KZ + 35 }, { -60, KZ - 35 }, { 60, KZ - 35 } }) do
		castleTower(c[1], c[2], 15, 112, STONE, C(196, 40, 28))
	end
	castleTower(0, KZ - 10, 18, 140, STONE, C(196, 40, 28))
	for _, x in ipairs({ -36, -12, 12, 36 }) do -- long banners hanging on the keep
		decor(box(x, 40, KZ + 35.6, 7, 34, 0.4, C(196, 40, 28)))
		decor(box(x, 52, KZ + 35.8, 3, 3, 0.4, C(245, 205, 48)))
	end
end

-- BEACH ----------------------------------------------------------------------------------------
local function buildBeach()
	sky(13, C(160, 165, 175), C(200, 230, 255))
	-- water all around and the island
	local water = box(0, -6, 0, 1400, 5.4, 1400, C(52, 152, 219), M.SmoothPlastic)
	water.Name = "Water"
	water.Transparency = 0.05
	cyl(0, -3, 0, 186, 3.2, C(240, 225, 170)) -- wet sand edge
	local sand = cyl(0, -3, 0, 176, 3, C(246, 215, 150))
	sand.Name = "Baseplate"
	studs(sand, 0.85)
	-- palms
	ring(10, 145, 0.2, function(x, z)
		palm(x, z)
	end)
	ring(5, 62, 0.5, function(x, z)
		palm(x, z)
	end)
	-- umbrellas and towels
	local cols = { C(196, 40, 28), C(13, 105, 172), C(245, 205, 48), C(75, 151, 75), C(255, 102, 204), C(255, 140, 40) }
	ring(6, 88, 0.1, function(x, z, a, i)
		cyl(x, 0, z, 0.25, 8, C(240, 240, 240))
		cyl(x, 8, z, 6, 0.5, cols[i])
		cyl(x, 8.4, z, 2.5, 0.5, C(250, 250, 250))
		box(x + math.sin(a) * 4, 0, z - math.cos(a) * 4, 3.2, 0.2, 6, cols[(i % 6) + 1], M.SmoothPlastic, -a)
	end)
	-- sandcastles
	ring(3, 40, 1, function(x, z)
		box(x, 0, z, 6, 2.4, 6, C(230, 196, 130))
		for _, o in ipairs({ { -2.6, -2.6 }, { 2.6, -2.6 }, { -2.6, 2.6 }, { 2.6, 2.6 } }) do
			cyl(x + o[1], 0, z + o[2], 1.1, 4, C(230, 196, 130))
		end
		flag(x, 4, z, C(196, 40, 28), 0)
	end)
	-- lifeguard tower
	local lx, lz = 75, -75
	for _, o in ipairs({ { -3, -3 }, { 3, -3 }, { -3, 3 }, { 3, 3 } }) do
		box(lx + o[1], 0, lz + o[2], 0.8, 9, 0.8, C(240, 240, 240))
	end
	box(lx, 9, lz, 8, 0.6, 8, C(196, 40, 28))
	box(lx, 9.6, lz, 6, 5, 6, C(196, 40, 28))
	box(lx, 14.6, lz, 8, 0.6, 8, C(240, 240, 240))
	wedge(at(lx, 4.5, lz + 7) * CFrame.Angles(0, math.pi, 0), Vector3.new(3, 9, 6), C(240, 240, 240))
	-- beach bar hut
	local bx, bz = -70, 60
	box(bx, 0, bz, 14, 3.4, 4, C(190, 140, 90))
	for _, o in ipairs({ { -6, -4 }, { 6, -4 }, { -6, 4 }, { 6, 4 } }) do
		cyl(bx + o[1], 0, bz + o[2], 0.5, 9, C(200, 165, 110))
	end
	wedge(at(bx, 10.5, bz - 2.5) * CFrame.Angles(0, 0, 0), Vector3.new(16, 3, 6), C(214, 178, 100))
	wedge(at(bx, 10.5, bz + 2.5) * CFrame.Angles(0, math.pi, 0), Vector3.new(16, 3, 6), C(214, 178, 100))
	-- giant lighthouse offshore
	local hx, hz = 170, -170
	decor(cyl(hx, -3, hz, 22, 6, C(130, 125, 120)))
	for k = 0, 6 do
		decor(cyl(hx, 3 + k * 12, hz, 11 - k * 0.6, 12.1, if k % 2 == 0 then C(240, 240, 240) else C(196, 40, 28)))
	end
	decor(cyl(hx, 87, hz, 9, 1.5, C(40, 40, 46)))
	decor(cyl(hx, 88.5, hz, 5.5, 8, C(140, 230, 255), M.Neon)).Transparency = 0.2
	decor(cyl(hx, 96.5, hz, 7, 1.5, C(40, 40, 46)))
	decor(ball(hx, 99, hz, 9, C(196, 40, 28)))
	-- wooden pier and pirate ship
	local px = -60
	for k = 0, 10 do
		decor(box(px, 0.6, 170 + k * 8, 10, 0.6, 7.6, WOOD))
		decor(cyl(px - 4.5, -4, 170 + k * 8, 0.5, 5, DARKWOOD))
		decor(cyl(px + 4.5, -4, 170 + k * 8, 0.5, 5, DARKWOOD))
	end
	local sx, sz = px - 36, 236
	decor(box(sx, -3, sz, 26, 12, 80, C(110, 70, 45)))
	decor(box(sx, 9, sz, 27, 1.4, 81, C(80, 50, 32)))
	decor(wedge(at(sx, 3, sz + 50) * CFrame.Angles(0, math.pi, 0), Vector3.new(26, 12, 20), C(110, 70, 45)))
	decor(box(sx, 9, sz - 34, 26, 10, 14, C(95, 60, 40)))
	for k, mz in ipairs({ -12, 8, 26 }) do
		local mh = if k == 2 then 70 else 56
		decor(cyl(sx, 10, sz + mz, 1, mh, DARKWOOD))
		decor(box(sx, 22, sz + mz, 30, 22, 0.6, C(245, 240, 225)))
		decor(box(sx, 46, sz + mz, 24, 16, 0.6, C(245, 240, 225)))
	end
	decor(box(sx, 81, sz + 8, 0.2, 4, 7, C(20, 20, 24)))
	decor(ball(sx, 82.5, sz + 6.5, 1.4, C(240, 240, 240)))
end

-- VOLCANO --------------------------------------------------------------------------------------
local function buildVolcano()
	sky(15, C(160, 130, 120), C(255, 190, 150))
	baseplate(C(84, 74, 72))
	-- stone fighting ring in the middle
	cyl(0, 0, 0, 34, 1, C(120, 110, 108))
	cyl(0, 0, 0, 28, 1.2, C(98, 90, 88))
	ring(4, 31, math.pi / 4, function(x, z)
		cyl(x, 1, z, 1.8, 5, DARKSTONE)
		local f = cyl(x, 6, z, 2.2, 1, C(60, 55, 55))
		local fire = Instance.new("Fire")
		fire.Size = 5
		fire.Heat = 9
		fire.Parent = f
	end)
	-- lava pools near the edge, ringed by rocks
	ring(4, 146, 0.4, function(x, z, a)
		lava(x, z, 22, 16)
		for k = 0, 5 do
			local aa = k / 6 * math.pi * 2
			rock(x + math.cos(aa) * 13, z + math.sin(aa) * 10, 0.9, C(60, 52, 50))
		end
		local _ = a
	end)
	-- basalt pillar clusters
	ring(6, 80, 0, function(x, z)
		for k, o in ipairs({ { 0, 0, 13 }, { 3.2, 1, 9 }, { -2.6, 2.4, 7 } }) do
			cyl(x + o[1], 0, z + o[2], 2.2 - k * 0.2, o[3], C(52, 48, 50))
		end
	end)
	-- dead trees
	ring(7, 112, 0.25, function(x, z)
		cyl(x, 0, z, 0.8, 10, C(40, 34, 32))
		boxCF(at(x + 1.5, 7, z) * CFrame.Angles(0, 0, math.rad(-40)), Vector3.new(0.6, 5, 0.6), C(40, 34, 32))
		boxCF(at(x - 1.4, 8.5, z) * CFrame.Angles(0, 0, math.rad(35)), Vector3.new(0.5, 4, 0.5), C(40, 34, 32))
	end)
	-- the huge volcano (north)
	local VZ = -320
	local layers = 12
	for i = 0, layers - 1 do
		local r = 170 - i * 11.5
		decor(cyl(0, i * 12, VZ, r, 12.2, C(96, 80, 74):Lerp(C(64, 52, 50), i / layers)))
	end
	decor(cyl(0, layers * 12 - 1, VZ, 30, 1.6, C(255, 110, 20), M.Neon))
	for k = -1, 1 do -- lava streams running down
		local a = math.pi / 2 + k * 0.45
		local cf = at(math.cos(a) * 103, 72, VZ + math.sin(a) * 103) * CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(math.rad(44), 0, 0)
		decor(boxCF(cf, Vector3.new(8, 1.5, 150), C(255, 110, 20), M.Neon))
	end
	local smokeHolder = decor(box(0, layers * 12, VZ, 40, 4, 40, C(0, 0, 0)))
	smokeHolder.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(C(90, 85, 85), C(160, 155, 150))
	pe.Size = NumberSequence.new(20, 60)
	pe.Transparency = NumberSequence.new(0.3, 1)
	pe.Lifetime = NumberRange.new(8, 12)
	pe.Rate = 4
	pe.Speed = NumberRange.new(10, 16)
	pe.SpreadAngle = Vector2.new(15, 15)
	pe.Parent = smokeHolder
end

-- SNOWY PEAKS ----------------------------------------------------------------------------------
local function buildSnow()
	sky(13, C(170, 180, 200), C(225, 235, 255))
	baseplate(C(238, 243, 250))
	-- frozen pond
	cyl(0, 0, 0, 30, 0.3, C(170, 215, 240), M.Ice)
	cyl(0, 0, 0, 32, 0.2, C(250, 252, 255))
	-- pines with snow
	ring(10, 145, 0.15, function(x, z)
		pine(x, z, 1.5, true)
	end)
	ring(6, 88, 0.4, function(x, z)
		pine(x, z, 1.1, true)
	end)
	-- snowmen
	ring(4, 52, math.pi / 4, function(x, z, a)
		ball(x, 2.2, z, 4.6, C(250, 250, 255))
		ball(x, 5.6, z, 3.4, C(250, 250, 255))
		ball(x, 8.1, z, 2.4, C(250, 250, 255))
		local face = at(x, 8.1, z) * CFrame.Angles(0, -a - math.pi / 2, 0)
		wedge(face * CFrame.new(0, 0, -1.6) * CFrame.Angles(math.rad(90), 0, 0), Vector3.new(0.4, 1.4, 0.4), C(255, 140, 40))
		cyl(x, 9.1, z, 1.1, 1.6, C(30, 30, 34))
		cyl(x, 9.1, z, 1.6, 0.2, C(30, 30, 34))
	end)
	-- igloos
	ring(2, 72, 0.9, function(x, z, a)
		ball(x, 0, z, 16, C(245, 250, 255))
		boxCF(at(x, 2.2, z) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -8), Vector3.new(4.5, 4.5, 4), C(240, 246, 255))
		boxCF(at(x, 2, z) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -10.1), Vector3.new(3, 3.6, 0.2), C(40, 50, 70))
	end)
	-- lamps
	ring(6, 62, 0, function(x, z)
		lamp(x, z)
	end)
	-- ski lodge (north)
	local LZ = -200
	decor(box(0, 0, LZ, 80, 26, 40, C(120, 80, 55)))
	for k = 0, 8 do -- log lines
		decor(box(0, 2 + k * 2.8, LZ + 20.3, 80.4, 0.5, 0.4, C(95, 62, 42)))
	end
	decor(wedge(at(0, 38, LZ - 11), Vector3.new(86, 24, 22), C(90, 55, 40)))
	decor(wedge(at(0, 38, LZ + 11) * CFrame.Angles(0, math.pi, 0), Vector3.new(86, 24, 22), C(90, 55, 40)))
	for w = -3, 3 do
		if w ~= 0 then
			decor(box(w * 10, 8, LZ + 20.4, 5, 6, 0.4, C(255, 210, 120), M.Neon))
		end
	end
	decor(box(0, 0, LZ + 20.4, 9, 14, 0.5, C(70, 46, 34)))
	decor(box(30, 26, LZ, 6, 30, 6, DARKSTONE))
	-- stepped mountains all around
	ring(9, 330, 0.2, function(x, z, a, i)
		local base = 170 + (i % 3) * 30
		local steps = 9
		for k = 0, steps - 1 do
			local w = base * (1 - k / steps)
			local col = if k >= steps - 3 then C(250, 252, 255) else C(120, 130, 150):Lerp(C(150, 160, 178), k / steps)
			decor(box(x, k * 17, z, w, 17.2, w, col, M.SmoothPlastic, a + k * 0.1))
		end
	end)
	-- falling snow over the arena
	local cloud = decor(box(0, 80, 0, 340, 1, 340, C(0, 0, 0)))
	cloud.Transparency = 1
	local snow = Instance.new("ParticleEmitter")
	snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	snow.Color = ColorSequence.new(C(255, 255, 255))
	snow.Size = NumberSequence.new(0.5)
	snow.Lifetime = NumberRange.new(10, 14)
	snow.Rate = 120
	snow.Speed = NumberRange.new(5, 8)
	snow.EmissionDirection = Enum.NormalId.Bottom
	snow.SpreadAngle = Vector2.new(10, 10)
	snow.Parent = cloud
end

-- SKY CITY -------------------------------------------------------------------------------------
local function buildCity()
	sky(14, C(160, 165, 180), C(210, 225, 255))
	baseplate(C(200, 200, 205))
	-- roads with dashed lines, sidewalks
	local asphalt = C(60, 62, 68)
	box(0, 0, 0, 28, 0.2, 360, asphalt)
	box(0, 0, 0, 360, 0.2, 28, asphalt)
	for k = -16, 16 do
		if math.abs(k) > 2 then
			box(0, 0.2, k * 10, 0.8, 0.05, 5, C(245, 205, 48))
			box(k * 10, 0.2, 0, 5, 0.05, 0.8, C(245, 205, 48))
		end
	end
	-- park in the middle
	cyl(0, 0, 0, 34, 0.4, C(220, 220, 225))
	cyl(0, 0, 0, 30, 0.5, C(91, 154, 76))
	cyl(0, 0.5, 0, 9, 2, STONE)
	cyl(0, 0.6, 0, 8, 2, C(80, 160, 230))
	cyl(0, 0.5, 0, 1.4, 7, STONE)
	ring(6, 22, 0.5, function(x, z)
		tree(x, z, 0.9)
	end)
	ring(4, 15, math.pi / 4, function(x, z, a)
		bench(x, z, -a + math.pi / 2)
	end)
	-- parked cars along the roads
	local carCols = { C(196, 40, 28), C(13, 105, 172), C(245, 205, 48), C(240, 240, 240), C(30, 30, 34), C(75, 151, 75), C(255, 140, 40), C(150, 90, 200) }
	local spots = { { 9, 55 }, { -9, 80 }, { 9, -60 }, { -9, -88 }, { 55, -9 }, { 82, 9 }, { -58, 9 }, { -86, -9 } }
	for i, sp in ipairs(spots) do
		local alongZ = math.abs(sp[1]) < 20
		local cf = at(sp[1], 0, sp[2]) * CFrame.Angles(0, if alongZ then 0 else math.pi / 2, 0)
		boxCF(cf * CFrame.new(0, 1.8, 0), Vector3.new(5, 2, 10), carCols[i])
		boxCF(cf * CFrame.new(0, 3.5, 0.5), Vector3.new(4.6, 1.6, 5.4), C(160, 200, 230), M.Glass)
		for _, w in ipairs({ { -2.4, -3.2 }, { 2.4, -3.2 }, { -2.4, 3.2 }, { 2.4, 3.2 } }) do
			P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 2, 2), CFrame = cf * CFrame.new(w[1], 1, w[2]), Color = C(30, 30, 34) })
		end
	end
	-- lamps and planters
	for _, d in ipairs({ 45, 75, 140 }) do
		for _, s in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
			lamp(s[1] * 17, s[2] * d, C(255, 240, 200))
			lamp(s[1] * d, s[2] * 17, C(255, 240, 200))
		end
	end
	ring(8, 90, math.pi / 8, function(x, z)
		box(x, 0, z, 8, 2.4, 8, C(150, 150, 155))
		box(x, 2.4, z, 7, 0.4, 7, C(91, 154, 76))
		ball(x, 4.5, z, 5, C(60, 140, 60))
	end)
	-- skyscrapers all around
	local towerCols = { C(170, 200, 230), C(235, 235, 240), C(205, 190, 165), C(60, 70, 100), C(150, 170, 190), C(225, 210, 200) }
	ring(18, 235, 0.1, function(x, z, a, i)
		local w = 40 + (i % 3) * 10
		local h = 90 + ((i * 37) % 130)
		local col = towerCols[(i % #towerCols) + 1]
		local rot = -a + math.pi / 2
		decor(box(x, 0, z, w, h, w, col, M.SmoothPlastic, rot))
		for k = 1, math.floor(h / 10) - 1 do -- window bands
			decor(box(x, k * 10, z, w + 0.4, 3, w + 0.4, col:Lerp(C(40, 60, 90), 0.45), M.SmoothPlastic, rot))
		end
		decor(box(x, h, z, w + 2, 2, w + 2, col:Lerp(Color3.new(0, 0, 0), 0.2), M.SmoothPlastic, rot))
		if i % 3 == 0 then
			decor(cyl(x, h + 2, z, 0.5, 20, C(200, 200, 205)))
			decor(ball(x, h + 22, z, 1.6, C(255, 60, 60), M.Neon))
		end
	end)
	-- the giant tower (north)
	local TZ = -300
	decor(box(0, 0, TZ, 70, 220, 70, C(90, 110, 140)))
	for k = 1, 21 do
		decor(box(0, k * 10, TZ, 70.6, 3, 70.6, C(50, 65, 90)))
	end
	decor(box(0, 220, TZ, 54, 80, 54, C(110, 130, 160)))
	decor(cyl(0, 300, TZ, 34, 10, C(235, 235, 240)))
	decor(cyl(0, 302, TZ, 34.6, 4, C(120, 200, 255), M.Neon))
	decor(box(0, 310, TZ, 30, 30, 30, C(110, 130, 160)))
	decor(cyl(0, 340, TZ, 1.5, 70, C(220, 220, 225)))
	decor(ball(0, 411, TZ, 3.5, C(255, 60, 60), M.Neon))
end

-- JUNGLE TEMPLE --------------------------------------------------------------------------------
local function buildJungle()
	sky(13, C(150, 165, 150), C(210, 240, 215))
	baseplate(C(80, 140, 70))
	local mossy = C(130, 140, 105)
	local temple = C(176, 160, 125)
	-- river across the arena with sandy banks and two bridges
	box(0, 0, 40, 360, 0.15, 30, C(214, 190, 140))
	local river = box(0, 0, 40, 360, 0.2, 22, C(60, 150, 200), M.SmoothPlastic)
	river.Name = "River"
	for _, bx in ipairs({ -45, 55 }) do
		for k = -6, 6 do
			local y = 1.2 + math.cos(k / 6 * math.pi / 2) * 2.5
			box(bx, y - 0.4, 40 + k * 2.4, 10, 0.6, 2.2, WOOD)
		end
		for _, side in ipairs({ -5, 5 }) do
			box(bx + side, 0, 40, 0.5, 5, 30, DARKWOOD).Transparency = 0
		end
	end
	-- jungle trees with vines
	ring(12, 145, 0.1, function(x, z)
		cyl(x, 0, z, 1.4, 18, C(100, 75, 55))
		ball(x, 20, z, 16, C(45, 120, 50))
		ball(x + 5, 17, z + 2, 10, C(55, 135, 55))
		ball(x - 4, 18, z - 3, 10, C(40, 110, 45))
		for k = 1, 3 do
			box(x + rng:NextNumber(-5, 5), 6, z + rng:NextNumber(-5, 5), 0.3, 10, 0.3, C(60, 140, 60))
		end
	end)
	ring(6, 90, 0.5, function(x, z)
		cyl(x, 0, z, 1, 12, C(100, 75, 55))
		ball(x, 13, z, 11, C(55, 135, 55))
	end)
	-- ruins: broken pillars, a fallen one, stone heads
	ring(6, 60, 0.25, function(x, z, _, i)
		if i % 3 == 0 then
			P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(14, 4, 4), CFrame = at(x, 2, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = mossy })
		else
			cyl(x, 0, z, 2.2, rng:NextInteger(6, 12), temple)
			cyl(x, 0, z, 2.8, 1.2, mossy)
		end
	end)
	ring(3, 112, 1.1, function(x, z, a)
		local head = at(x, 0, z) * CFrame.Angles(0, -a - math.pi / 2, 0)
		boxCF(head * CFrame.new(0, 5, 0), Vector3.new(8, 10, 7), mossy)
		boxCF(head * CFrame.new(-1.8, 6.5, -3.6), Vector3.new(2, 1, 0.4), C(40, 40, 36))
		boxCF(head * CFrame.new(1.8, 6.5, -3.6), Vector3.new(2, 1, 0.4), C(40, 40, 36))
		boxCF(head * CFrame.new(0, 4.6, -3.9), Vector3.new(1.4, 2.6, 1), mossy)
		boxCF(head * CFrame.new(0, 2.6, -3.6), Vector3.new(4, 0.6, 0.4), C(40, 40, 36))
	end)
	ring(4, 30, 0.8, function(x, z)
		rock(x, z, 1, mossy)
	end)
	-- the massive step pyramid (north)
	local PZ = -270
	for k = 0, 8 do
		local w = 170 - k * 16
		decor(box(0, k * 12, PZ, w, 12.1, w, if k % 2 == 0 then temple else temple:Lerp(mossy, 0.5)))
	end
	for k = 0, 17 do -- front staircase
		decor(box(0, k * 6, PZ + 85 - k * 4.4, 22, 6.1, 4.6, temple:Lerp(Color3.new(1, 1, 1), 0.08)))
	end
	decor(box(0, 108, PZ, 30, 18, 30, temple))
	decor(box(0, 108, PZ + 15.2, 10, 12, 0.6, C(30, 26, 22)))
	decor(box(0, 126, PZ, 34, 3, 34, mossy))
	for _, x in ipairs({ -12, 12 }) do
		local b = decor(cyl(x, 108, PZ + 18, 2, 4, C(80, 70, 60)))
		local fire = Instance.new("Fire")
		fire.Size = 6
		fire.Parent = b
	end
	-- vines hanging down the pyramid
	for k = 1, 10 do
		local x = rng:NextNumber(-70, 70)
		decor(box(x, rng:NextNumber(20, 60), PZ + 70 - math.abs(x) * 0.1, 1.2, rng:NextNumber(10, 25), 0.4, C(60, 140, 60)))
	end
end

-- WILD WEST ------------------------------------------------------------------------------------
local function buildWest()
	sky(15, C(170, 150, 130), C(255, 225, 180))
	baseplate(C(214, 170, 110))
	local dirt = C(176, 132, 84)
	box(0, 0, 0, 340, 0.15, 26, dirt) -- main street
	cyl(0, 0, 0, 30, 0.2, dirt)
	-- well in the middle
	cyl(0, 0.2, 0, 5, 3.2, STONE)
	cyl(0, 0.3, 0, 4, 3.2, C(40, 50, 60))
	for _, x in ipairs({ -4, 4 }) do
		box(x, 3.4, 0, 0.6, 6, 0.6, DARKWOOD)
	end
	wedge(at(0, 10.4, -1.8), Vector3.new(10, 2, 3.6), C(150, 60, 40))
	wedge(at(0, 10.4, 1.8) * CFrame.Angles(0, math.pi, 0), Vector3.new(10, 2, 3.6), C(150, 60, 40))
	-- cacti near the edge
	local cactus = C(80, 140, 70)
	ring(8, 140, 0.35, function(x, z, _, i)
		local h = 8 + (i % 3) * 2
		cyl(x, 0, z, 1.3, h, cactus)
		ball(x, h, z, 2.6, cactus)
		cyl(x + 2.2, h * 0.45, z, 0.8, 4, cactus)
		box(x + 1.3, h * 0.45, z, 1.6, 1.4, 1.4, cactus)
		cyl(x - 2, h * 0.6, z, 0.7, 3, cactus)
		box(x - 1.2, h * 0.6, z, 1.4, 1.2, 1.2, cactus)
	end)
	-- covered wagon
	local wx, wz = 40, 55
	box(wx, 2, wz, 7, 3, 14, WOOD)
	for k = -2, 2 do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(14, 8, 8), CFrame = at(wx, 5.2, wz + k * 2.8) * CFrame.Angles(0, math.pi / 2, 0), Color = C(240, 230, 210) })
	end
	for _, o in ipairs({ { -3.8, -5 }, { 3.8, -5 }, { -3.8, 5 }, { 3.8, 5 } }) do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 4.4, 4.4), CFrame = at(wx + o[1], 2.2, wz + o[2]), Color = DARKWOOD })
	end
	-- water troughs round the well
	ring(4, 40, math.pi / 4, function(x, z, a)
		box(x, 0, z, 8, 2.4, 3, DARKWOOD, M.SmoothPlastic, -a)
		box(x, 2.0, z, 7.2, 0.3, 2.2, C(80, 150, 200), M.SmoothPlastic, -a)
	end)
	ring(5, 92, 1.0, function(x, z)
		ball(x, 1.6, z, 3.2, C(150, 110, 60))
	end)
	-- western storefronts round the edge (false fronts, you can't go in)
	local fronts = { C(150, 90, 60), C(120, 140, 160), C(190, 160, 120), C(160, 70, 60), C(110, 90, 70), C(200, 180, 150) }
	ring(14, 186, 0.1, function(x, z, a, i)
		local cf = at(x, 0, z) * CFrame.Angles(0, -a - math.pi / 2, 0)
		local w = 26
		local h = 18 + (i % 3) * 5
		decor(boxCF(cf * CFrame.new(0, h / 2, 0), Vector3.new(w, h, 14), fronts[(i % #fronts) + 1]))
		decor(boxCF(cf * CFrame.new(0, h + 2, -6.8), Vector3.new(w, 4, 0.6), fronts[(i % #fronts) + 1]:Lerp(Color3.new(1, 1, 1), 0.15)))
		decor(boxCF(cf * CFrame.new(0, 8, -9.5), Vector3.new(w, 0.4, 6), DARKWOOD)) -- porch roof
		for _, px in ipairs({ -w / 2 + 1, 0, w / 2 - 1 }) do
			decor(boxCF(cf * CFrame.new(px, 4, -12), Vector3.new(0.6, 8, 0.6), DARKWOOD))
		end
		decor(boxCF(cf * CFrame.new(0, 3.5, -7.1), Vector3.new(4, 7, 0.4), C(60, 40, 30)))
		decor(boxCF(cf * CFrame.new(-7, 5, -7.1), Vector3.new(4, 3, 0.4), C(40, 50, 60)))
		decor(boxCF(cf * CFrame.new(7, 5, -7.1), Vector3.new(4, 3, 0.4), C(40, 50, 60)))
	end)
	-- big water tower
	local tx, tz = 0, -235
	for _, o in ipairs({ { -10, -10 }, { 10, -10 }, { -10, 10 }, { 10, 10 } }) do
		decor(box(tx + o[1], 0, tz + o[2], 2, 50, 2, DARKWOOD))
	end
	decor(cyl(tx, 50, tz, 16, 22, WOOD))
	for k = 0, 2 do
		decor(cyl(tx, 53 + k * 7, tz, 16.3, 1, C(60, 60, 66)))
	end
	for k = 0, 5 do
		decor(cyl(tx, 72 + k * 1.6, tz, 17 - k * 3, 1.7, C(150, 60, 40)))
	end
	-- red rock mesas around
	ring(8, 330, 0.3, function(x, z, a, i)
		local w = 120 + (i % 3) * 30
		local h = 70 + (i % 4) * 18
		decor(box(x, 0, z, w, h, w * 0.7, C(190, 100, 60), M.SmoothPlastic, a))
		decor(box(x, h * 0.35, z, w + 2, 6, w * 0.7 + 2, C(160, 80, 50), M.SmoothPlastic, a))
		decor(box(x, h, z, w * 0.8, 10, w * 0.55, C(200, 115, 70), M.SmoothPlastic, a))
	end)
end

-- CANDY LAND -----------------------------------------------------------------------------------
local function buildCandy()
	sky(14, C(180, 160, 190), C(255, 220, 240))
	baseplate(C(236, 164, 196))
	local swirl = { C(255, 80, 120), C(120, 200, 255), C(255, 220, 80), C(150, 230, 120), C(190, 120, 255), C(255, 150, 60) }
	-- candy canes
	local function cane(x, z, h, rot)
		for k = 0, math.floor(h / 3) - 1 do
			cyl(x, k * 3, z, 1.4, 3.05, if k % 2 == 0 then C(230, 40, 50) else C(250, 250, 250))
		end
		local top = at(x, h, z) * CFrame.Angles(0, rot, 0)
		for k = 0, 5 do
			local ang = k / 5 * math.pi
			local cf = top * CFrame.new(-math.cos(ang) * 3 + 3, math.sin(ang) * 3, 0)
			P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.9, 2.9, 2.9), CFrame = cf, Color = if k % 2 == 0 then C(230, 40, 50) else C(250, 250, 250) })
		end
	end
	ring(8, 145, 0.2, function(x, z, a)
		cane(x, z, 18, -a)
	end)
	-- lollipop trees
	ring(6, 88, 0.5, function(x, z, a, i)
		cyl(x, 0, z, 0.5, 12, C(250, 250, 250))
		local cf = at(x, 15, z) * CFrame.Angles(0, -a, 0)
		for k = 0, 3 do
			P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2 + k * 0.05, 10 - k * 2.4, 10 - k * 2.4), CFrame = cf * CFrame.Angles(0, math.pi / 2, 0), Color = if k % 2 == 0 then swirl[i] else C(255, 255, 255) })
		end
	end)
	-- cupcakes
	ring(4, 55, math.pi / 4, function(x, z, _, i)
		cyl(x, 0, z, 5, 5, C(200, 140, 90))
		for k = 0, 9 do
			local aa = k / 10 * math.pi * 2
			box(x + math.cos(aa) * 5, 0, z + math.sin(aa) * 5, 1, 5, 1, C(180, 120, 75), M.SmoothPlastic, -aa)
		end
		ball(x, 6, z, 11, swirl[i + 1])
		ball(x, 11.5, z, 2.4, C(220, 20, 40))
	end)
	-- chocolate bar walls for cover
	ring(6, 72, 0, function(x, z, a)
		local cf = at(x, 3, z) * CFrame.Angles(0, -a, 0)
		boxCF(cf, Vector3.new(3, 6, 14), C(110, 66, 40))
		for gy = -1, 1, 2 do
			for gz = -1, 1 do
				boxCF(cf * CFrame.new(0, gy * 1.4, gz * 4.4), Vector3.new(3.4, 2.2, 3.6), C(125, 76, 46))
			end
		end
	end)
	-- donut in the middle
	for k = 0, 15 do
		local aa = k / 16 * math.pi * 2
		ball(math.cos(aa) * 9, 2.2, math.sin(aa) * 9, 6, C(215, 160, 100))
		ball(math.cos(aa) * 9, 3.6, math.sin(aa) * 9, 5.2, C(255, 140, 190))
	end
	-- giant gingerbread house (north)
	local GZ = -230
	decor(box(0, 0, GZ, 90, 50, 60, C(176, 110, 60)))
	decor(wedge(at(0, 72, GZ - 15), Vector3.new(96, 44, 32), C(255, 245, 250)))
	decor(wedge(at(0, 72, GZ + 15) * CFrame.Angles(0, math.pi, 0), Vector3.new(96, 44, 32), C(255, 245, 250)))
	for k = 0, 6 do -- candy buttons on the roof edge
		decor(ball(-42 + k * 14, 51, GZ + 31, 5, swirl[(k % #swirl) + 1]))
	end
	decor(box(0, 0, GZ + 30.2, 16, 26, 1, C(120, 70, 40)))
	decor(box(0, 26, GZ + 30.3, 18, 2, 1.2, C(255, 255, 255)))
	for _, x in ipairs({ -28, 28 }) do
		decor(box(x, 20, GZ + 30.3, 14, 14, 0.6, C(255, 255, 255)))
		decor(box(x, 21, GZ + 30.6, 11, 11, 0.6, C(120, 200, 255)))
	end
	for k = 0, 4 do
		decor(box(-45 + k * 22.5, 0, GZ + 30.4, 2, 50, 0.8, C(255, 255, 255)))
	end
	-- rainbow arch behind
	local rainbow = { C(255, 70, 70), C(255, 160, 50), C(255, 230, 70), C(90, 220, 110), C(80, 160, 255), C(170, 100, 255) }
	for band, col in ipairs(rainbow) do
		local R = 200 - band * 8
		for k = 0, 24 do
			local ang = k / 24 * math.pi
			decor(P({ Shape = Enum.PartType.Ball, Size = Vector3.new(10, 10, 10), CFrame = at(math.cos(ang) * R, math.sin(ang) * R, -330), Color = col }))
		end
	end
	-- giant ice cream cones round the edge
	ring(4, 260, 0.8, function(x, z, _, i)
		for k = 0, 7 do
			decor(cyl(x, k * 8, z, 2 + k * 1.6, 8.1, C(220, 170, 100)))
		end
		decor(ball(x, 70, z, 30, swirl[i]))
		decor(ball(x, 92, z, 22, swirl[i + 1]))
	end)
end

-- HAUNTED MANOR --------------------------------------------------------------------------------
local function buildHaunted()
	sky(17.4, C(150, 135, 170), C(190, 160, 230))
	baseplate(C(78, 96, 72))
	local grave = C(130, 130, 136)
	-- gravestones in rows
	for row = -3, 3 do
		for col = -5, 5 do
			local x, z = col * 18 + (row % 2) * 9, row * 22 - 10
			local r = math.sqrt(x * x + z * z)
			if r > 40 and r < 92 and math.abs(x) > 14 then
				local rot = 0
				if (row + col) % 3 == 0 then
					box(x, 0, z, 1, 6, 0.8, grave, M.SmoothPlastic, rot)
					box(x, 3.4, z, 3.6, 1, 0.8, grave, M.SmoothPlastic, rot)
				else
					box(x, 0, z, 3.4, 3.6, 0.9, grave, M.SmoothPlastic, rot)
					P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 3.4, 3.4), CFrame = at(x, 3.6, z) * CFrame.Angles(0, rot + math.pi / 2, 0), Color = grave })
				end
				box(x, 0, z + 2.2, 3, 0.3, 4, C(90, 70, 55), M.SmoothPlastic, rot)
			end
		end
	end
	-- pumpkins (some glowing)
	ring(10, 52, 0.3, function(x, z, a, i)
		ball(x, 1.4, z, 3, C(240, 130, 30))
		box(x, 2.8, z, 0.4, 0.8, 0.4, C(70, 120, 50))
		if i % 2 == 0 then
			boxCF(at(x, 1.6, z) * CFrame.Angles(0, -a - math.pi / 2, 0) * CFrame.new(0, 0, -1.4), Vector3.new(1.6, 0.6, 0.3), C(255, 220, 90), M.Neon)
		end
	end)
	-- dead trees
	ring(8, 145, 0.25, function(x, z)
		cyl(x, 0, z, 1.2, 16, C(55, 45, 50))
		boxCF(at(x + 2.6, 12, z) * CFrame.Angles(0, 0, math.rad(-45)), Vector3.new(0.8, 7, 0.8), C(55, 45, 50))
		boxCF(at(x - 2.2, 14, z + 1) * CFrame.Angles(math.rad(20), 0, math.rad(40)), Vector3.new(0.7, 6, 0.7), C(55, 45, 50))
		boxCF(at(x, 16.5, z - 2) * CFrame.Angles(math.rad(-35), 0, 0), Vector3.new(0.6, 5, 0.6), C(55, 45, 50))
	end)
	-- iron fence round the centre and lanterns
	for k = 0, 39 do
		local aa = k / 40 * math.pi * 2
		if k % 10 ~= 0 then
			box(math.cos(aa) * 32, 0, math.sin(aa) * 32, 0.3, 5, 0.3, C(30, 30, 34))
		end
	end
	ring(4, 32, math.pi / 4, function(x, z)
		lamp(x, z, C(190, 255, 170))
	end)
	-- crypt in the middle
	box(0, 0, 0, 16, 1, 16, DARKSTONE)
	box(0, 1, 0, 12, 10, 12, grave)
	wedge(at(0, 13, -3.25), Vector3.new(14, 4, 6.5), DARKSTONE)
	wedge(at(0, 13, 3.25) * CFrame.Angles(0, math.pi, 0), Vector3.new(14, 4, 6.5), DARKSTONE)
	for _, o in ipairs({ { -7, -7 }, { 7, -7 }, { -7, 7 }, { 7, 7 } }) do
		cyl(o[1], 1, o[2], 0.9, 10, C(170, 170, 175))
	end
	box(0, 1, 6.1, 4, 7, 0.3, C(30, 26, 30))
	-- low fog
	local fogHolder = decor(box(0, 0.5, 0, 300, 1, 300, C(0, 0, 0)))
	fogHolder.Transparency = 1
	local fog = Instance.new("ParticleEmitter")
	fog.Texture = "rbxasset://textures/particles/smoke_main.dds"
	fog.Color = ColorSequence.new(C(210, 200, 230))
	fog.Size = NumberSequence.new(10, 16)
	fog.Transparency = NumberSequence.new(0.75, 1)
	fog.Lifetime = NumberRange.new(6, 9)
	fog.Rate = 30
	fog.Speed = NumberRange.new(0.5, 1.5)
	fog.Parent = fogHolder
	-- the haunted mansion (north)
	local HZ = -240
	local wall, roof = C(90, 80, 100), C(50, 42, 60)
	decor(box(0, 0, HZ, 110, 52, 56, wall))
	decor(wedge(at(0, 66, HZ - 14), Vector3.new(114, 28, 30), roof))
	decor(wedge(at(0, 66, HZ + 14) * CFrame.Angles(0, math.pi, 0), Vector3.new(114, 28, 30), roof))
	for k = 0, 1 do
		for w = -4, 4 do
			if not (k == 0 and w == 0) then
				decor(box(w * 12, 10 + k * 20, HZ + 28.2, 5, 9, 0.5, if (w + k) % 3 == 0 then C(40, 36, 46) else C(255, 220, 110), M.Neon))
			end
		end
	end
	decor(box(0, 0, HZ + 28.3, 12, 20, 0.6, C(50, 30, 26)))
	for _, x in ipairs({ -55, 55 }) do -- pointy towers
		decor(box(x, 0, HZ + 20, 22, 80, 22, wall:Lerp(Color3.new(0, 0, 0), 0.1)))
		for k = 0, 5 do
			decor(box(x, 80 + k * 6, HZ + 20, 24 - k * 4, 6.1, 24 - k * 4, roof))
		end
		decor(box(x, 40, HZ + 31.3, 6, 10, 0.5, C(255, 220, 110), M.Neon))
	end
	decor(box(20, 52, HZ - 8, 6, 30, 6, DARKSTONE)) -- chimney
	-- big moon
	local moon = decor(ball(-160, 260, -520, 70, C(250, 245, 220), M.Neon))
	moon.CastShadow = false
end


-- polish: real ground materials, two-tone patches, grass and flowers, air effects and a proper
-- lighting mood for each map (bloom, sun rays, colour grading, haze and clouds) ------------------
local THEMES = {
	Castle = { Ground = M.Grass, Patches = { { C(78, 138, 64), M.Grass }, { C(108, 170, 88), M.Grass }, { C(128, 110, 84), M.Ground } }, Tufts = C(70, 140, 58), Flowers = true, Tint = C(255, 248, 236), Sat = 0.12, Con = 0.1, Bloom = 0.35, Rays = 0.05, Clouds = 0.55, Haze = 1.2, Density = 0.28 },
	Beach = { Ground = M.Sand, Patches = { { C(234, 202, 138), M.Sand }, { C(250, 228, 176), M.Sand } }, Shells = true, Tint = C(255, 250, 238), Sat = 0.15, Con = 0.08, Bloom = 0.4, Rays = 0.08, Clouds = 0.4, Haze = 0.8, Density = 0.24 },
	Volcano = { Ground = M.Basalt, Patches = { { C(58, 50, 48), M.CrackedLava }, { C(40, 34, 34), M.Slate }, { C(72, 60, 56), M.Basalt } }, Embers = true, Tint = C(255, 224, 205), Sat = 0.1, Con = 0.22, Bloom = 0.55, Rays = 0.04, Clouds = 0.85, CloudColor = C(90, 70, 70), Haze = 2.6, Density = 0.36 },
	["Snowy Peaks"] = { Ground = M.Snow, Patches = { { C(214, 232, 250), M.Ice }, { C(196, 222, 244), M.Glacier }, { C(250, 252, 255), M.Snow } }, Tint = C(236, 246, 255), Sat = -0.05, Con = 0.12, Bloom = 0.45, Rays = 0.06, Clouds = 0.7, Haze = 1.6, Density = 0.3 },
	["Sky City"] = { Ground = M.Concrete, Patches = { { C(182, 182, 188), M.Pavement }, { C(168, 168, 174), M.Concrete } }, Tint = C(250, 250, 255), Sat = 0.08, Con = 0.14, Bloom = 0.35, Rays = 0.07, Clouds = 0.45, Haze = 1.2, Density = 0.28 },
	["Jungle Temple"] = { Ground = M.LeafyGrass, Patches = { { C(66, 118, 52), M.Grass }, { C(104, 86, 58), M.Mud }, { C(92, 150, 70), M.LeafyGrass } }, Tufts = C(60, 128, 50), Flowers = true, Tint = C(240, 255, 236), Sat = 0.2, Con = 0.12, Bloom = 0.35, Rays = 0.08, Clouds = 0.65, Haze = 2.2, Density = 0.32 },
	["Wild West"] = { Ground = M.Ground, Patches = { { C(198, 150, 96), M.Ground }, { C(224, 184, 124), M.Sandstone }, { C(180, 136, 90), M.Sand } }, Dust = C(220, 180, 130), Tint = C(255, 238, 216), Sat = 0.12, Con = 0.16, Bloom = 0.35, Rays = 0.09, Clouds = 0.25, Haze = 1.8, Density = 0.3 },
	["Candy Land"] = { Patches = { { C(255, 170, 210), M.SmoothPlastic }, { C(255, 226, 240), M.SmoothPlastic } }, Sprinkles = true, Tint = C(245, 236, 245), Sat = 0.02, Con = 0.12, Bloom = 0.12, Rays = 0.02, Clouds = 0.5, CloudColor = C(255, 230, 245), Haze = 1, Density = 0.26, Exposure = -0.45 },
	["Haunted Manor"] = { Ground = M.Ground, Patches = { { C(58, 70, 52), M.LeafyGrass }, { C(46, 50, 44), M.Mud }, { C(70, 64, 56), M.Ground } }, Tufts = C(52, 66, 46), Tint = C(222, 212, 255), Sat = -0.25, Con = 0.25, Bloom = 0.5, Rays = 0.0, Clouds = 0.9, CloudColor = C(80, 70, 100), Haze = 3, Density = 0.42 },
}

local function onFloor(x, z)
	local hit = workspace:Raycast(CENTER + Vector3.new(x, 60, z), Vector3.new(0, -80, 0), floorParams)
	return hit and hit.Instance.Name == "Baseplate" and math.abs(hit.Position.Y - CENTER.Y) < 0.6
end

local function flat(p)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function dress(name)
	local t = THEMES[name]
	if not t then
		return
	end
	floorParams.FilterDescendantsInstances = { model }
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Name == "Baseplate" then
			if t.Ground then
				p.Material = t.Ground
			end
			for _, tx in ipairs(p:GetChildren()) do
				if tx:IsA("Texture") then
					tx:Destroy()
				end
			end
		end
	end
	-- two-tone ground patches (blobs of 2-3 overlapping discs)
	for _ = 1, 46 do
		local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * 150
		local x, z = math.cos(a) * r, math.sin(a) * r
		if onFloor(x, z) then
			local pt = t.Patches[rng:NextInteger(1, #t.Patches)]
			for k = 1, rng:NextInteger(2, 3) do
				local rr = rng:NextNumber(4, 11)
				flat(cyl(x + rng:NextNumber(-6, 6) * (k - 1), 0, z + rng:NextNumber(-6, 6) * (k - 1), rr, 0.06 + k * 0.01, pt[1], pt[2]))
			end
		end
	end
	-- grass tufts
	if t.Tufts then
		for _ = 1, 110 do
			local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * 155
			local x, z = math.cos(a) * r, math.sin(a) * r
			if onFloor(x, z) then
				for k = 1, 3 do
					local h = rng:NextNumber(0.9, 1.8)
					flat(P({ Size = Vector3.new(0.25, h, 0.7), CFrame = at(x + rng:NextNumber(-0.5, 0.5), h / 2, z + rng:NextNumber(-0.5, 0.5)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), k * 2.1, 0), Color = t.Tufts:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.15)), Material = M.Grass }, "WedgePart"))
				end
			end
		end
	end
	-- little flowers
	if t.Flowers then
		local petals = { C(255, 240, 90), C(255, 255, 255), C(255, 120, 160), C(170, 120, 255) }
		for _ = 1, 50 do
			local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * 150
			local x, z = math.cos(a) * r, math.sin(a) * r
			if onFloor(x, z) then
				flat(cyl(x, 0, z, 0.08, 1, C(60, 130, 50)))
				flat(ball(x, 1.05, z, 0.55, petals[rng:NextInteger(1, #petals)]))
			end
		end
	end
	-- shells and starfish on the beach
	if t.Shells then
		for _ = 1, 40 do
			local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * 165
			local x, z = math.cos(a) * r, math.sin(a) * r
			if onFloor(x, z) then
				local col = ({ C(255, 160, 120), C(250, 240, 230), C(255, 120, 90) })[rng:NextInteger(1, 3)]
				flat(P({ Size = Vector3.new(0.8, 0.25, 0.8), CFrame = at(x, 0.1, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Color = col }))
			end
		end
	end
	-- sprinkles on the candy floor
	if t.Sprinkles then
		local cols = { C(255, 80, 120), C(80, 200, 255), C(255, 230, 80), C(140, 230, 120), C(200, 120, 255), C(255, 255, 255) }
		for _ = 1, 260 do
			local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * 155
			local x, z = math.cos(a) * r, math.sin(a) * r
			if onFloor(x, z) then
				flat(P({ Size = Vector3.new(0.28, 0.14, 1), CFrame = at(x, 0.07, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Color = cols[rng:NextInteger(1, #cols)] }))
			end
		end
	end
	-- floating embers / dust over the arena
	if t.Embers or t.Dust then
		local zone = flat(P({ Size = Vector3.new(300, 30, 300), CFrame = at(0, 18, 0), Transparency = 1 }))
		local e = Instance.new("ParticleEmitter")
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Rate = 70
		e.Speed = NumberRange.new(0.5, 2)
		e.Lifetime = NumberRange.new(4, 7)
		e.Rotation = NumberRange.new(0, 360)
		if t.Embers then
			e.Texture = "rbxasset://textures/particles/fire_sparks_main.dds"
			e.Color = ColorSequence.new(C(255, 170, 60), C(255, 70, 20))
			e.LightEmission = 1
			e.Acceleration = Vector3.new(0, 1.5, 0)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.35), NumberSequenceKeypoint.new(1, 0) })
		else
			e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Color = ColorSequence.new(t.Dust)
			e.LightEmission = 0
			e.Acceleration = Vector3.new(1.5, 0, 0.5)
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.85), NumberSequenceKeypoint.new(1, 1) })
			e.Size = NumberSequence.new(3, 6)
			e.Rate = 25
		end
		e.Parent = zone
	end
	-- lighting mood
	local function fx(class, nm)
		local x = Lighting:FindFirstChild(nm) or Instance.new(class)
		x.Name = nm
		x.Parent = Lighting
		return x
	end
	local bloom = fx("BloomEffect", "MapBloom")
	bloom.Intensity = t.Bloom
	bloom.Size = 26
	bloom.Threshold = 0.92
	local rays = fx("SunRaysEffect", "MapRays")
	rays.Intensity = t.Rays
	rays.Spread = 0.6
	local grade = fx("ColorCorrectionEffect", "MapGrade")
	grade.TintColor = t.Tint
	grade.Saturation = t.Sat
	grade.Contrast = t.Con
	grade.Brightness = 0
	Lighting.ExposureCompensation = t.Exposure or 0
	local atmo = Lighting:FindFirstChild("MapAtmosphere")
	if atmo then
		atmo.Haze = t.Haze
		atmo.Density = t.Density
		atmo.Glare = 0.2
	end
	local clouds = terrain:FindFirstChild("MapClouds") or Instance.new("Clouds")
	clouds.Name = "MapClouds"
	clouds.Cover = t.Clouds
	clouds.Density = 0.6
	clouds.Color = t.CloudColor or C(255, 255, 255)
	clouds.Parent = terrain
end

local BUILDERS = {
	Beach = buildBeach,
	Castle = buildCastle,
	Volcano = buildVolcano,
	["Snowy Peaks"] = buildSnow,
	["Sky City"] = buildCity,
	["Jungle Temple"] = buildJungle,
	["Wild West"] = buildWest,
	["Candy Land"] = buildCandy,
	["Haunted Manor"] = buildHaunted,
}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
function Maps.groundAt(x, z)
	if not model then
		return nil
	end
	params.FilterDescendantsInstances = { model }
	local hit = workspace:Raycast(CENTER + Vector3.new(x, 150, z), Vector3.new(0, -200, 0), params)
	if hit and hit.Instance.Name ~= "Lava" and hit.Instance.Name ~= "Water" and hit.Instance.CanCollide then
		return hit.Position
	end
	return nil
end

-- a random spot on open ground (not on top of props), for coins
function Maps.randomGround(maxR)
	for _ = 1, 30 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = math.sqrt(rng:NextNumber()) * (maxR or RADIUS - 10)
		local pos = Maps.groundAt(math.cos(a) * r, math.sin(a) * r)
		if pos and pos.Y < CENTER.Y + 1.5 then
			return pos
		end
	end
	return CENTER + Vector3.new(0, 2, 0)
end

function Maps.build(name)
	Maps.clear()
	model = Instance.new("Model")
	model.Name = "Map_" .. name
	model.Parent = workspace
	local builder = BUILDERS[name] or buildCastle
	builder()
	pcall(dress, name)
	boundary()
	local spawns = {}
	for i = 1, 48 do
		local a = i / 48 * math.pi * 2
		local r = if i % 2 == 0 then 125 else 105
		local x, z = math.cos(a) * r, math.sin(a) * r
		local g = Maps.groundAt(x, z)
		if g and g.Y < CENTER.Y + 2.5 and g.Y > CENTER.Y - 3 then
			local y = g.Y - CENTER.Y
			table.insert(spawns, CFrame.lookAt(CENTER + Vector3.new(x, y + 3.5, z), CENTER + Vector3.new(0, y + 3.5, 0)))
		end
	end
	if #spawns == 0 then
		table.insert(spawns, CFrame.new(CENTER + Vector3.new(0, 8, 0)))
	end
	return { model = model, center = CENTER, radius = RADIUS, spawns = spawns }
end

function Maps.clear()
	if model then
		model:Destroy()
		model = nil
	end
	-- old versions of the maps used terrain; make sure none is left behind
	terrain:FillBlock(CFrame.new(CENTER + Vector3.new(0, 40, 0)), Vector3.new(420, 140, 420), M.Air)
end

function Maps.resetLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.5
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 145, 170)
	Lighting.Ambient = Color3.fromRGB(90, 95, 120)
	Lighting.FogEnd = 100000
	local a = Lighting:FindFirstChild("MapAtmosphere")
	if a then
		a:Destroy()
	end
	Lighting.ExposureCompensation = 0
	for _, nm in ipairs({ "MapBloom", "MapRays", "MapGrade" }) do
		local x = Lighting:FindFirstChild(nm)
		if x then
			x:Destroy()
		end
	end
	local c = terrain:FindFirstChild("MapClouds")
	if c then
		c:Destroy()
	end
end

return Maps
