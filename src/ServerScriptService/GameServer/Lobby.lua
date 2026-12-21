-- Lobby (ModuleScript under GameServer)
-- A dark floating platform with a practice mat in the middle, 4 crate stations on each side (a
-- glowing stage with the crate's swords floating behind it), and three leaderboards.
-- An invisible wall keeps everyone inside.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local SwordModel = require(ReplicatedStorage:WaitForChild("SwordModel"))
local CrateModel = require(game:GetService("ReplicatedStorage"):WaitForChild("CrateModel"))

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
	sg.CanvasSize = Vector2.new(size.X * 50, size.Y * 50)
	sg.LightInfluence = 0
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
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
		t.TextTransparency = 0.1
		t.TextStrokeTransparency = 0.6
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

-- the slab every board is drawn on (rot turns it; 0 faces +Z)
local function slab(pos, name, color, rot)
	local dark = Color3.fromRGB(20, 21, 26)
	local base = CFrame.new(pos) * CFrame.Angles(0, rot or 0, 0)
	local p = part({ Name = name, Size = Vector3.new(13, 18, 0.5), CFrame = base * CFrame.new(0, 11, 0), Color = dark, Material = Enum.Material.SmoothPlastic })
	part({ Name = "Accent", Size = Vector3.new(13, 0.25, 0.55), CFrame = base * CFrame.new(0, 20.1, 0), Color = color, Material = Enum.Material.Neon })
	part({ Name = "Leg", Size = Vector3.new(0.6, 2, 0.6), CFrame = base * CFrame.new(-4.5, 1, 0), Color = dark })
	part({ Name = "Leg", Size = Vector3.new(0.6, 2, 0.6), CFrame = base * CFrame.new(4.5, 1, 0), Color = dark })
	return p
end

local function board(pos, stat, title, color, rot)
	local p = slab(pos, stat .. "Board", color, rot)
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
	text(sg, if stat == "Donated" then "Top 10 · thank you!" else "Top 10 · all time", { Size = UDim2.new(1, -40, 0, 20), Position = UDim2.new(0, 20, 0, 62), Font = Enum.Font.BuilderSansMedium, TextColor3 = Color3.fromRGB(141, 146, 158), TextXAlignment = Enum.TextXAlignment.Left })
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
	for _, p in ipairs(handle:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	handle.Anchored = true
	handle.CanQuery = false
	SwordModel.place(handle, SwordModel.uprightCFrame(entry.center, grip, math.rad(entry.tilt or 12), entry.def))
	handle.Parent = holder
	holder.PrimaryPart = handle
	entry.model = holder
end

local function bigSword(def, center, scale, tilt)
	local entry = { def = def, center = center, scale = scale, tilt = tilt }
	table.insert(displays, entry)
	makeDisplay(entry)
end

-- rebuilds the floating swords (e.g. after changing sword designs)
function Lobby.refreshDisplays()
	for _, entry in ipairs(displays) do
		pcall(makeDisplay, entry)
	end
end

-- Crate station: a glowing stage in the crate's colour with its 5 swords floating in an arc behind
-- it (the godly in the middle, biggest). Walking onto the stage opens the crate card on screen.
local CollectionService = game:GetService("CollectionService")

local function pedestal(pos, crate)
	local col = crate.Color
	local inward = Vector3.new(if pos.X > 0 then -1 else 1, 0, 0) -- towards the middle of the lobby
	local side = Vector3.new(0, 0, if pos.X > 0 then 1 else -1)
	local flat = CFrame.Angles(0, 0, math.rad(90))
	local stage = part({ Name = crate.Id .. "Stage", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 15, 15), CFrame = CFrame.new(pos + Vector3.new(0, 0.7, 0)) * flat, Color = col:Lerp(Color3.new(0, 0, 0), 0.35), Material = Enum.Material.SmoothPlastic })
	part({ Name = "StageTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 13.6, 13.6), CFrame = CFrame.new(pos + Vector3.new(0, 1.42, 0)) * flat, Color = col:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.Glass, Transparency = 0.2 })
	part({ Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 15.3, 15.3), CFrame = CFrame.new(pos + Vector3.new(0, 1.35, 0)) * flat, Color = col, Material = Enum.Material.Neon })
	part({ Name = "BaseGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 17, 17), CFrame = CFrame.new(pos + Vector3.new(0, 0.03, 0)) * flat, Color = col, Material = Enum.Material.Neon, Transparency = 0.7 })
	stage:SetAttribute("CrateId", crate.Id)
	CollectionService:AddTag(stage, "CrateStation")
	local light = Instance.new("PointLight")
	light.Color = col
	light.Range = 18
	light.Brightness = 1.5
	light.Parent = stage

	-- the crate itself sits on the back of the stage, lock facing the middle of the lobby
	local crateModel = CrateModel.build(crate, 1.25)
	local cc = pos - inward * 3.4 + Vector3.new(0, 1.42 + 1.7, 0)
	crateModel:PivotTo(CFrame.lookAt(cc, cc + inward))
	crateModel.Parent = folder

	-- swords in an arc behind the stage: Common, Uncommon, Godly (middle), Rare, Legendary
	local order = { "Common", "Uncommon", "Godly", "Rare", "Legendary" }
	local angles = { -64, -32, 0, 32, 64 }
	local heights = { 8.8, 10.3, 12.8, 10.3, 8.8 } -- above the crate
	for i, rarity in ipairs(order) do
		local def = Config.getSword(crate.Id .. "_" .. rarity)
		local a = math.rad(angles[i])
		local back = -inward * math.cos(a) + side * math.sin(a)
		local center = pos + back * 5.2 + Vector3.new(0, heights[i], 0)
		bigSword(def, center, if rarity == "Godly" then 1.6 else 1.15, angles[i] * -0.35)
	end

	-- name above the arc
	local anchor = part({ Name = "Label", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos - inward * 5 + Vector3.new(0, 17.8, 0)), Transparency = 1, CanCollide = false })
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(12, 0, 2.4, 0)
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	bb.Parent = anchor
	local function line(t, y, h, color, font)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, h, 0)
		l.Position = UDim2.new(0, 0, y, 0)
		l.Text = t
		l.TextScaled = true
		l.Font = font
		l.TextColor3 = color
		l.TextStrokeTransparency = 0.6
		l.Parent = bb
	end
	line(crate.Name, 0, 0.6, Color3.new(1, 1, 1), Enum.Font.BuilderSansExtraBold)
	line(string.format("%d coins", crate.Price), 0.6, 0.4, Color3.fromRGB(242, 192, 78), Enum.Font.BuilderSansBold)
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
	end)

	guard("leaderboards", function()
		board(Vector3.new(-15, 0.2, -46), "Wins", "Wins", Color3.fromRGB(242, 192, 78))
		board(Vector3.new(0, 0.2, -46), "Time", "Time played", Color3.fromRGB(92, 140, 255))
		board(Vector3.new(15, 0.2, -46), "Kills", "Kills", Color3.fromRGB(226, 52, 74))
	end)

	-- donations in the front-left corner: a board of Robux amounts and the Most Donated list
	guard("donations", function()
		local donate = slab(Vector3.new(-34, 0.2, 49), "DonateBoard", Color3.fromRGB(255, 120, 200), math.pi)
		donate:SetAttribute("DonateBoard", true)
		board(Vector3.new(-19, 0.2, 49), "Donated", "Most donated", Color3.fromRGB(255, 120, 200), math.pi)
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
