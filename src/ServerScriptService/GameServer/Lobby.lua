-- Lobby (ModuleScript under GameServer)
-- A dark floating platform with a purple rim and a practice mat in the middle, 4 crate pedestals on each
-- side (a big floating sword with a swirling ring over a glowing pad), three leaderboards under
-- a glowing crown. An invisible wall keeps everyone inside.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local SwordModel = require(ReplicatedStorage:WaitForChild("SwordModel"))

local Lobby = {}

Lobby.Spawns = {}
Lobby.Boards = {}

local folder
local W, D = 120, 104 -- the lobby platform is 120 x 104 studs, with invisible walls around it
Lobby.Mat = { CFrame = CFrame.new(0, 0.4, -2), Size = Vector3.new(48, 0.2, 40) } -- practice mat

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	p.Parent = parent or folder
	return p
end

local function guard(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		warn("[Lobby] " .. name .. " failed: " .. tostring(err))
	end
end

local function studs(p)
	local t = Instance.new("Texture")
	t.Texture = "rbxassetid://6372755229" -- classic baseplate studs
	t.Face = Enum.NormalId.Top
	t.StudsPerTileU = 8
	t.StudsPerTileV = 8
	t.Color3 = Color3.new(0, 0, 0)
	t.Transparency = 0.75
	t.Parent = p
end

-- text lying flat on the ground
local function floorText(pos, size, lines)
	local p = part({ Name = "FloorText", Size = Vector3.new(size.X, 0.05, size.Y), CFrame = CFrame.new(pos), Transparency = 1, CanCollide = false })
	p.CanQuery = false
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.CanvasSize = Vector2.new(size.X * 40, size.Y * 40)
	sg.LightInfluence = 0
	sg.Parent = p
	local y = 0
	for _, l in ipairs(lines) do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, l.h)
		t.Position = UDim2.fromScale(0, y)
		t.Text = l.text
		t.Font = Enum.Font.Montserrat
		t.TextScaled = true
		t.TextColor3 = l.color
		t.TextTransparency = 0.15
		t.Parent = sg
		y += l.h
	end
	return p
end

-- Crown -------------------------------------------------------------------------------------
local function crown(pos)
	local m = Instance.new("Model")
	m.Name = "Crown"
	m:SetAttribute("Spin", 0.6)
	m:SetAttribute("Bob", true)
	m.Parent = folder
	local gold = Color3.fromRGB(255, 205, 55)
	local base = part({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, 8, 8), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color = gold, Material = Enum.Material.Neon }, m)
	m.PrimaryPart = base
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local off = Vector3.new(math.cos(a) * 3.4, 2.4, math.sin(a) * 3.4)
		part({ Name = "Point", Size = Vector3.new(1.6, 3, 1.6), CFrame = CFrame.new(pos + off) * CFrame.Angles(0, -a, math.rad(45)), Color = gold, Material = Enum.Material.Neon }, m)
		part({ Name = "Gem", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(pos + off + Vector3.new(0, 1.9, 0)), Color = Color3.fromRGB(255, 240, 170), Material = Enum.Material.Neon }, m)
	end
	local l = Instance.new("PointLight")
	l.Color = gold
	l.Range = 30
	l.Brightness = 2
	l.Parent = base
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(gold)
	pe.LightEmission = 1
	pe.Rate = 10
	pe.Lifetime = NumberRange.new(1, 2)
	pe.Speed = NumberRange.new(1, 2)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(0.5, 0)
	pe.Parent = base
end

-- Leaderboards --------------------------------------------------------------------------------
function Lobby.setBoard(stat, entries)
	local b = Lobby.Boards[stat]
	if not b then
		return
	end
	for i, row in ipairs(b.rows) do
		local e = entries[i]
		row.Text = if e then string.format('#%d  <font color="#ffffff">%s</font>  <font color="#8fb4ff">%s</font>', i, e.name, e.value) else string.format('#%d  <font color="#5a6290">---</font>', i)
	end
end

local function board(pos, stat, title, color)
	local p = part({ Name = stat .. "Board", Size = Vector3.new(14, 20, 0.6), CFrame = CFrame.new(pos + Vector3.new(0, 12, 0)), Color = Color3.fromRGB(28, 36, 78) })
	part({ Name = "Post", Size = Vector3.new(1, 2, 1), CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)), Color = Color3.fromRGB(28, 36, 78) })
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(350, 500)
	sg.LightInfluence = 0
	sg.Parent = p
	local function label(text, y, h, c, font, xa, stroke)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, -36, 0, h)
		t.Position = UDim2.new(0, 18, 0, y)
		t.Text = text
		t.TextColor3 = c
		t.Font = font
		t.TextScaled = true
		t.TextXAlignment = xa or Enum.TextXAlignment.Center
		t.TextStrokeTransparency = stroke or 1
		t.Parent = sg
		return t
	end
	label("top", 8, 36, Color3.new(1, 1, 1), Enum.Font.FredokaOne, nil, 0.4)
	label(title, 40, 62, color, Enum.Font.FredokaOne, nil, 0)
	local rows = {}
	for i = 1, 10 do
		local rankColor = if i == 1 then Color3.fromRGB(255, 205, 55) elseif i == 2 then Color3.fromRGB(210, 215, 230) elseif i == 3 then Color3.fromRGB(230, 140, 80) else Color3.fromRGB(150, 160, 200)
		rows[i] = label("", 116 + (i - 1) * 37, 28, rankColor, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		rows[i].RichText = true
	end
	Lobby.Boards[stat] = { rows = rows }
	Lobby.setBoard(stat, {})
end

-- Crate pedestals ---------------------------------------------------------------------------------
local displays = {} -- { def, center, scale, model } so they can be rebuilt once the real models load

local function makeDisplay(entry)
	if entry.model then
		entry.model:Destroy()
	end
	local holder = Instance.new("Model")
	holder.Name = "Display"
	holder:SetAttribute("Spin", 0.8)
	holder:SetAttribute("Bob", true)
	holder.Parent = folder
	local handle, grip = SwordModel.build(entry.def, entry.scale)
	handle.Anchored = true
	handle.CanQuery = false
	handle.CFrame = SwordModel.uprightCFrame(entry.center, grip, math.rad(15))
	handle.Parent = holder
	holder.PrimaryPart = handle
	entry.model = holder
end

local function bigSword(def, center, scale)
	local entry = { def = def, center = center, scale = scale }
	table.insert(displays, entry)
	makeDisplay(entry)
end

-- call after GearLoader has loaded the real sword models
function Lobby.refreshDisplays()
	for _, entry in ipairs(displays) do
		pcall(makeDisplay, entry)
	end
end

local function billboard(parent, lines, offset, size)
	local bb = Instance.new("BillboardGui")
	bb.Size = size
	bb.StudsOffset = offset
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	bb.Parent = parent
	local y = 0
	for _, l in ipairs(lines) do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, l.h)
		t.Position = UDim2.fromScale(0, y)
		t.Text = l.text
		t.Font = l.font or Enum.Font.Montserrat
		t.TextScaled = true
		t.TextColor3 = l.color
		t.TextStrokeTransparency = 0.5
		t.Parent = bb
		y += l.h
	end
	return bb
end

-- a chest: dark body with glowing trim, a lid propped open and light pouring out
local function chest(pos, color)
	local dark = Color3.fromRGB(30, 28, 44)
	local body = part({ Name = "Chest", Size = Vector3.new(5, 3, 3.6), CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0)), Color = dark, Material = Enum.Material.SmoothPlastic })
	-- glowing trim on the edges
	for _, e in ipairs({
		{ Vector3.new(5.1, 0.25, 0.25), Vector3.new(0, 1.45, 1.8) },
		{ Vector3.new(5.1, 0.25, 0.25), Vector3.new(0, 1.45, -1.8) },
		{ Vector3.new(5.1, 0.25, 0.25), Vector3.new(0, -1.45, 1.8) },
		{ Vector3.new(5.1, 0.25, 0.25), Vector3.new(0, -1.45, -1.8) },
		{ Vector3.new(0.25, 3, 0.25), Vector3.new(2.5, 0, 1.8) },
		{ Vector3.new(0.25, 3, 0.25), Vector3.new(-2.5, 0, 1.8) },
		{ Vector3.new(0.25, 3, 0.25), Vector3.new(2.5, 0, -1.8) },
		{ Vector3.new(0.25, 3, 0.25), Vector3.new(-2.5, 0, -1.8) },
		{ Vector3.new(0.25, 0.25, 3.6), Vector3.new(2.5, 1.45, 0) },
		{ Vector3.new(0.25, 0.25, 3.6), Vector3.new(-2.5, 1.45, 0) },
	}) do
		part({ Name = "Trim", Size = e[1], CFrame = body.CFrame * CFrame.new(e[2]), Color = color, Material = Enum.Material.Neon })
	end
	-- lock plate on the front
	part({ Name = "Lock", Size = Vector3.new(0.8, 1, 0.2), CFrame = body.CFrame * CFrame.new(0, 0.6, 1.85), Color = color, Material = Enum.Material.Neon })
	-- lid hinged at the back, propped open
	local hinge = body.CFrame * CFrame.new(0, 1.5, -1.8)
	part({ Name = "Lid", Size = Vector3.new(5.2, 0.5, 3.8), CFrame = hinge * CFrame.Angles(math.rad(-55), 0, 0) * CFrame.new(0, 0.25, 1.9), Color = dark, Material = Enum.Material.SmoothPlastic })
	part({ Name = "LidTrim", Size = Vector3.new(5.3, 0.2, 0.25), CFrame = hinge * CFrame.Angles(math.rad(-55), 0, 0) * CFrame.new(0, 0.25, 3.8), Color = color, Material = Enum.Material.Neon })
	-- light pouring out
	local glow = part({ Name = "Glow", Size = Vector3.new(4.4, 0.1, 3), CFrame = body.CFrame * CFrame.new(0, 1.46, 0), Color = color, Material = Enum.Material.Neon })
	local beam = part({ Name = "LightBeam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(9, 3.2, 3.2), CFrame = CFrame.new(pos + Vector3.new(0, 7.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = Enum.Material.Neon, Transparency = 0.88, CanCollide = false })
	beam.CanQuery = false
	beam.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = 14
	l.Brightness = 2
	l.Parent = glow
	return body
end

local function orbit(center, color, radius, tilt, speed)
	local m = Instance.new("Model")
	m.Name = "Orbit"
	m:SetAttribute("Spin", speed)
	m.Parent = folder
	local pivot = part({ Name = "Pivot", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CanCollide = false, CFrame = CFrame.new(center) }, m)
	pivot.CanQuery = false
	m.PrimaryPart = pivot
	local bit = part({ Name = "Bit", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CanCollide = false, CFrame = CFrame.new(center) * CFrame.Angles(tilt, 0, 0) * CFrame.new(radius, 0, 0) }, m)
	bit.CanQuery = false
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.25, 0)
	a0.Parent = bit
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.25, 0)
	a1.Parent = bit
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.9
	trail.LightEmission = 1
	trail.Color = ColorSequence.new(color)
	trail.Transparency = NumberSequence.new(0, 1)
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.Parent = bit
end

local function pedestal(pos, crate)
	local godly = Config.getSword(crate.Id .. "_Godly")
	-- round stone base with a glowing ring
	local base = part({ Name = "Base", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 9, 9), CFrame = CFrame.new(pos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(34, 32, 50), Material = Enum.Material.SmoothPlastic })
	part({ Name = "BaseRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 9.6, 9.6), CFrame = CFrame.new(pos + Vector3.new(0, 1.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = crate.Color, Material = Enum.Material.Neon, Transparency = 0.1 })
	local pad = part({ Name = crate.Id .. "Pad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 13, 13), CFrame = CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = crate.Color, Material = Enum.Material.Neon, Transparency = 0.65 })
	local top = pos + Vector3.new(0, 1.2, 0)
	local body = chest(top, crate.Color)
	-- the crate's godly sword floating above, with swirling rings
	local center = top + Vector3.new(0, 8.5, 0)
	bigSword(godly, center, 1.6)
	orbit(center + Vector3.new(0, -2.5, 0), godly.Blade, 2.6, 0, 4.5)
	orbit(center + Vector3.new(0, -3, 0), godly.Guard, 3, 0, -3.5)
	local sparkle = part({ Name = "Sparkle", Size = Vector3.new(4, 0.2, 3), CFrame = CFrame.new(top + Vector3.new(0, 3, 0)), Transparency = 1, CanCollide = false })
	sparkle.CanQuery = false
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(crate.Color, godly.Blade)
	pe.LightEmission = 1
	pe.Rate = 16
	pe.Lifetime = NumberRange.new(1, 1.8)
	pe.Speed = NumberRange.new(2, 4)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Size = NumberSequence.new(0.35, 0)
	pe.Parent = sparkle
	local _ = base

	billboard(body, {
		{ text = string.upper(crate.Name), h = 0.45, color = Color3.new(1, 1, 1) },
		{ text = "$" .. crate.Price, h = 0.33, color = Color3.fromRGB(120, 255, 130) },
		{ text = "GODLY 1.5%", h = 0.22, color = Config.Rarities.Godly.Color, font = Enum.Font.GothamBold },
	}, Vector3.new(0, 15, 0), UDim2.new(9, 0, 3.4, 0))

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = crate.Name .. "  $" .. crate.Price
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("CrateId", crate.Id)
	prompt.Parent = body
	local _2 = pad
end

function Lobby.build()
	local old = workspace:FindFirstChild("Lobby")
	if old then
		old:Destroy()
	end
	local bp = workspace:FindFirstChild("Baseplate")
	if bp then
		bp:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Lobby"
	folder.Parent = workspace

	-- spawn points first so players always have somewhere to stand
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		table.insert(Lobby.Spawns, CFrame.lookAt(Vector3.new(math.cos(a) * 6, 3.5, 40 + math.sin(a) * 4), Vector3.new(0, 3.5, 0)))
	end

	guard("platform", function()
		local floor = part({ Name = "Platform", Size = Vector3.new(W, 4, D), CFrame = CFrame.new(0, -1.8, 0), Color = Color3.fromRGB(42, 40, 58), Material = Enum.Material.SmoothPlastic })
		studs(floor)
		local purple = Color3.fromRGB(150, 70, 255)
		for _, e in ipairs({ { 0, D / 2, W + 0.6, 0.6 }, { 0, -D / 2, W + 0.6, 0.6 }, { W / 2, 0, 0.6, D + 0.6 }, { -W / 2, 0, 0.6, D + 0.6 } }) do
			part({ Name = "Rim", Size = Vector3.new(e[3], 4.1, e[4]), CFrame = CFrame.new(e[1], -1.8, e[2]), Color = purple, Material = Enum.Material.Neon })
		end
		-- invisible wall all the way around, and a ceiling
		for _, w in ipairs({ { 0, D / 2 + 0.5, W + 2, 1 }, { 0, -D / 2 - 0.5, W + 2, 1 }, { W / 2 + 0.5, 0, 1, D + 2 }, { -W / 2 - 0.5, 0, 1, D + 2 } }) do
			local wall = part({ Name = "InvisibleWall", Size = Vector3.new(w[3], 120, w[4]), CFrame = CFrame.new(w[1], 60, w[2]), Transparency = 1 })
			wall.CanQuery = false
		end
		part({ Name = "Ceiling", Size = Vector3.new(W + 2, 1, D + 2), CFrame = CFrame.new(0, 120, 0), Transparency = 1 }).CanQuery = false
	end)

	guard("practice mat", function()
		local m = Lobby.Mat
		part({ Name = "PracticeMat", Size = m.Size, CFrame = m.CFrame, Color = Color3.fromRGB(70, 28, 40), Material = Enum.Material.Fabric })
		local red = Color3.fromRGB(255, 60, 80)
		local hx, hz = m.Size.X / 2, m.Size.Z / 2
		for _, e in ipairs({ { 0, hz, m.Size.X + 0.8, 0.8 }, { 0, -hz, m.Size.X + 0.8, 0.8 }, { hx, 0, 0.8, m.Size.Z }, { -hx, 0, 0.8, m.Size.Z } }) do
			part({ Name = "MatEdge", Size = Vector3.new(e[3], 0.25, e[4]), CFrame = m.CFrame * CFrame.new(e[1], 0.03, e[2]), Color = red, Material = Enum.Material.Neon })
		end
		floorText(m.CFrame.Position + Vector3.new(0, 0.12, hz - 4), Vector2.new(24, 5), {
			{ text = "PRACTICE", h = 0.65, color = Color3.new(1, 1, 1) },
			{ text = "step on to fight while you wait", h = 0.35, color = Color3.fromRGB(255, 160, 170) },
		})
	end)

	guard("leaderboards", function()
		board(Vector3.new(-15.5, 0.2, -46), "Wins", "WINS", Color3.fromRGB(255, 200, 40))
		board(Vector3.new(0, 0.2, -46), "Time", "TIME", Color3.fromRGB(70, 130, 255))
		board(Vector3.new(15.5, 0.2, -46), "Kills", "KILLS", Color3.fromRGB(255, 60, 60))
		crown(Vector3.new(0, 29, -46))
	end)

	guard("crates", function()
		local left, right = {}, {}
		for _, c in ipairs(Config.Crates) do
			table.insert(if c.Side == "Left" then left else right, c)
		end
		for i, c in ipairs(left) do
			guard("crate " .. c.Id, function()
				pedestal(Vector3.new(-46, 0.2, 36 - (i - 1) * 24), c)
			end)
		end
		for i, c in ipairs(right) do
			guard("crate " .. c.Id, function()
				pedestal(Vector3.new(46, 0.2, 36 - (i - 1) * 24), c)
			end)
		end
	end)

	guard("spawn", function()
		local spawnPad = Instance.new("SpawnLocation")
		spawnPad.Name = "Spawn"
		spawnPad.Anchored = true
		spawnPad.Neutral = true
		spawnPad.Duration = 0
		spawnPad.Size = Vector3.new(16, 0.4, 16)
		spawnPad.CFrame = CFrame.new(0, 0.2, 40)
		spawnPad.Transparency = 1
		spawnPad.CanCollide = false
		spawnPad.Parent = folder
	end)

	guard("lighting", function()
		Lighting.ClockTime = 14
		Lighting.Brightness = 2.5
		Lighting.Ambient = Color3.fromRGB(90, 95, 120)
		Lighting.OutdoorAmbient = Color3.fromRGB(140, 145, 170)
		Lighting.GlobalShadows = true
		for _, c in ipairs(Lighting:GetChildren()) do
			if c:IsA("BloomEffect") or c:IsA("Atmosphere") or c:IsA("ColorCorrectionEffect") then
				c:Destroy()
			end
		end
		local b = Instance.new("BloomEffect")
		b.Intensity = 0.35
		b.Size = 20
		b.Threshold = 2.2
		b.Parent = Lighting
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Saturation = 0.08
		cc.Contrast = 0.05
		cc.Parent = Lighting
		if not Lighting:FindFirstChildOfClass("Sky") then
			Instance.new("Sky").Parent = Lighting
		end
	end)
end

return Lobby
