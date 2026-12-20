-- Maps (ModuleScript under GameServer)
-- Six big maps built from real Roblox terrain (grass, sand, water, rock, snow, lava rock) plus
-- detailed props, created when a round starts and wiped when it ends:
-- Beach, Castle, Volcano, Snowy Peaks, Sky City, Jungle Temple. All are daytime and bright.
-- Maps.build(name) returns { model, center, radius, spawns = {CFrame} }.

local Lighting = game:GetService("Lighting")

local Maps = {}

local CENTER = Vector3.new(0, 0, 3000)
local SIZE = 340
local RADIUS = 160

local terrain = workspace.Terrain
local model
local rng = Random.new()
local M = Enum.Material

-- helpers -------------------------------------------------------------------------------------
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

local function box(x, y, z, sx, sy, sz, color, mat, rotY)
	return P({ Size = Vector3.new(sx, sy, sz), CFrame = at(x, y + sy / 2, z) * CFrame.Angles(0, rotY or 0, 0), Color = color, Material = mat or M.SmoothPlastic })
end

local function cyl(x, y, z, radius, height, color, mat)
	return P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, radius * 2, radius * 2), CFrame = at(x, y + height / 2, z) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = mat or M.SmoothPlastic })
end

local function ball(x, y, z, d, color, mat)
	return P({ Shape = Enum.PartType.Ball, Size = Vector3.new(d, d, d), CFrame = at(x, y, z), Color = color, Material = mat or M.SmoothPlastic })
end

local function wedge(cf, size, color, mat)
	return P({ Size = size, CFrame = cf, Color = color, Material = mat or M.SmoothPlastic }, "WedgePart")
end

-- terrain
local function tBlock(x, y, z, sx, sy, sz, mat)
	terrain:FillBlock(at(x, y, z), Vector3.new(sx, sy, sz), mat)
end
local function tBall(x, y, z, r, mat)
	terrain:FillBall(CENTER + Vector3.new(x, y, z), r, mat)
end
local function tCyl(x, y, z, r, h, mat)
	terrain:FillCylinder(at(x, y, z), h, r, mat)
end

-- ground is the top of a 16 stud slab, surface at y = 0
local function ground(mat)
	tBlock(0, -8, 0, SIZE + 40, 16, SIZE + 40, mat)
end

local function lava(x, z, sx, sz)
	local l = box(x, -0.6, z, sx, 0.8, sz, Color3.fromRGB(255, 110, 20), M.Neon)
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

local function scatter(n, minR, maxR, fn)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local r = rng:NextNumber(minR, maxR)
		fn(math.cos(a) * r, math.sin(a) * r, i)
	end
end

local function boundary()
	for i = 1, 24 do
		local a = i / 24 * math.pi * 2
		local w = P({ Name = "Boundary", Size = Vector3.new(45, 160, 2), CFrame = at(math.cos(a) * (RADIUS + 8), 70, math.sin(a) * (RADIUS + 8)) * CFrame.Angles(0, -a + math.pi / 2, 0), Transparency = 1 })
		w.CanQuery = false
	end
end

local function sky(clock, ambient, atmosphereColor, haze, density)
	Lighting.ClockTime = clock
	Lighting.Brightness = 2.6
	Lighting.OutdoorAmbient = ambient
	Lighting.Ambient = Color3.fromRGB(110, 110, 120)
	Lighting.FogEnd = 100000
	local a = Lighting:FindFirstChild("MapAtmosphere") or Instance.new("Atmosphere")
	a.Name = "MapAtmosphere"
	a.Color = atmosphereColor
	a.Decay = atmosphereColor:Lerp(Color3.new(0, 0, 0), 0.3)
	a.Haze = haze or 1
	a.Density = density or 0.3
	a.Glare = 0.2
	a.Parent = Lighting
end

-- trees --------------------------------------------------------------------------------------------
local function oak(x, z, s)
	box(x, 0, z, 2.2 * s, 12 * s, 2.2 * s, Color3.fromRGB(105, 75, 50), M.Wood)
	for _, o in ipairs({ { 0, 13, 0, 13 }, { 4, 11, 2, 9 }, { -4, 11.5, -2, 9 }, { 1, 16, -1, 8 } }) do
		ball(x + o[1] * s, o[2] * s, z + o[3] * s, o[4] * s, Color3.fromRGB(60 + rng:NextInteger(0, 20), 135 + rng:NextInteger(0, 30), 55), M.Grass)
	end
end

local function pine(x, z, s)
	box(x, 0, z, 1.6 * s, 5 * s, 1.6 * s, Color3.fromRGB(95, 65, 45), M.Wood)
	for i = 0, 4 do
		local r = (5 - i) * 1.7 * s
		cyl(x, 4 * s + i * 2.8 * s, z, r, 2.6 * s, Color3.fromRGB(45, 100 + i * 8, 65), M.Grass)
		cyl(x, 4 * s + i * 2.8 * s + 2.6 * s, z, r * 0.75, 0.4, Color3.new(1, 1, 1), M.Snow)
	end
end

local function palm(x, z)
	local lean = rng:NextNumber(-0.3, 0.3)
	for i = 0, 5 do
		local seg = box(x + i * lean * 1.6, i * 2.8, z, 1.5 - i * 0.1, 3, 1.5 - i * 0.1, Color3.fromRGB(150, 115, 75), M.Wood)
		seg.CFrame *= CFrame.Angles(0, i * 0.4, 0)
	end
	local top = Vector3.new(x + 6 * lean * 1.6, 17, z)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		P({ Size = Vector3.new(1.8, 0.25, 9), CFrame = at(top.X, top.Y, top.Z) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-25), 0, 0) * CFrame.new(0, 0, -4.2), Color = Color3.fromRGB(70, 165, 65), Material = M.Grass })
	end
	for i = 1, 3 do
		ball(top.X + math.cos(i * 2) * 0.8, top.Y - 0.8, top.Z + math.sin(i * 2) * 0.8, 1.2, Color3.fromRGB(110, 80, 45), M.Wood)
	end
end

local function rock(x, z, r, mat)
	tBall(x, -r * 0.4, z, r, mat or M.Rock)
end

-- shared props --------------------------------------------------------------------------------------
-- natural cliffs/hills all around the edge, so each map feels enclosed
local function edgeCliffs(mat, capMat, height)
	for i = 1, 36 do
		local a = i / 36 * math.pi * 2 + rng:NextNumber(-0.05, 0.05)
		local r = rng:NextNumber(168, 178)
		local size = rng:NextNumber(16, 24)
		local h = (height or 1) * rng:NextNumber(0.8, 1.3)
		tBall(math.cos(a) * r, -4 + size * 0.3 * h, math.sin(a) * r, size, mat)
		if capMat then
			tBall(math.cos(a) * r, -4 + size * 0.3 * h + size * 0.55, math.sin(a) * r, size * 0.55, capMat)
		end
	end
end

local function bush(x, z, s, color)
	s = s or 1
	color = color or Color3.fromRGB(70, 140, 60)
	ball(x, 1.2 * s, z, 3.4 * s, color, M.Grass)
	ball(x + 1.3 * s, 1 * s, z + 0.6 * s, 2.6 * s, color:Lerp(Color3.new(0, 0, 0), 0.1), M.Grass)
	ball(x - 1.1 * s, 0.9 * s, z - 0.7 * s, 2.4 * s, color:Lerp(Color3.new(1, 1, 1), 0.08), M.Grass)
end

local function flowers(x, z)
	local colors = { Color3.fromRGB(255, 90, 110), Color3.fromRGB(255, 220, 80), Color3.fromRGB(180, 120, 255), Color3.fromRGB(255, 255, 255) }
	for i = 1, 5 do
		local fx, fz = x + rng:NextNumber(-2, 2), z + rng:NextNumber(-2, 2)
		box(fx, 0, fz, 0.15, 0.9, 0.15, Color3.fromRGB(60, 130, 50), M.Grass)
		ball(fx, 1, fz, 0.5, colors[i % 4 + 1], M.SmoothPlastic)
	end
end

local function barrel(x, z)
	cyl(x, 0, z, 1.3, 3.2, Color3.fromRGB(125, 85, 50), M.WoodPlanks)
	cyl(x, 0.5, z, 1.36, 0.25, Color3.fromRGB(70, 70, 75), M.Metal)
	cyl(x, 2.5, z, 1.36, 0.25, Color3.fromRGB(70, 70, 75), M.Metal)
end

local function crate(x, z, s)
	s = s or 4
	box(x, 0, z, s, s, s, Color3.fromRGB(150, 110, 65), M.WoodPlanks, rng:NextNumber(0, 1))
end

local function fence(x1, z1, x2, z2, color)
	color = color or Color3.fromRGB(130, 95, 60)
	local d = Vector3.new(x2 - x1, 0, z2 - z1)
	local n = math.max(1, math.floor(d.Magnitude / 4))
	for i = 0, n do
		local px, pz = x1 + d.X * i / n, z1 + d.Z * i / n
		box(px, 0, pz, 0.5, 3, 0.5, color, M.Wood)
	end
	local mid = Vector3.new((x1 + x2) / 2, 0, (z1 + z2) / 2)
	for _, y in ipairs({ 1.2, 2.3 }) do
		P({ Size = Vector3.new(0.3, 0.3, d.Magnitude), CFrame = CFrame.lookAt(CENTER + mid + Vector3.new(0, y, 0), CENTER + Vector3.new(x2, y, z2)), Color = color, Material = M.Wood })
	end
end

local function lampPost(x, z, warm)
	box(x, 0, z, 0.5, 10, 0.5, Color3.fromRGB(45, 45, 50), M.Metal)
	box(x + 0.9, 9.6, z, 2, 0.3, 0.4, Color3.fromRGB(45, 45, 50), M.Metal)
	local bulb = box(x + 1.7, 8.9, z, 0.9, 0.7, 0.9, warm or Color3.fromRGB(255, 225, 160), M.Neon)
	local l = Instance.new("PointLight")
	l.Color = bulb.Color
	l.Range = 16
	l.Brightness = 1.2
	l.Parent = bulb
end

local function cottage(x, z, rot, wall, roof)
	local cf = at(x, 0, z) * CFrame.Angles(0, rot, 0)
	P({ Size = Vector3.new(16, 9, 12), CFrame = cf * CFrame.new(0, 4.5, 0), Color = wall or Color3.fromRGB(230, 220, 200), Material = M.Plaster })
	-- timber frame
	for _, px in ipairs({ -7.9, 7.9 }) do
		P({ Size = Vector3.new(0.5, 9, 0.5), CFrame = cf * CFrame.new(px, 4.5, -6.05), Color = Color3.fromRGB(80, 55, 35), Material = M.Wood })
		P({ Size = Vector3.new(0.5, 9, 0.5), CFrame = cf * CFrame.new(px, 4.5, 6.05), Color = Color3.fromRGB(80, 55, 35), Material = M.Wood })
	end
	P({ Size = Vector3.new(16.2, 0.5, 0.5), CFrame = cf * CFrame.new(0, 4.5, -6.05), Color = Color3.fromRGB(80, 55, 35), Material = M.Wood })
	P({ Size = Vector3.new(3, 5.5, 0.3), CFrame = cf * CFrame.new(-3, 2.75, -6.1), Color = Color3.fromRGB(95, 60, 35), Material = M.Wood })
	for _, wx in ipairs({ 3.5 }) do
		P({ Size = Vector3.new(2.6, 2.4, 0.2), CFrame = cf * CFrame.new(wx, 5.6, -6.1), Color = Color3.fromRGB(150, 200, 230), Material = M.Glass })
	end
	wedge(cf * CFrame.new(0, 11, -3.4), Vector3.new(17.5, 4, 6.8), roof or Color3.fromRGB(165, 70, 50), M.Slate)
	wedge(cf * CFrame.new(0, 11, 3.4) * CFrame.Angles(0, math.pi, 0), Vector3.new(17.5, 4, 6.8), roof or Color3.fromRGB(165, 70, 50), M.Slate)
	P({ Size = Vector3.new(2, 5, 2), CFrame = cf * CFrame.new(5, 12, 2), Color = Color3.fromRGB(120, 110, 100), Material = M.Brick })
end

-- Beach -------------------------------------------------------------------------------------------
local function buildBeach()
	ground(M.Sand)
	-- real water along one side with a sandy slope down into it
	tBlock(0, -6, 150, SIZE + 40, 12, 80, M.Air)
	tBlock(0, -9, 150, SIZE + 40, 6, 80, M.Sand)
	tBlock(0, -3.5, 150, SIZE + 40, 5, 80, M.Water)
	for i = 0, 6 do
		tBlock(0, -1 - i * 0.6, 108 + i * 3, SIZE + 40, 2, 3, M.Sand)
	end
	scatter(10, 40, 140, function(x, z)
		if z < 90 then
			tBall(x, -6, z, rng:NextNumber(9, 14), M.Sand)
		end
	end)
	scatter(9, 60, 150, function(x, z)
		if z < 95 then
			rock(x, z, rng:NextNumber(4, 7))
		end
	end)
	scatter(18, 30, 150, function(x, z)
		if z < 100 then
			palm(x, z)
		end
	end)
	-- huts on stilts
	for _, h in ipairs({ { -70, -60, 0.3 }, { 40, -100, -0.4 }, { -115, 30, 1.2 }, { 100, -20, -1.4 } }) do
		local cf = at(h[1], 0, h[2]) * CFrame.Angles(0, h[3], 0)
		for _, c in ipairs({ { -6, -5 }, { 6, -5 }, { -6, 5 }, { 6, 5 } }) do
			P({ Size = Vector3.new(1, 4, 1), CFrame = cf * CFrame.new(c[1], 2, c[2]), Color = Color3.fromRGB(120, 85, 55), Material = M.Wood })
		end
		P({ Size = Vector3.new(14, 0.6, 12), CFrame = cf * CFrame.new(0, 4.3, 0), Color = Color3.fromRGB(160, 120, 80), Material = M.WoodPlanks })
		P({ Size = Vector3.new(12, 6, 10), CFrame = cf * CFrame.new(0, 7.6, 0), Color = Color3.fromRGB(190, 150, 100), Material = M.WoodPlanks })
		P({ Size = Vector3.new(3, 4.5, 0.3), CFrame = cf * CFrame.new(0, 6.9, -5.1), Color = Color3.fromRGB(70, 45, 30), Material = M.Wood })
		wedge(cf * CFrame.new(0, 12.1, -3.2), Vector3.new(15, 3, 6.4), Color3.fromRGB(215, 185, 110), M.Grass)
		wedge(cf * CFrame.new(0, 12.1, 3.2) * CFrame.Angles(0, math.pi, 0), Vector3.new(15, 3, 6.4), Color3.fromRGB(215, 185, 110), M.Grass)
		for i = 0, 3 do
			P({ Size = Vector3.new(3, 0.5, 1.2), CFrame = cf * CFrame.new(0, 0.6 + i * 1, -6.6 - i * 1.2), Color = Color3.fromRGB(140, 100, 65), Material = M.WoodPlanks })
		end
	end
	-- pier into the water
	box(60, 0.2, 140, 10, 0.8, 70, Color3.fromRGB(150, 110, 70), M.WoodPlanks)
	for i = 0, 6 do
		cyl(55, -8, 110 + i * 10, 0.6, 9, Color3.fromRGB(100, 70, 45), M.Wood)
		cyl(65, -8, 110 + i * 10, 0.6, 9, Color3.fromRGB(100, 70, 45), M.Wood)
	end
	-- umbrellas, towels, a volleyball net
	local colors = { Color3.fromRGB(240, 80, 80), Color3.fromRGB(70, 160, 255), Color3.fromRGB(255, 215, 60), Color3.fromRGB(110, 220, 120) }
	scatter(8, 55, 90, function(x, z, i)
		if z < 95 then
			local c = colors[i % 4 + 1]
			cyl(x, 0, z, 0.2, 7, Color3.new(1, 1, 1))
			for k = 0, 5 do
				local a = k / 6 * math.pi * 2
				wedge(at(x, 7.4, z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -2.3), Vector3.new(4.6, 1, 4.6), if k % 2 == 0 then c else Color3.new(1, 1, 1), M.Fabric)
			end
			box(x + 3, 0, z + 2, 3, 0.15, 6, c, M.Fabric)
		end
	end)
	cyl(0, 0, -25, 0.3, 8, Color3.new(1, 1, 1))
	cyl(0, 0, -5, 0.3, 8, Color3.new(1, 1, 1))
	box(0, 5, -15, 0.1, 3, 20, Color3.new(1, 1, 1), M.Fabric).Transparency = 0.4
	-- rocky cliffs behind the beach (not on the ocean side)
	for i = 1, 30 do
		local a = math.pi + i / 30 * math.pi + rng:NextNumber(-0.05, 0.05)
		local r = rng:NextNumber(166, 178)
		local size = rng:NextNumber(16, 24)
		tBall(math.cos(a) * r, size * 0.25, math.sin(a) * r, size, M.Rock)
		tBall(math.cos(a) * r, size * 0.25 + size * 0.6, math.sin(a) * r, size * 0.5, M.Grass)
	end
	-- lighthouse on a rocky point
	tBall(-120, -2, 105, 14, M.Rock)
	cyl(-120, 6, 105, 5, 30, Color3.fromRGB(245, 245, 245), M.SmoothPlastic)
	for k = 0, 2 do
		cyl(-120, 10 + k * 9, 105, 5.1, 3, Color3.fromRGB(220, 50, 50), M.SmoothPlastic)
	end
	cyl(-120, 36, 105, 6, 1, Color3.fromRGB(60, 60, 65), M.Metal)
	local lamp = cyl(-120, 37, 105, 3.5, 4, Color3.fromRGB(255, 240, 180), M.Neon)
	lamp.Transparency = 0.2
	local ll = Instance.new("PointLight")
	ll.Range = 40
	ll.Brightness = 2
	ll.Parent = lamp
	wedge(at(-120, 42.5, 105), Vector3.new(7, 3, 7), Color3.fromRGB(220, 50, 50), M.SmoothPlastic)
	-- rowing boat on the water and a beach bar
	box(20, -0.8, 135, 5, 1.6, 12, Color3.fromRGB(150, 90, 50), M.WoodPlanks)
	box(20, 0.4, 135, 4, 0.3, 1, Color3.fromRGB(120, 75, 45), M.Wood)
	local bar = at(-20, 0, 60)
	box(-20, 0, 60, 14, 3.5, 3, Color3.fromRGB(170, 120, 70), M.WoodPlanks)
	for _, px in ipairs({ -26, -14 }) do
		box(px, 0, 64, 0.6, 8, 0.6, Color3.fromRGB(120, 85, 50), M.Wood)
	end
	box(-20, 8, 62, 16, 0.6, 8, Color3.fromRGB(210, 180, 110), M.Grass)
	for k = 0, 3 do
		cyl(-25 + k * 3.4, 0, 56, 0.8, 2.6, Color3.fromRGB(120, 85, 50), M.Wood)
	end
	local _ = bar
	-- sandcastles, barrels and crates by the pier
	scatter(4, 30, 60, function(x, z)
		box(x, 0, z, 3, 1.6, 3, Color3.fromRGB(225, 200, 145), M.Sand)
		for _, o in ipairs({ { -1.3, -1.3 }, { 1.3, -1.3 }, { -1.3, 1.3 }, { 1.3, 1.3 } }) do
			cyl(x + o[1], 1.6, z + o[2], 0.6, 1.4, Color3.fromRGB(225, 200, 145), M.Sand)
		end
	end)
	barrel(52, 102)
	barrel(55, 99)
	crate(68, 100, 3.5)
	sky(13.5, Color3.fromRGB(160, 160, 170), Color3.fromRGB(200, 225, 245), 1, 0.25)
end

-- Castle -------------------------------------------------------------------------------------------
local function buildCastle()
	ground(M.Grass)
	scatter(10, 110, 155, function(x, z)
		tBall(x, -10, z, rng:NextNumber(14, 22), M.Grass)
	end)
	-- moat around the castle with two bridges
	for i = 1, 40 do
		local a = i / 40 * math.pi * 2
		tBlock(math.cos(a) * 78, -4, math.sin(a) * 78, 14, 8, 14, M.Air)
		tBlock(math.cos(a) * 78, -6.5, math.sin(a) * 78, 14, 3, 14, M.Water)
	end
	box(0, -0.5, -78, 12, 1, 18, Color3.fromRGB(120, 85, 55), M.WoodPlanks)
	box(0, -0.5, 78, 12, 1, 18, Color3.fromRGB(120, 85, 55), M.WoodPlanks)
	tCyl(0, -1, 0, 64, 2, M.Cobblestone)
	local stone = Color3.fromRGB(165, 160, 150)
	local dark = Color3.fromRGB(120, 115, 108)
	-- walls (gates on the north and south sides)
	for _, side in ipairs({ { 0, -60, true }, { 0, 60, true }, { -60, 0, false }, { 60, 0, false } }) do
		local horizontal = side[3]
		local segments = if horizontal then { -36, 36 } else { 0 }
		for _, off in ipairs(segments) do
			local len = if horizontal then 48 else 120
			local x = if horizontal then off else side[1]
			local z = if horizontal then side[2] else off
			box(x, 0, z, if horizontal then len else 7, 14, if horizontal then 7 else len, stone, M.Brick)
			box(x, 14, z, if horizontal then len else 7.6, 1, if horizontal then 7.6 else len, dark, M.Slate)
			local n = math.floor(len / 8)
			for b = 0, n - 1 do
				local o = -len / 2 + 4 + b * 8
				box(if horizontal then x + o else x, 15, if horizontal then z else z + o, if horizontal then 4 else 7.6, 2.5, if horizontal then 7.6 else 4, dark, M.Brick)
			end
		end
		if horizontal then
			box(0, 14, side[2], 24, 6, 7, stone, M.Brick)
		end
	end
	for _, s in ipairs({ { 30, -52, 1 }, { -30, 52, -1 } }) do
		for step = 0, 6 do
			box(s[1] + s[3] * step * -2.2, 0, s[2], 2.2, 2 * (step + 1), 8, dark, M.Slate)
		end
	end
	for _, c in ipairs({ { -60, -60 }, { 60, -60 }, { -60, 60 }, { 60, 60 } }) do
		cyl(c[1], 0, c[2], 10, 26, stone, M.Brick)
		cyl(c[1], 26, c[2], 11, 2, dark, M.Slate)
		for r = 0, 5 do
			cyl(c[1], 28 + r * 2.2, c[2], 10 - r * 1.8, 2.2, Color3.fromRGB(150, 45, 45), M.Slate)
		end
		box(c[1], 40, c[2], 0.3, 6, 0.3, Color3.fromRGB(60, 40, 30), M.Wood)
		box(c[1] + 1.6, 44, c[2], 3, 2, 0.1, Color3.fromRGB(40, 70, 190), M.Fabric)
	end
	-- the keep
	box(0, 0, 0, 30, 20, 30, stone, M.Brick)
	box(0, 20, 0, 32, 1.5, 32, dark, M.Slate)
	for b = 0, 7 do
		local o = -14 + b * 4
		box(o, 21.5, -15.5, 2.5, 2.5, 1, dark, M.Brick)
		box(o, 21.5, 15.5, 2.5, 2.5, 1, dark, M.Brick)
	end
	box(0, 0, -15.2, 7, 11, 0.6, Color3.fromRGB(75, 50, 35), M.Wood)
	wedge(at(-11, 10, 33) * CFrame.Angles(0, math.pi, 0), Vector3.new(6, 20, 36), dark, M.Slate)
	wedge(at(11, 10, -33), Vector3.new(6, 20, 36), dark, M.Slate)
	for _, x in ipairs({ -9, 9 }) do
		box(x, 9, -15.4, 4, 9, 0.3, Color3.fromRGB(40, 70, 190), M.Fabric)
		box(x, 9, 15.4, 4, 9, 0.3, Color3.fromRGB(190, 40, 40), M.Fabric)
	end
	scatter(12, 25, 50, function(x, z, i)
		if i % 2 == 0 then
			cyl(x, 0, z, 2.2, 3, Color3.fromRGB(220, 190, 95), M.Grass)
		else
			box(x, 0, z, 4, 4, 4, Color3.fromRGB(140, 100, 60), M.WoodPlanks, rng:NextNumber(0, 1))
		end
	end)
	edgeCliffs(M.Grass, nil, 1.2)
	-- dirt roads to the gates
	tBlock(0, -0.4, -125, 14, 1.4, 80, M.Ground)
	tBlock(0, -0.4, 125, 14, 1.4, 80, M.Ground)
	-- a small village outside the walls
	cottage(-40, -115, 0.1)
	cottage(42, -112, -0.2, Color3.fromRGB(240, 230, 210), Color3.fromRGB(90, 70, 60))
	cottage(-45, 112, math.pi + 0.15, nil, Color3.fromRGB(90, 70, 60))
	cottage(40, 118, math.pi - 0.1)
	cottage(-118, -40, math.pi / 2)
	cottage(118, 40, -math.pi / 2, Color3.fromRGB(240, 230, 210))
	-- market stalls
	for k, x in ipairs({ -20, 20 }) do
		box(x, 0, -100, 8, 3, 4, Color3.fromRGB(140, 100, 60), M.WoodPlanks)
		for _, px in ipairs({ -3.6, 3.6 }) do
			box(x + px, 0, -98.5, 0.4, 7, 0.4, Color3.fromRGB(110, 80, 50), M.Wood)
		end
		box(x, 7, -99.5, 9, 0.4, 5, if k == 1 then Color3.fromRGB(200, 60, 60) else Color3.fromRGB(60, 110, 200), M.Fabric)
		barrel(x + 6, -102)
	end
	-- well
	cyl(-25, 0, 100, 3, 3, Color3.fromRGB(140, 135, 125), M.Cobblestone)
	cyl(-25, 2.6, 100, 2.3, 0.5, Color3.fromRGB(60, 120, 170), M.Glass)
	box(-27.6, 0, 100, 0.4, 7, 0.4, Color3.fromRGB(100, 70, 45), M.Wood)
	box(-22.4, 0, 100, 0.4, 7, 0.4, Color3.fromRGB(100, 70, 45), M.Wood)
	wedge(at(-25, 7.5, 100), Vector3.new(7, 2, 6), Color3.fromRGB(150, 60, 50), M.Slate)
	for _, z in ipairs({ -95, -130, 95, 130 }) do
		lampPost(-9, z)
		lampPost(9, z)
	end
	fence(-70, -90, -100, -60)
	fence(70, 90, 100, 60)
	scatter(16, 95, 150, function(x, z)
		if math.abs(x) > 20 then
			oak(x, z, rng:NextNumber(0.9, 1.3))
		end
	end)
	scatter(24, 85, 150, function(x, z, i)
		if i % 3 == 0 then
			flowers(x, z)
		else
			bush(x, z, rng:NextNumber(0.8, 1.2))
		end
	end)
	sky(15, Color3.fromRGB(150, 155, 165), Color3.fromRGB(205, 220, 240), 1, 0.25)
end

-- Volcano -----------------------------------------------------------------------------------------
local function buildVolcano()
	ground(M.Basalt)
	scatter(30, 30, 160, function(x, z)
		tBlock(x, -0.5, z, rng:NextNumber(8, 20), 1.2, rng:NextNumber(8, 20), M.CrackedLava)
	end)
	for i = 0, 9 do
		tCyl(0, i * 3, 0, 50 - i * 4.6, 3.2, if i % 3 == 2 then M.Rock else M.Basalt)
	end
	tCyl(0, 28, 0, 7, 3, M.Air)
	local crater = lava(0, 0, 12, 12)
	crater.CFrame = at(0, 26.6, 0)
	local fx = P({ Size = Vector3.new(1, 1, 1), CFrame = at(0, 28, 0), Transparency = 1, CanCollide = false })
	local fire = Instance.new("Fire")
	fire.Size = 25
	fire.Heat = 25
	fire.Parent = fx
	local smoke = Instance.new("Smoke")
	smoke.Size = 40
	smoke.RiseVelocity = 25
	smoke.Color = Color3.fromRGB(80, 75, 75)
	smoke.Opacity = 0.15
	smoke.Parent = fx
	lava(0, 95, 12, 70)
	lava(-100, 0, 60, 12)
	lava(85, -75, 12, 45)
	box(0, 0, 85, 18, 1.2, 5, Color3.fromRGB(90, 75, 65), M.Slate)
	box(-85, 0, 0, 5, 1.2, 18, Color3.fromRGB(90, 75, 65), M.Slate)
	box(85, 0, -70, 18, 1.2, 5, Color3.fromRGB(90, 75, 65), M.Slate)
	scatter(16, 60, 150, function(x, z)
		local h = rng:NextNumber(8, 22)
		P({ Size = Vector3.new(3.5, h, 3.5), CFrame = at(x, h / 2 - 1, z) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 3), rng:NextNumber(-0.2, 0.2)), Color = Color3.fromRGB(35, 25, 45), Material = M.Glass })
	end)
	scatter(14, 55, 155, function(x, z)
		rock(x, z, rng:NextNumber(4, 8), M.Basalt)
	end)
	edgeCliffs(M.Basalt, M.Rock, 1.6)
	-- lava falls pouring down the volcano
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2 + 0.4
		local x, z = math.cos(a) * 24, math.sin(a) * 24
		local fall = P({ Size = Vector3.new(3, 0.6, 30), CFrame = CFrame.lookAt(CENTER + Vector3.new(x * 0.4, 25, z * 0.4), CENTER + Vector3.new(x * 1.6, 2, z * 1.6)), Color = Color3.fromRGB(255, 120, 25), Material = M.Neon })
		fall.CanCollide = false
		fall.Name = "Lava"
		fall.Touched:Connect(function(hit)
			local hum = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
			if hum and not hum:GetAttribute("God") then
				hum.Health = 0
			end
		end)
	end
	-- ruined stone arches and pillars
	for _, r in ipairs({ { -60, 60, 0.4 }, { 70, 70, -0.6 }, { -70, -60, 1.2 } }) do
		local cf = at(r[1], 0, r[2]) * CFrame.Angles(0, r[3], 0)
		P({ Size = Vector3.new(3, 14, 3), CFrame = cf * CFrame.new(-6, 7, 0), Color = Color3.fromRGB(80, 70, 65), Material = M.Cobblestone })
		P({ Size = Vector3.new(3, 14, 3), CFrame = cf * CFrame.new(6, 7, 0), Color = Color3.fromRGB(80, 70, 65), Material = M.Cobblestone })
		P({ Size = Vector3.new(16, 3, 3.5), CFrame = cf * CFrame.new(0, 15, 0), Color = Color3.fromRGB(70, 60, 58), Material = M.Cobblestone })
	end
	-- floating embers
	local embers = box(0, 1, 0, SIZE, 1, SIZE, Color3.new(1, 1, 1))
	embers.Transparency = 1
	embers.CanCollide = false
	embers.CanQuery = false
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 40
	pe.Lifetime = NumberRange.new(4, 7)
	pe.Speed = NumberRange.new(2, 5)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Size = NumberSequence.new(0.25, 0)
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 160, 60))
	pe.LightEmission = 1
	pe.Parent = embers
	sky(16.5, Color3.fromRGB(170, 130, 110), Color3.fromRGB(235, 170, 130), 1.5, 0.3)
end

-- Snowy Peaks -------------------------------------------------------------------------------------
local function buildSnow()
	ground(M.Snow)
	tCyl(0, -1, 0, 38, 2.2, M.Glacier)
	scatter(9, 85, 150, function(x, z)
		local r = rng:NextNumber(14, 22)
		tBall(x, -r * 0.45, z, r, M.Rock)
		tBall(x, -r * 0.45 + r * 0.35, z, r * 0.75, M.Snow)
	end)
	scatter(10, 45, 80, function(x, z)
		tBall(x, -6, z, rng:NextNumber(7, 11), M.Snow)
	end)
	scatter(28, 50, 155, function(x, z)
		pine(x, z, rng:NextNumber(0.9, 1.3))
	end)
	for _, c in ipairs({ { -60, -40, 0.4 }, { 70, 40, -0.8 }, { 10, 90, 2.4 } }) do
		local cf = at(c[1], 0, c[2]) * CFrame.Angles(0, c[3], 0)
		P({ Size = Vector3.new(18, 10, 14), CFrame = cf * CFrame.new(0, 5, 0), Color = Color3.fromRGB(125, 80, 50), Material = M.WoodPlanks })
		P({ Size = Vector3.new(3, 14, 3), CFrame = cf * CFrame.new(6, 9, 3), Color = Color3.fromRGB(120, 115, 110), Material = M.Cobblestone })
		wedge(cf * CFrame.new(0, 12.5, -4), Vector3.new(20, 5, 8), Color3.new(1, 1, 1), M.Snow)
		wedge(cf * CFrame.new(0, 12.5, 4) * CFrame.Angles(0, math.pi, 0), Vector3.new(20, 5, 8), Color3.new(1, 1, 1), M.Snow)
		for _, wx in ipairs({ -4.5, 4.5 }) do
			local win = P({ Size = Vector3.new(3, 3, 0.2), CFrame = cf * CFrame.new(wx, 5.5, -7.1), Color = Color3.fromRGB(255, 200, 120), Material = M.Neon })
			local l = Instance.new("PointLight")
			l.Color = win.Color
			l.Range = 10
			l.Parent = win
		end
		P({ Size = Vector3.new(3.5, 6, 0.3), CFrame = cf * CFrame.new(0, 3, -7.1), Color = Color3.fromRGB(80, 50, 30), Material = M.Wood })
	end
	scatter(5, 45, 60, function(x, z)
		ball(x, 2.5, z, 5, Color3.new(1, 1, 1), M.Snow)
		ball(x, 6.2, z, 3.6, Color3.new(1, 1, 1), M.Snow)
		ball(x, 9, z, 2.6, Color3.new(1, 1, 1), M.Snow)
		box(x, 8.6, z - 1.3, 0.3, 0.3, 1.2, Color3.fromRGB(255, 130, 30))
	end)
	local snowfall = box(0, 90, 0, SIZE, 1, SIZE, Color3.new(1, 1, 1))
	snowfall.Transparency = 1
	snowfall.CanCollide = false
	snowfall.CanQuery = false
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 150
	pe.Lifetime = NumberRange.new(9, 11)
	pe.Speed = NumberRange.new(8, 12)
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Size = NumberSequence.new(0.35)
	pe.Color = ColorSequence.new(Color3.new(1, 1, 1))
	pe.Parent = snowfall
	edgeCliffs(M.Rock, M.Snow, 1.8)
	-- campfire with logs to sit on
	cyl(-20, 0, -60, 2.5, 0.4, Color3.fromRGB(90, 85, 80), M.Cobblestone)
	local logs = box(-20, 0.4, -60, 2.5, 0.8, 0.8, Color3.fromRGB(90, 60, 40), M.Wood)
	local camp = Instance.new("Fire")
	camp.Size = 6
	camp.Heat = 10
	camp.Parent = logs
	local cl = Instance.new("PointLight")
	cl.Color = Color3.fromRGB(255, 160, 80)
	cl.Range = 20
	cl.Brightness = 2
	cl.Parent = logs
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		box(-20 + math.cos(a) * 6, 0, -60 + math.sin(a) * 6, 6, 1.4, 1.4, Color3.fromRGB(110, 75, 50), M.Wood, a)
	end
	-- ice fishing hut on the lake and a sled
	box(15, 0.5, 10, 6, 5, 6, Color3.fromRGB(70, 110, 160), M.WoodPlanks)
	wedge(at(15, 6.5, 8.5), Vector3.new(6.4, 2, 3.2), Color3.new(1, 1, 1), M.Snow)
	wedge(at(15, 6.5, 11.5) * CFrame.Angles(0, math.pi, 0), Vector3.new(6.4, 2, 3.2), Color3.new(1, 1, 1), M.Snow)
	box(-40, 0.3, 30, 2.5, 0.5, 6, Color3.fromRGB(200, 50, 50), M.SmoothPlastic)
	-- icicle crystals
	scatter(10, 60, 140, function(x, z)
		local h = rng:NextNumber(5, 11)
		P({ Size = Vector3.new(2, h, 2), CFrame = at(x, h / 2 - 0.5, z) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, 3), rng:NextNumber(-0.25, 0.25)), Color = Color3.fromRGB(170, 225, 255), Material = M.Ice, Transparency = 0.2 })
	end)
	sky(14, Color3.fromRGB(175, 185, 205), Color3.fromRGB(225, 235, 250), 1.2, 0.35)
end

-- Sky City (daytime city) ---------------------------------------------------------------------------
local function buildCity()
	ground(M.Concrete)
	for _, x in ipairs({ -80, 0, 80 }) do
		box(x, -0.05, 0, 20, 0.2, SIZE, Color3.fromRGB(45, 45, 50), M.Asphalt)
		box(0, -0.05, x, SIZE, 0.2, 20, Color3.fromRGB(45, 45, 50), M.Asphalt)
		for i = -8, 8 do
			box(x, 0.15, i * 20, 0.5, 0.05, 7, Color3.fromRGB(245, 245, 245), M.SmoothPlastic)
			box(i * 20, 0.15, x, 7, 0.05, 0.5, Color3.fromRGB(245, 245, 245), M.SmoothPlastic)
		end
	end
	local palette = { Color3.fromRGB(70, 110, 150), Color3.fromRGB(180, 170, 155), Color3.fromRGB(120, 130, 140), Color3.fromRGB(150, 100, 80) }
	local n = 0
	for _, bx in ipairs({ -120, -40, 40, 120 }) do
		for _, bz in ipairs({ -120, -40, 40, 120 }) do
			n += 1
			if math.abs(bx) == 40 and math.abs(bz) == 40 then
				box(bx, 0, bz, 40, 0.4, 40, Color3.fromRGB(80, 150, 70), M.Grass)
				oak(bx - 8, bz - 8, 0.8)
				oak(bx + 9, bz + 7, 0.8)
				box(bx, 0.4, bz, 6, 1.6, 2, Color3.fromRGB(120, 85, 55), M.WoodPlanks)
			else
				local h = rng:NextInteger(18, 70)
				local w = rng:NextInteger(28, 42)
				local c = palette[n % 4 + 1]
				box(bx, 0, bz, w, h, w, c, M.Concrete)
				for y = 5, h - 4, 6 do
					box(bx, y, bz, w + 0.3, 2.4, w + 0.3, Color3.fromRGB(150, 200, 235), M.Glass).Transparency = 0.2
				end
				box(bx, h, bz, w + 1, 1, w + 1, c:Lerp(Color3.new(0, 0, 0), 0.3), M.Concrete)
				box(bx + w / 4, h + 1, bz, 4, 3, 4, Color3.fromRGB(110, 110, 115), M.Metal)
			end
		end
	end
	local carColors = { Color3.fromRGB(220, 50, 50), Color3.fromRGB(40, 90, 200), Color3.fromRGB(240, 240, 240), Color3.fromRGB(30, 30, 30) }
	scatter(14, 30, 150, function(_x, z, i)
		local road = ({ -80, 0, 80 })[i % 3 + 1]
		local onX = i % 2 == 0
		local cx, cz = if onX then road + 4 else z, if onX then z else road - 4
		box(cx, 0.6, cz, if onX then 5 else 10, 2.4, if onX then 10 else 5, carColors[i % 4 + 1], M.SmoothPlastic)
		box(cx, 3, cz, if onX then 4.6 else 5, 1.6, if onX then 5 else 4.6, Color3.fromRGB(30, 35, 45), M.Glass)
	end)
	for _, x in ipairs({ -91, -11, 69 }) do
		for _, z in ipairs({ -130, -50, 30, 110 }) do
			box(x, 0, z, 0.6, 14, 0.6, Color3.fromRGB(60, 60, 65), M.Metal)
			box(x + 1.5, 13.6, z, 3, 0.5, 1, Color3.fromRGB(60, 60, 65), M.Metal)
		end
	end
	-- sidewalks with curbs along every road
	for _, x in ipairs({ -80, 0, 80 }) do
		for _, side in ipairs({ -1, 1 }) do
			box(x + side * 12.5, 0, 0, 5, 0.5, SIZE, Color3.fromRGB(175, 175, 170), M.Concrete)
			box(0, 0, x + side * 12.5, SIZE, 0.5, 5, Color3.fromRGB(175, 175, 170), M.Concrete)
		end
	end
	-- fountain plaza in the middle
	cyl(0, 0, 0, 9, 1.6, Color3.fromRGB(200, 200, 195), M.Marble)
	cyl(0, 1.6, 0, 7.5, 0.4, Color3.fromRGB(90, 160, 220), M.Glass).Transparency = 0.2
	cyl(0, 1.6, 0, 1.2, 5, Color3.fromRGB(200, 200, 195), M.Marble)
	cyl(0, 6.6, 0, 3, 0.6, Color3.fromRGB(200, 200, 195), M.Marble)
	local spray = box(0, 7, 0, 1, 1, 1, Color3.new(1, 1, 1))
	spray.Transparency = 1
	spray.CanCollide = false
	local water = Instance.new("ParticleEmitter")
	water.Rate = 60
	water.Speed = NumberRange.new(8, 10)
	water.Acceleration = Vector3.new(0, -25, 0)
	water.SpreadAngle = Vector2.new(25, 25)
	water.Lifetime = NumberRange.new(0.6, 0.9)
	water.Size = NumberSequence.new(0.4, 0.1)
	water.Color = ColorSequence.new(Color3.fromRGB(180, 220, 255))
	water.Transparency = NumberSequence.new(0.2, 1)
	water.Parent = spray
	-- street trees, benches, bus stops and billboards
	for _, x in ipairs({ -95, -65, -15, 15, 65, 95 }) do
		for _, z in ipairs({ -110, -50, 50, 110 }) do
			oak(x, z, 0.6)
		end
	end
	for _, b in ipairs({ { -14, 30 }, { 66, -30 }, { -94, 60 } }) do
		box(b[1], 0.5, b[2], 1.5, 0.3, 8, Color3.fromRGB(60, 60, 65), M.Metal)
		box(b[1] - 1, 0.5, b[2], 0.3, 7, 8, Color3.fromRGB(150, 200, 235), M.Glass).Transparency = 0.4
		box(b[1], 7.5, b[2], 3, 0.3, 9, Color3.fromRGB(60, 60, 65), M.Metal)
	end
	local ads = { "VENGEANCE", "SWORD FIGHTS", "OPEN CRATES", "GODLY 1.5%" }
	for k, b in ipairs({ { -120, -100 }, { 120, 100 }, { -120, 100 }, { 120, -100 } }) do
		local board = box(b[1], 22, b[2], 18, 8, 0.6, Color3.fromRGB(20, 20, 30), M.SmoothPlastic, if b[1] < 0 then math.pi / 2 else -math.pi / 2)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.CanvasSize = Vector2.new(450, 200)
		sg.LightInfluence = 0
		sg.Parent = board
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundColor3 = Color3.fromRGB(25, 30, 70)
		t.Text = ads[k]
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextColor3 = Color3.fromRGB(255, 210, 70)
		t.Parent = sg
	end
	sky(13, Color3.fromRGB(160, 165, 175), Color3.fromRGB(210, 225, 245), 0.8, 0.25)
end

-- Jungle Temple -----------------------------------------------------------------------------------
local function buildJungle()
	ground(M.LeafyGrass)
	tBlock(0, -4, 80, SIZE + 40, 8, 20, M.Air)
	tBlock(0, -7, 80, SIZE + 40, 2, 24, M.Mud)
	tBlock(0, -4.5, 80, SIZE + 40, 3, 20, M.Water)
	box(-40, 0, 80, 9, 1, 26, Color3.fromRGB(120, 85, 50), M.WoodPlanks)
	box(70, 0, 80, 9, 1, 26, Color3.fromRGB(120, 85, 50), M.WoodPlanks)
	for i = 0, 5 do
		box(0, i * 4, 0, 60 - i * 10, 4, 60 - i * 10, Color3.fromRGB(130 - i * 4, 135 - i * 4, 110), M.Cobblestone)
	end
	for side = 0, 3 do
		local cf = at(0, 0, 0) * CFrame.Angles(0, side * math.pi / 2, 0)
		for st = 0, 11 do
			P({ Size = Vector3.new(8, 2, 2.5), CFrame = cf * CFrame.new(0, st * 2 + 1, -30 - 1.25 + st * 2.5), Color = Color3.fromRGB(115, 120, 95), Material = M.Cobblestone })
		end
	end
	box(0, 24, 0, 10, 8, 10, Color3.fromRGB(95, 100, 80), M.Cobblestone)
	local gem = ball(0, 34, 0, 3, Color3.fromRGB(60, 255, 130), M.Neon)
	local gl = Instance.new("PointLight")
	gl.Color = gem.Color
	gl.Range = 30
	gl.Brightness = 2
	gl.Parent = gem
	scatter(14, 45, 75, function(x, z, i)
		local h = rng:NextNumber(6, 16)
		box(x, 0, z, 4, h, 4, Color3.fromRGB(125, 130, 105), M.Cobblestone)
		if i % 3 == 0 then
			box(x, h, z, 10, 2, 4, Color3.fromRGB(110, 120, 90), M.Cobblestone)
		end
	end)
	scatter(12, 40, 150, function(x, z)
		rock(x, z, rng:NextNumber(4, 7), M.Slate)
	end)
	scatter(34, 90, 155, function(x, z)
		local h = rng:NextNumber(14, 24)
		box(x, 0, z, 2.4, h, 2.4, Color3.fromRGB(95, 70, 45), M.Wood)
		ball(x, h, z, rng:NextNumber(12, 18), Color3.fromRGB(40, rng:NextInteger(115, 150), 45), M.Grass)
		ball(x + 3, h - 3, z, 8, Color3.fromRGB(50, 125, 45), M.Grass)
	end)
	scatter(22, 30, 150, function(x, z)
		ball(x, 0.5, z, rng:NextNumber(3, 6), Color3.fromRGB(60, 150, 55), M.Grass)
	end)
	edgeCliffs(M.Rock, M.LeafyGrass, 1.8)
	-- waterfall from the cliffs into the river
	tBall(0, 10, 168, 26, M.Rock)
	local fall = P({ Size = Vector3.new(14, 26, 1), CFrame = at(0, 13, 150), Color = Color3.fromRGB(150, 210, 240), Material = M.Glass, Transparency = 0.25, CanCollide = false })
	fall.CanQuery = false
	local mist = Instance.new("ParticleEmitter")
	mist.Rate = 40
	mist.Lifetime = NumberRange.new(1, 2)
	mist.Speed = NumberRange.new(2, 4)
	mist.Size = NumberSequence.new(2, 5)
	mist.Transparency = NumberSequence.new(0.6, 1)
	mist.Color = ColorSequence.new(Color3.new(1, 1, 1))
	mist.Parent = fall
	-- rope bridge, tiki totems and vines on the temple
	for k = 0, 9 do
		box(20 + k * 2.2, 1.2, 80, 2, 0.3, 4, Color3.fromRGB(130, 95, 60), M.WoodPlanks)
	end
	for _, z in ipairs({ 78, 82 }) do
		P({ Size = Vector3.new(22, 0.2, 0.2), CFrame = at(30, 3, z), Color = Color3.fromRGB(170, 140, 90), Material = M.Fabric })
	end
	for _, t in ipairs({ { -38, -38 }, { 38, -38 }, { -38, 38 }, { 38, 38 } }) do
		for k = 0, 2 do
			box(t[1], k * 3.2, t[2], 3, 3.2, 3, Color3.fromRGB(150 - k * 15, 110 - k * 10, 70), M.Wood)
			box(t[1], k * 3.2 + 1.4, t[2] - 1.6, 2, 0.6, 0.2, Color3.fromRGB(240, 220, 80), M.SmoothPlastic)
		end
	end
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		local r = 24
		box(math.cos(a) * r, 4 + (k % 3) * 2, math.sin(a) * r, 0.4, 10, 0.4, Color3.fromRGB(50, 120, 45), M.Grass)
	end
	scatter(26, 40, 150, function(x, z, i)
		if i % 4 == 0 then
			flowers(x, z)
		else
			bush(x, z, rng:NextNumber(0.8, 1.3), Color3.fromRGB(50, 130, 50))
		end
	end)
	sky(11, Color3.fromRGB(150, 165, 140), Color3.fromRGB(190, 215, 190), 1.2, 0.3)
end

local BUILDERS = {
	Beach = buildBeach,
	Castle = buildCastle,
	Volcano = buildVolcano,
	["Snowy Peaks"] = buildSnow,
	["Sky City"] = buildCity,
	["Jungle Temple"] = buildJungle,
}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
function Maps.groundAt(x, z)
	if not model then
		return nil
	end
	params.FilterDescendantsInstances = { model, terrain }
	local hit = workspace:Raycast(CENTER + Vector3.new(x, 150, z), Vector3.new(0, -200, 0), params)
	if hit and hit.Instance.Name ~= "Lava" and hit.Material ~= M.Water and (hit.Instance == terrain or hit.Instance.CanCollide) then
		return hit.Position
	end
	return nil
end

function Maps.randomGround(maxR)
	for _ = 1, 25 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = math.sqrt(rng:NextNumber()) * (maxR or RADIUS - 10)
		local pos = Maps.groundAt(math.cos(a) * r, math.sin(a) * r)
		if pos and pos.Y < CENTER.Y + 30 then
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
	local builder = BUILDERS[name] or buildBeach
	builder()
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
		table.insert(spawns, CFrame.new(CENTER + Vector3.new(0, 40, 0)))
	end
	return { model = model, center = CENTER, radius = RADIUS, spawns = spawns }
end

function Maps.clear()
	if model then
		model:Destroy()
		model = nil
	end
	terrain:FillBlock(CFrame.new(CENTER + Vector3.new(0, 40, 0)), Vector3.new(SIZE + 80, 140, SIZE + 80), M.Air)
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
end

return Maps
