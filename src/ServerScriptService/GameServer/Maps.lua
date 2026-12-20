-- Maps (ModuleScript under GameServer)
-- Six big maps, built in code when a round starts and deleted when it ends:
-- Beach, Castle, Volcano, Snowy Peaks, Neon City, Jungle Temple.
-- Maps.build(name) returns { model, center, radius, spawns = {CFrame} }.

local Lighting = game:GetService("Lighting")

local Maps = {}

local CENTER = Vector3.new(0, 0, 3000)
local SIZE = 340
local RADIUS = 160

local model -- current map model
local rng = Random.new()

local function P(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	p.Parent = model
	return p
end

local function at(x, y, z)
	return CFrame.new(CENTER + Vector3.new(x, y, z))
end

local function box(x, y, z, sx, sy, sz, color, mat, extra)
	local props = { Size = Vector3.new(sx, sy, sz), CFrame = at(x, y + sy / 2, z), Color = color, Material = mat or Enum.Material.SmoothPlastic }
	for k, v in pairs(extra or {}) do
		props[k] = v
	end
	return P(props)
end

local function cyl(x, y, z, radius, height, color, mat)
	return P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, radius * 2, radius * 2), CFrame = at(x, y + height / 2, z) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = mat or Enum.Material.SmoothPlastic })
end

local function ball(x, y, z, d, color, mat)
	return P({ Shape = Enum.PartType.Ball, Size = Vector3.new(d, d, d), CFrame = at(x, y, z), Color = color, Material = mat or Enum.Material.SmoothPlastic })
end

local function wedge(cf, size, color, mat)
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = mat or Enum.Material.SmoothPlastic
	w.Parent = model
	return w
end

local function floor(color, mat)
	return box(0, -4, 0, SIZE, 4, SIZE, color, mat)
end

local function lava(x, z, sx, sz)
	local l = box(x, 0, z, sx, 0.4, sz, Color3.fromRGB(255, 100, 20), Enum.Material.Neon)
	l.Name = "Lava"
	l.Touched:Connect(function(hit)
		local hum = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
		if hum and not hum:GetAttribute("God") then
			hum.Health = 0
		end
	end)
	return l
end

-- random spots in a ring, avoiding the middle, so a scatter doesn't clump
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
		local w = P({ Name = "Boundary", Size = Vector3.new(45, 120, 2), CFrame = at(math.cos(a) * (RADIUS + 8), 60, math.sin(a) * (RADIUS + 8)) * CFrame.Angles(0, -a + math.pi / 2, 0), Transparency = 1 })
		w.CanQuery = false
	end
end

local function setLighting(clock, ambient, fogColor, fogEnd)
	Lighting.ClockTime = clock
	Lighting.OutdoorAmbient = ambient
	Lighting.FogColor = fogColor or Color3.fromRGB(190, 200, 220)
	Lighting.FogEnd = fogEnd or 100000
end

-- Beach ----------------------------------------------------------------------------------
local function palm(x, z)
	local lean = rng:NextNumber(-0.25, 0.25)
	local pos = Vector3.new(x, 0, z)
	for i = 0, 4 do
		box(pos.X + i * lean * 2, i * 3.2, pos.Z, 1.6 - i * 0.12, 3.4, 1.6 - i * 0.12, Color3.fromRGB(140, 105, 65), Enum.Material.Wood)
	end
	local top = Vector3.new(pos.X + 5 * lean * 2, 16, pos.Z)
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		P({ Size = Vector3.new(1.6, 0.3, 9), CFrame = at(top.X, top.Y, top.Z) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-20), 0, 0) * CFrame.new(0, 0, -4.3), Color = Color3.fromRGB(60, 160, 60), Material = Enum.Material.Grass })
	end
	ball(top.X, top.Y - 0.6, top.Z, 1.4, Color3.fromRGB(110, 80, 40))
end

local function hut(x, z, rot)
	local cf = at(x, 0, z) * CFrame.Angles(0, rot, 0)
	P({ Size = Vector3.new(16, 9, 12), CFrame = cf * CFrame.new(0, 4.5, 0), Color = Color3.fromRGB(170, 130, 80), Material = Enum.Material.WoodPlanks })
	P({ Size = Vector3.new(4, 6, 0.4), CFrame = cf * CFrame.new(0, 3, -6.1), Color = Color3.fromRGB(60, 40, 25), Material = Enum.Material.Wood })
	wedge(cf * CFrame.new(0, 11, -3.5), Vector3.new(18, 4, 7), Color3.fromRGB(200, 170, 90), Enum.Material.Grass)
	wedge(cf * CFrame.new(0, 11, 3.5) * CFrame.Angles(0, math.pi, 0), Vector3.new(18, 4, 7), Color3.fromRGB(200, 170, 90), Enum.Material.Grass)
end

local function buildBeach()
	floor(Color3.fromRGB(235, 215, 160), Enum.Material.Sand)
	local water = box(0, 0, 135, SIZE, 0.6, 70, Color3.fromRGB(40, 150, 220), Enum.Material.Glass, { Transparency = 0.35, CanCollide = false })
	water.CanQuery = false
	box(0, -0.2, 102, SIZE, 0.4, 8, Color3.fromRGB(250, 250, 255), Enum.Material.Sand, { Transparency = 0.3 })
	-- pier
	box(60, 2, 125, 10, 1, 60, Color3.fromRGB(150, 110, 70), Enum.Material.WoodPlanks)
	for i = 0, 5 do
		box(55, -2, 100 + i * 11, 1, 5, 1, Color3.fromRGB(100, 70, 45), Enum.Material.Wood)
		box(65, -2, 100 + i * 11, 1, 5, 1, Color3.fromRGB(100, 70, 45), Enum.Material.Wood)
	end
	scatter(16, 40, 150, function(x, z)
		if z < 95 then
			palm(x, z)
		end
	end)
	hut(-70, -60, 0.3)
	hut(30, -100, -0.4)
	hut(-110, 40, 1.2)
	hut(100, -20, -1.4)
	-- umbrellas and towels
	local colors = { Color3.fromRGB(255, 80, 80), Color3.fromRGB(80, 160, 255), Color3.fromRGB(255, 220, 60), Color3.fromRGB(120, 230, 120) }
	scatter(8, 50, 90, function(x, z, i)
		local c = colors[i % 4 + 1]
		box(x, 0, z, 0.4, 7, 0.4, Color3.new(1, 1, 1))
		cyl(x, 7, z, 4.5, 0.5, c)
		box(x + 3, 0, z + 2, 3, 0.2, 6, c, Enum.Material.Fabric)
	end)
	-- rocks
	scatter(12, 30, 145, function(x, z)
		ball(x, 1, z, rng:NextNumber(5, 10), Color3.fromRGB(120, 115, 110), Enum.Material.Rock)
	end)
	-- volleyball net
	box(0, 0, -30, 0.6, 9, 0.6, Color3.new(1, 1, 1))
	box(0, 0, -10, 0.6, 9, 0.6, Color3.new(1, 1, 1))
	box(0, 5, -20, 0.2, 4, 20, Color3.new(1, 1, 1), Enum.Material.Fabric, { Transparency = 0.5 })
	setLighting(13, Color3.fromRGB(150, 150, 160))
end

-- Castle ---------------------------------------------------------------------------------
local function buildCastle()
	floor(Color3.fromRGB(90, 150, 70), Enum.Material.Grass)
	local stone = Color3.fromRGB(150, 145, 140)
	local dark = Color3.fromRGB(110, 105, 100)
	-- outer walls with a gate in each side
	for _, s in ipairs({ { 0, -60, 120, 6 }, { 0, 60, 120, 6 }, { -60, 0, 6, 120 }, { 60, 0, 6, 120 } }) do
		local horizontal = s[3] > s[4]
		for _, half in ipairs({ -1, 1 }) do
			local len = 48
			local off = half * (len / 2 + 12)
			local x = if horizontal then s[1] + off else s[1]
			local z = if horizontal then s[2] else s[2] + off
			box(x, 0, z, if horizontal then len else 6, 12, if horizontal then 6 else len, stone, Enum.Material.Brick)
			-- battlements
			for b = -2, 2 do
				local bx = if horizontal then x + b * 10 else x
				local bz = if horizontal then z else z + b * 10
				box(bx, 12, bz, if horizontal then 4 else 6.4, 3, if horizontal then 6.4 else 4, dark, Enum.Material.Brick)
			end
		end
		-- stairs up to the wall walk
		local sx = if horizontal then s[1] + 30 else s[1] + (if s[1] > 0 then -7 else 7)
		local sz = if horizontal then s[2] + (if s[2] > 0 then -7 else 7) else s[2] + 30
		for step = 0, 5 do
			box(sx + (if horizontal then step * 2.5 else 0), 0, sz + (if horizontal then 0 else step * 2.5), if horizontal then 2.5 else 8, 2 * (step + 1), if horizontal then 8 else 2.5, dark, Enum.Material.Slate)
		end
	end
	for _, c in ipairs({ { -60, -60 }, { 60, -60 }, { -60, 60 }, { 60, 60 } }) do
		cyl(c[1], 0, c[2], 9, 22, stone, Enum.Material.Brick)
		cyl(c[1], 22, c[2], 10, 2, dark, Enum.Material.Brick)
		for r = 0, 4 do
			cyl(c[1], 24 + r * 2, c[2], 10 - r * 2, 2, Color3.fromRGB(150, 40, 40), Enum.Material.Slate)
		end
	end
	-- keep in the middle with ramps
	box(0, 0, 0, 30, 18, 30, stone, Enum.Material.Brick)
	box(0, 18, 0, 32, 2, 32, dark, Enum.Material.Brick)
	box(0, 0, 0, 8, 10, 30.4, Color3.fromRGB(70, 50, 35), Enum.Material.Wood) -- doorway look
	wedge(at(-11, 9, 33) * CFrame.Angles(0, math.pi, 0), Vector3.new(6, 18, 36), dark, Enum.Material.Slate)
	wedge(at(11, 9, -33), Vector3.new(6, 18, 36), dark, Enum.Material.Slate)
	-- banners
	for _, x in ipairs({ -10, 10 }) do
		box(x, 8, -15.4, 4, 9, 0.3, Color3.fromRGB(40, 60, 170), Enum.Material.Fabric)
		box(x, 8, 15.4, 4, 9, 0.3, Color3.fromRGB(170, 40, 40), Enum.Material.Fabric)
	end
	-- outside: trees, hay, carts
	scatter(22, 85, 150, function(x, z)
		box(x, 0, z, 2, 9, 2, Color3.fromRGB(100, 70, 40), Enum.Material.Wood)
		ball(x, 12, z, rng:NextNumber(9, 13), Color3.fromRGB(50, 130, 50), Enum.Material.Grass)
	end)
	scatter(10, 70, 80, function(x, z)
		cyl(x, 0, z, 2.5, 3, Color3.fromRGB(220, 190, 90), Enum.Material.Grass)
	end)
	setLighting(16, Color3.fromRGB(140, 140, 150))
end

-- Volcano --------------------------------------------------------------------------------
local function buildVolcano()
	floor(Color3.fromRGB(60, 45, 40), Enum.Material.Basalt)
	-- stepped cone
	for i = 0, 7 do
		cyl(0, i * 3, 0, 48 - i * 5.5, 3, Color3.fromRGB(70 - i * 3, 50 - i * 2, 45), Enum.Material.Basalt)
	end
	cyl(0, 24, 0, 6, 0.6, Color3.fromRGB(255, 90, 20), Enum.Material.Neon)
	local crater = box(0, 24, 0, 1, 1, 1, Color3.new(1, 1, 1), nil, { Transparency = 1, CanCollide = false })
	local fire = Instance.new("Fire")
	fire.Size = 25
	fire.Heat = 25
	fire.Parent = crater
	local smoke = Instance.new("Smoke")
	smoke.Size = 40
	smoke.RiseVelocity = 20
	smoke.Color = Color3.fromRGB(60, 60, 60)
	smoke.Parent = crater
	-- lava rivers (touching them kills you)
	lava(0, 90, 10, 60)
	lava(-95, 0, 50, 10)
	lava(80, -70, 10, 40)
	for _, b in ipairs({ { 0, 70 }, { -75, 0 }, { 80, -60 } }) do
		local horizontal = b[1] == -75
		box(b[1], 0.4, b[2], if horizontal then 4 else 16, 1, if horizontal then 16 else 4, Color3.fromRGB(80, 60, 50), Enum.Material.Slate) -- bridges
	end
	-- obsidian spikes and rocks
	scatter(18, 60, 150, function(x, z)
		local h = rng:NextNumber(8, 20)
		P({ Size = Vector3.new(4, h, 4), CFrame = at(x, h / 2, z) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 3), rng:NextNumber(-0.2, 0.2)), Color = Color3.fromRGB(30, 20, 40), Material = Enum.Material.Glass })
	end)
	scatter(16, 55, 150, function(x, z)
		ball(x, 1, z, rng:NextNumber(6, 12), Color3.fromRGB(80, 60, 50), Enum.Material.Rock)
	end)
	setLighting(18.2, Color3.fromRGB(160, 90, 70), Color3.fromRGB(120, 50, 30), 700)
end

-- Snowy Peaks ---------------------------------------------------------------------------
local function pine(x, z, h)
	box(x, 0, z, 1.6, 4, 1.6, Color3.fromRGB(90, 60, 40), Enum.Material.Wood)
	for i = 0, 3 do
		local r = (4 - i) * 1.8 * h
		cyl(x, 3 + i * 3.2 * h, z, r, 3 * h, Color3.fromRGB(40, 100 + i * 10, 60), Enum.Material.Grass)
		cyl(x, 3 + i * 3.2 * h + 3 * h, z, r * 0.8, 0.5, Color3.new(1, 1, 1), Enum.Material.Snow)
	end
end

local function buildSnow()
	floor(Color3.fromRGB(240, 245, 255), Enum.Material.Snow)
	local lake = cyl(0, 0, 0, 40, 0.3, Color3.fromRGB(170, 220, 255), Enum.Material.Ice)
	lake.CustomPhysicalProperties = PhysicalProperties.new(0.9, 0.02, 0.1, 100, 1)
	scatter(26, 55, 150, function(x, z)
		pine(x, z, rng:NextNumber(0.8, 1.3))
	end)
	-- snow hills
	scatter(8, 70, 130, function(x, z)
		ball(x, -6, z, rng:NextNumber(22, 34), Color3.fromRGB(235, 240, 250), Enum.Material.Snow)
	end)
	-- cabins
	for _, c in ipairs({ { -60, -40, 0.4 }, { 70, 40, -0.8 }, { 10, 90, 2.4 } }) do
		local cf = at(c[1], 0, c[2]) * CFrame.Angles(0, c[3], 0)
		P({ Size = Vector3.new(18, 10, 14), CFrame = cf * CFrame.new(0, 5, 0), Color = Color3.fromRGB(120, 75, 45), Material = Enum.Material.WoodPlanks })
		wedge(cf * CFrame.new(0, 12.5, -4), Vector3.new(20, 5, 8), Color3.new(1, 1, 1), Enum.Material.Snow)
		wedge(cf * CFrame.new(0, 12.5, 4) * CFrame.Angles(0, math.pi, 0), Vector3.new(20, 5, 8), Color3.new(1, 1, 1), Enum.Material.Snow)
		local win = P({ Size = Vector3.new(4, 3, 0.3), CFrame = cf * CFrame.new(4, 5, -7.1), Color = Color3.fromRGB(255, 200, 120), Material = Enum.Material.Neon })
		local l = Instance.new("PointLight")
		l.Color = win.Color
		l.Parent = win
	end
	-- snowmen
	scatter(5, 45, 60, function(x, z)
		ball(x, 2.5, z, 5, Color3.new(1, 1, 1), Enum.Material.Snow)
		ball(x, 6.2, z, 3.6, Color3.new(1, 1, 1), Enum.Material.Snow)
		ball(x, 9, z, 2.6, Color3.new(1, 1, 1), Enum.Material.Snow)
		box(x, 8.7, z - 1.3, 0.3, 0.3, 1.2, Color3.fromRGB(255, 130, 30))
	end)
	local snowfall = box(0, 80, 0, SIZE, 1, SIZE, Color3.new(1, 1, 1), nil, { Transparency = 1, CanCollide = false })
	snowfall.CanQuery = false
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 120
	pe.Lifetime = NumberRange.new(8, 10)
	pe.Speed = NumberRange.new(8, 12)
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Size = NumberSequence.new(0.4)
	pe.Color = ColorSequence.new(Color3.new(1, 1, 1))
	pe.Parent = snowfall
	setLighting(15, Color3.fromRGB(170, 180, 200), Color3.fromRGB(220, 230, 245), 600)
end

-- Neon City -------------------------------------------------------------------------------
local function buildCity()
	floor(Color3.fromRGB(35, 35, 40), Enum.Material.Asphalt)
	local neon = { Color3.fromRGB(255, 50, 200), Color3.fromRGB(50, 220, 255), Color3.fromRGB(255, 230, 60), Color3.fromRGB(120, 80, 255) }
	-- roads
	for _, x in ipairs({ -80, 0, 80 }) do
		box(x, 0, 0, 20, 0.2, SIZE, Color3.fromRGB(25, 25, 28), Enum.Material.Asphalt)
		box(0, 0, x, SIZE, 0.2, 20, Color3.fromRGB(25, 25, 28), Enum.Material.Asphalt)
		for i = -8, 8 do
			box(x, 0.21, i * 20, 0.6, 0.05, 8, Color3.fromRGB(255, 220, 60), Enum.Material.Neon)
			box(i * 20, 0.21, x, 8, 0.05, 0.6, Color3.fromRGB(255, 220, 60), Enum.Material.Neon)
		end
	end
	-- buildings on each block
	local n = 0
	for _, bx in ipairs({ -120, -40, 40, 120 }) do
		for _, bz in ipairs({ -120, -40, 40, 120 }) do
			n += 1
			if not (math.abs(bx) == 40 and math.abs(bz) == 40) then
				local h = rng:NextInteger(14, 60)
				local w = rng:NextInteger(26, 44)
				local col = neon[n % 4 + 1]
				box(bx, 0, bz, w, h, w, Color3.fromRGB(30, 30, 45), Enum.Material.Concrete)
				for y = 6, h - 4, 8 do
					box(bx, y, bz, w + 0.3, 0.6, w + 0.3, col, Enum.Material.Neon)
				end
				box(bx, h, bz, w + 1, 1, w + 1, col, Enum.Material.Neon)
			else
				-- small plaza blocks with low cover you can jump on
				box(bx, 0, bz, 12, 4, 12, Color3.fromRGB(60, 60, 75), Enum.Material.Concrete)
				box(bx + 12, 0, bz - 8, 6, 2, 6, Color3.fromRGB(60, 60, 75), Enum.Material.Concrete)
			end
		end
	end
	-- cars
	scatter(14, 30, 150, function(x, z, i)
		local onX = i % 2 == 0
		local roadPos = ({ -80, 0, 80 })[i % 3 + 1]
		local cx = if onX then roadPos + 4 else x
		local cz = if onX then z else roadPos - 4
		local col = neon[i % 4 + 1]
		box(cx, 0.6, cz, if onX then 6 else 11, 3, if onX then 11 else 6, col, Enum.Material.SmoothPlastic)
		box(cx, 3.6, cz, if onX then 5 else 6, 2, if onX then 6 else 5, Color3.fromRGB(20, 20, 30), Enum.Material.Glass)
	end)
	-- street lights
	for _, x in ipairs({ -90, -10, 70 }) do
		for _, z in ipairs({ -130, -50, 30, 110 }) do
			box(x, 0, z, 0.8, 14, 0.8, Color3.fromRGB(50, 50, 60), Enum.Material.Metal)
			local b = ball(x, 14.5, z, 2, neon[(x + z) % 4 + 1], Enum.Material.Neon)
			local l = Instance.new("PointLight")
			l.Color = b.Color
			l.Range = 26
			l.Brightness = 2
			l.Parent = b
		end
	end
	setLighting(0.5, Color3.fromRGB(90, 80, 130), Color3.fromRGB(30, 20, 50), 800)
end

-- Jungle Temple ---------------------------------------------------------------------------
local function buildJungle()
	floor(Color3.fromRGB(70, 130, 50), Enum.Material.Grass)
	local stone = Color3.fromRGB(130, 135, 110)
	-- stepped temple
	for i = 0, 5 do
		box(0, i * 4, 0, 60 - i * 10, 4, 60 - i * 10, Color3.fromRGB(125 - i * 4, 130 - i * 4, 105), Enum.Material.Cobblestone)
	end
	box(0, 24, 0, 8, 6, 8, Color3.fromRGB(90, 95, 75), Enum.Material.Cobblestone)
	local gem = ball(0, 31, 0, 3, Color3.fromRGB(60, 255, 120), Enum.Material.Neon)
	local gl = Instance.new("PointLight")
	gl.Color = gem.Color
	gl.Range = 30
	gl.Brightness = 2
	gl.Parent = gem
	-- river with two bridges
	local river = box(0, 0, 80, SIZE, 0.3, 18, Color3.fromRGB(40, 120, 150), Enum.Material.Glass, { Transparency = 0.25 })
	river.CanQuery = false
	box(-40, 0.3, 80, 10, 1.4, 24, Color3.fromRGB(120, 85, 50), Enum.Material.WoodPlanks)
	box(70, 0.3, 80, 10, 1.4, 24, Color3.fromRGB(120, 85, 50), Enum.Material.WoodPlanks)
	-- ruins
	scatter(14, 45, 75, function(x, z, i)
		local h = rng:NextNumber(6, 16)
		box(x, 0, z, 4, h, 4, stone, Enum.Material.Cobblestone)
		if i % 3 == 0 then
			box(x, h, z, 10, 2, 4, stone, Enum.Material.Cobblestone)
		end
	end)
	-- jungle trees
	scatter(34, 85, 155, function(x, z)
		local h = rng:NextNumber(14, 24)
		box(x, 0, z, 2.4, h, 2.4, Color3.fromRGB(90, 65, 40), Enum.Material.Wood)
		ball(x, h, z, rng:NextNumber(12, 18), Color3.fromRGB(30, rng:NextInteger(110, 150), 40), Enum.Material.Grass)
		ball(x + 3, h - 3, z, 8, Color3.fromRGB(40, 120, 40), Enum.Material.Grass)
	end)
	scatter(20, 30, 150, function(x, z)
		ball(x, 0.5, z, rng:NextNumber(3, 6), Color3.fromRGB(60, 150, 50), Enum.Material.Grass)
	end)
	setLighting(9.5, Color3.fromRGB(130, 150, 120), Color3.fromRGB(150, 180, 150), 900)
end

local BUILDERS = {
	Beach = buildBeach,
	Castle = buildCastle,
	Volcano = buildVolcano,
	["Snowy Peaks"] = buildSnow,
	["Neon City"] = buildCity,
	["Jungle Temple"] = buildJungle,
}

-- top of whatever is at (x, z) on the map
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
function Maps.groundAt(x, z)
	if not model then
		return nil
	end
	params.FilterDescendantsInstances = { model }
	local origin = CENTER + Vector3.new(x, 150, z)
	local hit = workspace:Raycast(origin, Vector3.new(0, -200, 0), params)
	if hit and hit.Instance.Name ~= "Lava" and hit.Instance.CanCollide then
		return hit.Position
	end
	return nil
end

function Maps.randomGround(maxR)
	for _ = 1, 20 do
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
	-- spawn ring, dropped onto the ground
	local spawns = {}
	for i = 1, 48 do
		local a = i / 48 * math.pi * 2
		local r = if i % 2 == 0 then 125 else 105
		local x, z = math.cos(a) * r, math.sin(a) * r
		local g = Maps.groundAt(x, z)
		if g and g.Y < CENTER.Y + 8 then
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
end

function Maps.resetLighting()
	Lighting.ClockTime = 14.5
	Lighting.OutdoorAmbient = Color3.fromRGB(130, 130, 160)
	Lighting.FogEnd = 100000
end

return Maps
