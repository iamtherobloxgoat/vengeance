-- Map (ModuleScript under GameServer)
-- Builds the whole world in code: the lobby with three portals, the Free-For-All arena,
-- the Teams arena and the duel arenas. Also sets the lighting.

local Lighting = game:GetService("Lighting")

local Map = {}

Map.Spawns = { Lobby = {}, FFA = {}, Red = {}, Blue = {}, Duel = {} }
Map.Pads = {} -- [mode] = Part
Map.Centers = {}

local folder

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(p :: any)[k] = v
		end
	end
	p.Parent = props.Parent or folder
	return p
end

local function label(parent, text, sub, color, height)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(16, 0, 5, 0)
	bb.StudsOffset = Vector3.new(0, height or 6, 0)
	bb.MaxDistance = 200
	bb.LightInfluence = 0
	bb.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 0.62)
	t.BackgroundTransparency = 1
	t.Text = text
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.2
	t.Parent = bb
	if sub then
		local s = t:Clone()
		s.Size = UDim2.fromScale(1, 0.32)
		s.Position = UDim2.fromScale(0, 0.66)
		s.Text = sub
		s.Font = Enum.Font.GothamBold
		s.TextColor3 = Color3.new(1, 1, 1)
		s.Parent = bb
	end
	return bb
end

local function wallRing(center, radius, segments, height, color, parent)
	for i = 1, segments do
		local a = (i / segments) * math.pi * 2
		local len = 2 * math.pi * radius / segments + 1
		part({
			Name = "Wall",
			Size = Vector3.new(len, height, 3),
			CFrame = CFrame.new(center + Vector3.new(math.cos(a) * radius, height / 2, math.sin(a) * radius))
				* CFrame.Angles(0, -a + math.pi / 2, 0),
			Color = color,
			Material = Enum.Material.Slate,
			Parent = parent,
		})
	end
end

local function lamp(pos, parent)
	part({ Name = "LampPost", Size = Vector3.new(0.8, 12, 0.8), CFrame = CFrame.new(pos + Vector3.new(0, 6, 0)), Color = Color3.fromRGB(40, 40, 45), Material = Enum.Material.Metal, Parent = parent })
	local bulb = part({ Name = "Lamp", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(pos + Vector3.new(0, 12.5, 0)), Color = Color3.fromRGB(255, 220, 150), Material = Enum.Material.Neon, Parent = parent })
	local light = Instance.new("PointLight")
	light.Range = 26
	light.Brightness = 1.4
	light.Color = Color3.fromRGB(255, 210, 150)
	light.Parent = bulb
end

local function facing(pos, target)
	return CFrame.lookAt(pos, Vector3.new(target.X, pos.Y, target.Z))
end

-- Lobby ------------------------------------------------------------------------
local function buildLobby()
	local m = Instance.new("Model")
	m.Name = "Lobby"
	m.Parent = folder
	local c = Vector3.new(0, 0, 0)
	Map.Centers.Lobby = c
	part({ Name = "Ground", Size = Vector3.new(400, 2, 400), CFrame = CFrame.new(0, -6, 0), Color = Color3.fromRGB(80, 120, 60), Material = Enum.Material.Grass, Parent = m })
	part({ Name = "Plaza", Size = Vector3.new(150, 6, 150), CFrame = CFrame.new(0, -3, 0), Color = Color3.fromRGB(170, 165, 155), Material = Enum.Material.Cobblestone, Parent = m })
	part({ Name = "PlazaRim", Size = Vector3.new(156, 5.6, 156), CFrame = CFrame.new(0, -3.3, 0), Color = Color3.fromRGB(110, 105, 100), Material = Enum.Material.Slate, Parent = m })
	-- border walls
	for _, d in ipairs({ { 0, 76, 152, 3 }, { 0, -76, 152, 3 }, { 76, 0, 3, 152 }, { -76, 0, 3, 152 } }) do
		part({ Name = "Wall", Size = Vector3.new(d[3], 4, d[4]), CFrame = CFrame.new(d[1], 2, d[2]), Color = Color3.fromRGB(120, 112, 100), Material = Enum.Material.Slate, Parent = m })
	end
	for _, x in ipairs({ -60, -20, 20, 60 }) do
		lamp(Vector3.new(x, 0, 60), m)
		lamp(Vector3.new(x, 0, -10), m)
	end

	-- sword in the stone
	part({ Name = "Stone", Size = Vector3.new(10, 5, 10), CFrame = CFrame.new(0, 2.5, 25) * CFrame.Angles(0, math.rad(20), 0), Color = Color3.fromRGB(105, 100, 95), Material = Enum.Material.Rock, Parent = m })
	part({ Name = "StoneTop", Size = Vector3.new(7, 2, 7), CFrame = CFrame.new(0, 6, 25) * CFrame.Angles(0, math.rad(50), 0), Color = Color3.fromRGB(95, 92, 88), Material = Enum.Material.Rock, Parent = m })
	part({ Name = "BigBlade", Size = Vector3.new(1.2, 14, 0.4), CFrame = CFrame.new(0, 13, 25) * CFrame.Angles(0, 0, math.rad(4)), Color = Color3.fromRGB(210, 215, 225), Material = Enum.Material.Metal, Reflectance = 0.25, Parent = m })
	part({ Name = "BigGuard", Size = Vector3.new(6, 0.8, 1), CFrame = CFrame.new(0.5, 20.5, 25) * CFrame.Angles(0, 0, math.rad(4)), Color = Color3.fromRGB(200, 160, 60), Material = Enum.Material.Metal, Parent = m })
	part({ Name = "BigGrip", Size = Vector3.new(0.8, 4, 0.8), CFrame = CFrame.new(0.65, 23, 25) * CFrame.Angles(0, 0, math.rad(4)), Color = Color3.fromRGB(90, 55, 30), Material = Enum.Material.Wood, Parent = m })
	local title = part({ Name = "TitleAnchor", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(0, 28, 25), Transparency = 1, CanCollide = false, Parent = m })
	label(title, "BLADE CLASH", "Pick a portal or press PLAY", Color3.fromRGB(255, 200, 60), 2)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(0, 0.5, 50)
	spawn.Color = Color3.fromRGB(255, 200, 60)
	spawn.Material = Enum.Material.Neon
	spawn.Transparency = 0.4
	spawn.Duration = 0
	spawn.Parent = m
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		table.insert(Map.Spawns.Lobby, facing(Vector3.new(math.cos(a) * 6, 3, 50 + math.sin(a) * 6), Vector3.new(0, 0, -40)))
	end

	-- portals
	local portals = {
		{ Mode = "Duel", X = -45, Title = "DUELS", Sub = "1v1 - best of 3", Color = Color3.fromRGB(180, 90, 255) },
		{ Mode = "FFA", X = 0, Title = "FREE FOR ALL", Sub = "Everyone vs everyone", Color = Color3.fromRGB(255, 150, 40) },
		{ Mode = "Team", X = 45, Title = "TEAMS", Sub = "Red vs Blue", Color = Color3.fromRGB(70, 150, 255) },
	}
	for _, p in ipairs(portals) do
		local base = Vector3.new(p.X, 0, -50)
		for _, side in ipairs({ -8, 8 }) do
			part({ Name = "Pillar", Size = Vector3.new(3, 18, 3), CFrame = CFrame.new(base + Vector3.new(side, 9, 0)), Color = Color3.fromRGB(60, 58, 65), Material = Enum.Material.Slate, Parent = m })
		end
		part({ Name = "Arch", Size = Vector3.new(19, 3, 3.4), CFrame = CFrame.new(base + Vector3.new(0, 19, 0)), Color = Color3.fromRGB(60, 58, 65), Material = Enum.Material.Slate, Parent = m })
		part({ Name = "ArchGlow", Size = Vector3.new(19.2, 0.6, 3.6), CFrame = CFrame.new(base + Vector3.new(0, 17.4, 0)), Color = p.Color, Material = Enum.Material.Neon, Parent = m })
		local veil = part({ Name = "Veil", Size = Vector3.new(13, 16, 0.4), CFrame = CFrame.new(base + Vector3.new(0, 9, 0)), Color = p.Color, Material = Enum.Material.ForceField, Transparency = 0.3, CanCollide = false, Parent = m })
		veil.CanQuery = false
		local pad = part({ Name = p.Mode .. "Pad", Size = Vector3.new(13, 1, 10), CFrame = CFrame.new(base + Vector3.new(0, 0.5, 0)), Color = p.Color, Material = Enum.Material.Neon, Parent = m })
		local light = Instance.new("PointLight")
		light.Color = p.Color
		light.Range = 20
		light.Brightness = 2
		light.Parent = pad
		label(pad, p.Title, p.Sub, p.Color, 22)
		Map.Pads[p.Mode] = pad
	end
end

-- Free For All ------------------------------------------------------------------
local function buildFFA()
	local m = Instance.new("Model")
	m.Name = "FFAArena"
	m.Parent = folder
	local c = Vector3.new(0, 0, 700)
	Map.Centers.FFA = c
	part({ Name = "Floor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 150, 150), CFrame = CFrame.new(c + Vector3.new(0, -2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(150, 110, 80), Material = Enum.Material.Sand, Parent = m })
	part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 60, 60), CFrame = CFrame.new(c + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 150, 40), Material = Enum.Material.Neon, Transparency = 0.6, Parent = m })
	wallRing(c, 75, 32, 14, Color3.fromRGB(120, 90, 70), m)
	-- centre stage with ramps
	part({ Name = "Stage", Size = Vector3.new(22, 4, 22), CFrame = CFrame.new(c + Vector3.new(0, 2, 0)), Color = Color3.fromRGB(110, 85, 65), Material = Enum.Material.Brick, Parent = m })
	for i = 0, 3 do
		local a = i * math.pi / 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		part({ Name = "Ramp", Size = Vector3.new(8, 1, 12), CFrame = CFrame.lookAt(c + dir * 16.5 + Vector3.new(0, 2, 0), c + Vector3.new(0, 2, 0)) * CFrame.Angles(math.rad(19), 0, 0), Color = Color3.fromRGB(110, 85, 65), Material = Enum.Material.Brick, Parent = m })
	end
	-- pillars for cover
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * math.pi * 2
		local pos = c + Vector3.new(math.cos(a) * 38, 0, math.sin(a) * 38)
		part({ Name = "Pillar", Size = Vector3.new(5, 16, 5), CFrame = CFrame.new(pos + Vector3.new(0, 8, 0)), Color = Color3.fromRGB(190, 180, 160), Material = Enum.Material.Marble, Parent = m })
		local torch = part({ Name = "Torch", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pos + Vector3.new(0, 16.8, 0)), Color = Color3.fromRGB(255, 140, 40), Material = Enum.Material.Neon, Parent = m })
		local fire = Instance.new("Fire")
		fire.Size = 4
		fire.Heat = 6
		fire.Parent = torch
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 160, 80)
		light.Range = 22
		light.Parent = torch
	end
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		table.insert(Map.Spawns.FFA, facing(c + Vector3.new(math.cos(a) * 60, 3, math.sin(a) * 60), c))
	end
end

-- Teams --------------------------------------------------------------------------
local function buildTeams()
	local m = Instance.new("Model")
	m.Name = "TeamArena"
	m.Parent = folder
	local c = Vector3.new(700, 0, 0)
	Map.Centers.Team = c
	part({ Name = "Floor", Size = Vector3.new(220, 4, 120), CFrame = CFrame.new(c + Vector3.new(0, -2, 0)), Color = Color3.fromRGB(90, 95, 100), Material = Enum.Material.Concrete, Parent = m })
	part({ Name = "RedBase", Size = Vector3.new(40, 0.4, 116), CFrame = CFrame.new(c + Vector3.new(-88, 0.2, 0)), Color = Color3.fromRGB(170, 40, 45), Material = Enum.Material.SmoothPlastic, Parent = m })
	part({ Name = "BlueBase", Size = Vector3.new(40, 0.4, 116), CFrame = CFrame.new(c + Vector3.new(88, 0.2, 0)), Color = Color3.fromRGB(40, 80, 180), Material = Enum.Material.SmoothPlastic, Parent = m })
	part({ Name = "MidLine", Size = Vector3.new(1, 0.42, 116), CFrame = CFrame.new(c + Vector3.new(0, 0.21, 0)), Color = Color3.new(1, 1, 1), Material = Enum.Material.Neon, Parent = m })
	for _, d in ipairs({ { 0, 61, 224, 3 }, { 0, -61, 224, 3 }, { 111, 0, 3, 124 }, { -111, 0, 3, 124 } }) do
		part({ Name = "Wall", Size = Vector3.new(d[3], 14, d[4]), CFrame = CFrame.new(c + Vector3.new(d[1], 7, d[2])), Color = Color3.fromRGB(60, 62, 70), Material = Enum.Material.DiamondPlate, Parent = m })
	end
	-- cover in the middle
	local cover = { { -40, -30 }, { -40, 30 }, { 40, -30 }, { 40, 30 }, { -15, 0 }, { 15, 0 }, { 0, -42 }, { 0, 42 } }
	for _, p in ipairs(cover) do
		part({ Name = "Crate", Size = Vector3.new(7, 7, 7), CFrame = CFrame.new(c + Vector3.new(p[1], 3.5, p[2])), Color = Color3.fromRGB(140, 100, 60), Material = Enum.Material.WoodPlanks, Parent = m })
	end
	part({ Name = "Bridge", Size = Vector3.new(30, 6, 10), CFrame = CFrame.new(c + Vector3.new(0, 3, 0)), Color = Color3.fromRGB(100, 100, 110), Material = Enum.Material.Concrete, Parent = m })
	for i = -2, 3 do
		local z = i * 16 - 8
		table.insert(Map.Spawns.Red, facing(c + Vector3.new(-95, 3, z), c))
		table.insert(Map.Spawns.Blue, facing(c + Vector3.new(95, 3, z), c))
	end
	local rl = part({ Name = "RedSign", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(c + Vector3.new(-105, 12, 0)), Transparency = 1, CanCollide = false, Parent = m })
	label(rl, "RED", nil, Color3.fromRGB(255, 70, 70), 4)
	local bl = part({ Name = "BlueSign", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(c + Vector3.new(105, 12, 0)), Transparency = 1, CanCollide = false, Parent = m })
	label(bl, "BLUE", nil, Color3.fromRGB(90, 150, 255), 4)
end

-- Duels ---------------------------------------------------------------------------
local function buildDuels(count)
	for i = 1, count do
		local m = Instance.new("Model")
		m.Name = "DuelArena" .. i
		m.Parent = folder
		local c = Vector3.new(-700, 0, (i - (count + 1) / 2) * 100)
		part({ Name = "Floor", Size = Vector3.new(56, 4, 56), CFrame = CFrame.new(c + Vector3.new(0, -2, 0)), Color = Color3.fromRGB(45, 40, 55), Material = Enum.Material.Slate, Parent = m })
		part({ Name = "Circle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 40, 40), CFrame = CFrame.new(c + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(180, 90, 255), Material = Enum.Material.Neon, Transparency = 0.5, Parent = m })
		for _, d in ipairs({ { 0, 29, 60, 2 }, { 0, -29, 60, 2 }, { 29, 0, 2, 60 }, { -29, 0, 2, 60 } }) do
			part({ Name = "Fence", Size = Vector3.new(d[3], 12, d[4]), CFrame = CFrame.new(c + Vector3.new(d[1], 6, d[2])), Color = Color3.fromRGB(180, 90, 255), Material = Enum.Material.ForceField, Transparency = 0.2, Parent = m })
		end
		local sign = part({ Name = "Sign", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(c + Vector3.new(0, 16, -29)), Transparency = 1, CanCollide = false, Parent = m })
		label(sign, "DUEL ARENA " .. i, nil, Color3.fromRGB(200, 140, 255), 2)
		Map.Spawns.Duel[i] = {
			facing(c + Vector3.new(-18, 3, 0), c),
			facing(c + Vector3.new(18, 3, 0), c),
		}
	end
end

local function lighting()
	Lighting.ClockTime = 16.5
	Lighting.Brightness = 2.2
	Lighting.GlobalShadows = true
	Lighting.Ambient = Color3.fromRGB(70, 70, 80)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 115, 130)
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local a = Instance.new("Atmosphere")
		a.Density = 0.3
		a.Haze = 1.2
		a.Color = Color3.fromRGB(210, 190, 170)
		a.Decay = Color3.fromRGB(110, 90, 120)
		a.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local b = Instance.new("BloomEffect")
		b.Intensity = 0.6
		b.Size = 24
		b.Threshold = 1.6
		b.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("Sky") then
		Instance.new("Sky").Parent = Lighting
	end
end

function Map.build(duelCount)
	local old = workspace:FindFirstChild("BladeClashMap")
	if old then
		old:Destroy()
	end
	local bp = workspace:FindFirstChild("Baseplate")
	if bp then
		bp:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "BladeClashMap"
	folder.Parent = workspace
	workspace.FallenPartsDestroyHeight = -150
	buildLobby()
	buildFFA()
	buildTeams()
	buildDuels(duelCount)
	lighting()
end

return Map
