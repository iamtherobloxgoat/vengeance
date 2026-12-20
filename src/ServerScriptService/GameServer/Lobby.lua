-- Lobby (ModuleScript under GameServer)
-- A dark floating platform with a practice mat in the middle, 4 crate chests on each side (the
-- crate's best sword turning above), and three leaderboards. An invisible wall keeps everyone inside.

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
		t.Font = Enum.Font.BuilderSansExtraBold
		t.TextScaled = true
		t.TextColor3 = l.color
		t.TextTransparency = 0.15
		t.Parent = sg
		y += l.h
	end
	return p
end

-- Leaderboards --------------------------------------------------------------------------------
-- A dark board: title, then 10 rows (rank, headshot, name, value). Top 3 ranks are gold/silver/bronze.
local RANK = { Color3.fromRGB(242, 192, 78), Color3.fromRGB(200, 205, 215), Color3.fromRGB(214, 140, 90) }

function Lobby.setBoard(stat, entries)
	local b = Lobby.Boards[stat]
	if not b then
		return
	end
	for i, row in ipairs(b.rows) do
		local e = entries[i]
		row.name.Text = if e then e.name else "—"
		row.name.TextTransparency = if e then 0 else 0.6
		row.value.Text = if e then e.value else ""
		row.face.Image = if e and e.id then ("rbxthumb://type=AvatarHeadShot&id=" .. e.id .. "&w=48&h=48") else ""
		row.face.BackgroundTransparency = if e then 0 else 0.6
	end
end

local function board(pos, stat, title, color)
	local slab = Color3.fromRGB(20, 21, 26)
	local p = part({ Name = stat .. "Board", Size = Vector3.new(13, 18, 0.5), CFrame = CFrame.new(pos + Vector3.new(0, 11, 0)), Color = slab, Material = Enum.Material.SmoothPlastic })
	part({ Name = "Accent", Size = Vector3.new(13, 0.25, 0.55), CFrame = CFrame.new(pos + Vector3.new(0, 20.1, 0)), Color = color, Material = Enum.Material.Neon })
	part({ Name = "Leg", Size = Vector3.new(0.6, 2, 0.6), CFrame = CFrame.new(pos + Vector3.new(-4.5, 1, 0)), Color = slab })
	part({ Name = "Leg", Size = Vector3.new(0.6, 2, 0.6), CFrame = CFrame.new(pos + Vector3.new(4.5, 1, 0)), Color = slab })
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(390, 540)
	sg.LightInfluence = 0
	sg.Parent = p
	local function text(parent, t, props)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Text = t
		l.TextScaled = true
		l.Font = Enum.Font.BuilderSansBold
		l.TextColor3 = Color3.fromRGB(238, 239, 242)
		for k, v in pairs(props) do
			(l :: any)[k] = v
		end
		l.Parent = parent
		return l
	end
	text(sg, title, { Size = UDim2.new(1, -40, 0, 44), Position = UDim2.new(0, 20, 0, 18), Font = Enum.Font.BuilderSansExtraBold, TextXAlignment = Enum.TextXAlignment.Left })
	text(sg, "Top 10 · all time", { Size = UDim2.new(1, -40, 0, 20), Position = UDim2.new(0, 20, 0, 62), Font = Enum.Font.BuilderSansMedium, TextColor3 = Color3.fromRGB(141, 146, 158), TextXAlignment = Enum.TextXAlignment.Left })
	local rows = {}
	for i = 1, 10 do
		local r = Instance.new("Frame")
		r.BorderSizePixel = 0
		r.BackgroundColor3 = Color3.new(1, 1, 1)
		r.BackgroundTransparency = if i % 2 == 1 then 0.965 else 1
		r.Size = UDim2.new(1, -24, 0, 42)
		r.Position = UDim2.new(0, 12, 0, 96 + (i - 1) * 43)
		r.Parent = sg
		local rc = Instance.new("UICorner")
		rc.CornerRadius = UDim.new(0, 8)
		rc.Parent = r
		text(r, tostring(i), { Size = UDim2.new(0, 30, 0, 22), Position = UDim2.new(0, 6, 0.5, -11), Font = Enum.Font.BuilderSansExtraBold, TextColor3 = RANK[i] or Color3.fromRGB(141, 146, 158) })
		local face = Instance.new("ImageLabel")
		face.BorderSizePixel = 0
		face.BackgroundColor3 = Color3.fromRGB(40, 43, 51)
		face.Size = UDim2.new(0, 30, 0, 30)
		face.Position = UDim2.new(0, 42, 0.5, -15)
		face.Parent = r
		local fc = Instance.new("UICorner")
		fc.CornerRadius = UDim.new(1, 0)
		fc.Parent = face
		local name = text(r, "", { Size = UDim2.new(1, -190, 0, 20), Position = UDim2.new(0, 82, 0.5, -10), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
		local value = text(r, "", { Size = UDim2.new(0, 96, 0, 20), Position = UDim2.new(1, -106, 0.5, -10), TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.BuilderSansExtraBold, TextColor3 = color })
		rows[i] = { name = name, value = value, face = face }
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
	holder:SetAttribute("Spin", 0.45)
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

-- a small floating card: crate name and price
local function crateCard(parent, crate)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(7, 0, 1.9, 0)
	bb.StudsOffset = Vector3.new(0, 4.2, 0)
	bb.MaxDistance = 80
	bb.LightInfluence = 0
	bb.Parent = parent
	local card = Instance.new("Frame")
	card.BorderSizePixel = 0
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Color3.fromRGB(17, 18, 22)
	card.BackgroundTransparency = 0.15
	card.Parent = bb
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0.18, 0)
	cc.Parent = card
	local bar = Instance.new("Frame")
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = crate.Color
	bar.Size = UDim2.new(0.035, 0, 0.6, 0)
	bar.Position = UDim2.new(0.05, 0, 0.2, 0)
	bar.Parent = card
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(1, 0)
	bc.Parent = bar
	local function line(t, y, h, color, font)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(0.8, 0, h, 0)
		l.Position = UDim2.new(0.13, 0, y, 0)
		l.Text = t
		l.TextScaled = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Font = font
		l.TextColor3 = color
		l.Parent = card
	end
	line(crate.Name, 0.14, 0.42, Color3.fromRGB(238, 239, 242), Enum.Font.BuilderSansExtraBold)
	line(string.format("%d coins", crate.Price), 0.56, 0.3, Color3.fromRGB(242, 192, 78), Enum.Font.BuilderSansBold)
	return bb
end

-- a wooden chest with iron bands, a rounded lid and a gem lock in the crate's colour
local function chest(pos, color)
	local wood = Color3.fromRGB(110, 72, 42)
	local iron = Color3.fromRGB(58, 60, 66)
	local body = part({ Name = "Chest", Size = Vector3.new(5, 2.8, 3.4), CFrame = CFrame.new(pos + Vector3.new(0, 1.4, 0)), Color = wood, Material = Enum.Material.WoodPlanks })
	local lid = part({ Name = "Lid", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, 3.4, 3.4), CFrame = body.CFrame * CFrame.new(0, 1.4, 0), Color = wood, Material = Enum.Material.WoodPlanks })
	local _ = lid
	for _, x in ipairs({ -1.9, 1.9 }) do
		part({ Name = "Band", Size = Vector3.new(0.4, 2.9, 3.5), CFrame = body.CFrame * CFrame.new(x, 0, 0), Color = iron, Material = Enum.Material.Metal })
		part({ Name = "LidBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 3.55, 3.55), CFrame = body.CFrame * CFrame.new(x, 1.4, 0), Color = iron, Material = Enum.Material.Metal })
	end
	part({ Name = "Rim", Size = Vector3.new(5.05, 0.3, 3.5), CFrame = body.CFrame * CFrame.new(0, 1.35, 0), Color = iron, Material = Enum.Material.Metal })
	part({ Name = "LockPlate", Size = Vector3.new(1, 1.2, 0.2), CFrame = body.CFrame * CFrame.new(0, 0.9, 1.75), Color = iron, Material = Enum.Material.Metal })
	local gem = part({ Name = "Gem", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = body.CFrame * CFrame.new(0, 0.95, 1.86), Color = color, Material = Enum.Material.Neon })
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = 8
	l.Brightness = 1
	l.Parent = gem
	return body
end

local function pedestal(pos, crate)
	local godly = Config.getSword(crate.Id .. "_Godly")
	local stone = Color3.fromRGB(46, 48, 56)
	part({ Name = "Plinth", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 8.5, 8.5), CFrame = CFrame.new(pos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = stone, Material = Enum.Material.Slate })
	part({ Name = "PlinthTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 7.6, 7.6), CFrame = CFrame.new(pos + Vector3.new(0, 1.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(60, 63, 72), Material = Enum.Material.Slate })
	part({ Name = "Inlay", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 8.6, 8.6), CFrame = CFrame.new(pos + Vector3.new(0, 0.85, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = crate.Color, Material = Enum.Material.Neon, Transparency = 0.2 })
	local top = pos + Vector3.new(0, 1.15, 0)
	local body = chest(top, crate.Color)
	-- the crate's best sword, slowly turning above the chest
	bigSword(godly, top + Vector3.new(0, 9, 0), 1.4)
	crateCard(body, crate)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = crate.Name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("CrateId", crate.Id)
	prompt.Parent = body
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
		board(Vector3.new(-15, 0.2, -46), "Wins", "Wins", Color3.fromRGB(242, 192, 78))
		board(Vector3.new(0, 0.2, -46), "Time", "Time played", Color3.fromRGB(92, 140, 255))
		board(Vector3.new(15, 0.2, -46), "Kills", "Kills", Color3.fromRGB(226, 52, 74))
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
