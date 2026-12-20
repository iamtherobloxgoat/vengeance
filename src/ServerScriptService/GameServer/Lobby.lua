-- Lobby (ModuleScript under GameServer)
-- A big classic studded baseplate lobby: spawn gate, 3 leaderboards under a glowing crown,
-- 4 crate pedestals on each side with a floating godly sword, lamps, trees and walls.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local SwordModel = require(ReplicatedStorage:WaitForChild("SwordModel"))

local Lobby = {}

Lobby.Spawns = {}
Lobby.Boards = {} -- [stat] = { rows = {TextLabel} }

local folder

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

local function studs(p, transparency)
	local t = Instance.new("Texture")
	t.Texture = "rbxassetid://6372755229" -- the classic baseplate studs
	t.Face = Enum.NormalId.Top
	t.StudsPerTileU = 8
	t.StudsPerTileV = 8
	t.Color3 = Color3.new(0, 0, 0)
	t.Transparency = transparency or 0.8
	t.Parent = p
end

local function billboard(parent, lines, offset, size)
	local bb = Instance.new("BillboardGui")
	bb.Size = size or UDim2.new(14, 0, 4.5, 0)
	bb.StudsOffset = offset
	bb.MaxDistance = 140
	bb.LightInfluence = 0
	bb.Parent = parent
	local y = 0
	for _, l in ipairs(lines) do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, l.h)
		t.Position = UDim2.fromScale(0, y)
		t.Text = l.text
		t.Font = l.font or Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextColor3 = l.color or Color3.new(1, 1, 1)
		t.TextStrokeTransparency = 0.3
		t.Parent = bb
		y += l.h
	end
	return bb
end

local function tree(pos)
	part({ Name = "Trunk", Size = Vector3.new(2, 10, 2), CFrame = CFrame.new(pos + Vector3.new(0, 5, 0)), Color = Color3.fromRGB(110, 75, 45), Material = Enum.Material.Wood })
	for i, s in ipairs({ 11, 8, 5 }) do
		part({ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s), CFrame = CFrame.new(pos + Vector3.new(0, 9 + i * 2.6, 0)), Color = Color3.fromRGB(50, 140 + i * 15, 60), Material = Enum.Material.Grass })
	end
end

local function lamp(pos, color)
	part({ Name = "Post", Size = Vector3.new(0.9, 14, 0.9), CFrame = CFrame.new(pos + Vector3.new(0, 7, 0)), Color = Color3.fromRGB(35, 35, 45), Material = Enum.Material.Metal })
	local bulb = part({ Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), CFrame = CFrame.new(pos + Vector3.new(0, 14.6, 0)), Color = color, Material = Enum.Material.Neon })
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = 24
	l.Brightness = 1.5
	l.Parent = bulb
end

-- Crown over the leaderboards (spun by the client) ------------------------------------------
local function crown(pos)
	local m = Instance.new("Model")
	m.Name = "Crown"
	m:SetAttribute("Spin", 0.8)
	m.Parent = folder
	local gold = Color3.fromRGB(255, 210, 60)
	local base = part({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.5, 9, 9), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color = gold, Material = Enum.Material.Neon }, m)
	m.PrimaryPart = base
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local off = Vector3.new(math.cos(a) * 3.8, 2.6, math.sin(a) * 3.8)
		part({ Name = "Spike", Size = Vector3.new(1.4, 3.2, 1.4), CFrame = CFrame.new(pos + off) * CFrame.Angles(0, -a, 0), Color = gold, Material = Enum.Material.Neon }, m)
		part({ Name = "Gem", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(pos + off + Vector3.new(0, 2.2, 0)), Color = if i % 2 == 0 then Color3.fromRGB(255, 60, 90) else Color3.fromRGB(80, 200, 255), Material = Enum.Material.Neon }, m)
	end
	local l = Instance.new("PointLight")
	l.Color = gold
	l.Range = 40
	l.Brightness = 3
	l.Parent = base
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(gold)
	pe.LightEmission = 1
	pe.Rate = 12
	pe.Lifetime = NumberRange.new(1, 2)
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(0.6, 0)
	pe.Parent = base
end

-- Leaderboards ------------------------------------------------------------------------------
local function board(pos, stat, title, color)
	local p = part({ Name = stat .. "Board", Size = Vector3.new(16, 22, 1), CFrame = CFrame.new(pos + Vector3.new(0, 13, 0)), Color = Color3.fromRGB(25, 35, 70), Material = Enum.Material.SmoothPlastic })
	part({ Name = "Frame", Size = Vector3.new(17, 23, 0.8), CFrame = CFrame.new(pos + Vector3.new(0, 13, -0.2)), Color = color, Material = Enum.Material.Neon })
	part({ Name = "Stand", Size = Vector3.new(4, 2, 4), CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)), Color = Color3.fromRGB(40, 40, 55), Material = Enum.Material.Slate })
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back -- faces the spawn (+Z)
	sg.CanvasSize = Vector2.new(400, 550)
	sg.LightInfluence = 0
	sg.Parent = p
	local function label(text, y, h, c, font, xa)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, -30, 0, h)
		t.Position = UDim2.new(0, 15, 0, y)
		t.Text = text
		t.TextColor3 = c
		t.Font = font
		t.TextScaled = true
		t.TextXAlignment = xa or Enum.TextXAlignment.Center
		t.TextStrokeTransparency = 0.5
		t.Parent = sg
		return t
	end
	label("top", 6, 40, Color3.new(1, 1, 1), Enum.Font.FredokaOne)
	label(title, 44, 64, color, Enum.Font.FredokaOne)
	local rows = {}
	for i = 1, 10 do
		rows[i] = label("#" .. i .. "  ...", 120 + (i - 1) * 42, 34, if i == 1 then Color3.fromRGB(255, 215, 60) elseif i == 2 then Color3.fromRGB(220, 220, 230) elseif i == 3 then Color3.fromRGB(220, 140, 70) else Color3.new(1, 1, 1), Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		rows[i].RichText = true
	end
	Lobby.Boards[stat] = { rows = rows, color = color }
end

function Lobby.setBoard(stat, entries)
	local b = Lobby.Boards[stat]
	if not b then
		return
	end
	for i, row in ipairs(b.rows) do
		local e = entries[i]
		row.Text = if e then string.format("#%d  %s  <font color=\"#aaccff\">%s</font>", i, e.name, e.value) else ("#" .. i .. "  ---")
	end
end

-- Crate pedestals -----------------------------------------------------------------------------
local function pedestal(pos, crate, facingRight)
	local m = Instance.new("Model")
	m.Name = crate.Id .. "Crate"
	m.Parent = folder
	part({ Name = "Base", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 13, 13), CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(45, 45, 60), Material = Enum.Material.Slate }, m)
	local pad = part({ Name = "Pad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 11, 11), CFrame = CFrame.new(pos + Vector3.new(0, 2.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = crate.Color, Material = Enum.Material.Neon, Transparency = 0.25 }, m)
	local light = Instance.new("PointLight")
	light.Color = crate.Color
	light.Range = 18
	light.Brightness = 2
	light.Parent = pad

	-- floating godly sword, spun by the client
	local display = Instance.new("Model")
	display.Name = "Display"
	display:SetAttribute("Spin", 1.2)
	display:SetAttribute("Bob", true)
	display.Parent = m
	local center = pos + Vector3.new(0, 7.5, 0)
	local handle = part({ Name = "Handle", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CanCollide = false, CFrame = CFrame.new(center) * CFrame.Angles(math.rad(-60), 0, math.rad(25)) }, display)
	SwordModel.decorate(handle, Config.getSword(crate.Id .. "_Godly"))
	for _, d in ipairs(handle:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	display.PrimaryPart = handle
	-- ring of glowing bits around the sword
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		part({ Name = "Ring", Size = Vector3.new(0.5, 0.25, 1.3), CFrame = CFrame.new(center + Vector3.new(math.cos(a) * 3.4, -1.6, math.sin(a) * 3.4)) * CFrame.Angles(0, -a, 0), Color = if i % 2 == 0 then crate.Color else Color3.new(1, 1, 1), Material = Enum.Material.Neon, CanCollide = false }, display)
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = crate.Name .. " ($" .. crate.Price .. ")"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("CrateId", crate.Id)
	prompt.Parent = pad

	billboard(pad, {
		{ text = crate.Name, h = 0.45, color = crate.Color },
		{ text = "$" .. crate.Price, h = 0.32, color = Color3.fromRGB(120, 255, 120) },
		{ text = "Godly 1.5%", h = 0.23, color = Config.Rarities.Godly.Color, font = Enum.Font.GothamBold },
	}, Vector3.new(0, 12.5, 0))
	local _ = facingRight
end

local function guard(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		warn("[Lobby] " .. name .. " failed: " .. tostring(err))
	end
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
	workspace.FallenPartsDestroyHeight = -150

	guard("section 1", function()
		local floor = part({ Name = "Floor", Size = Vector3.new(360, 4, 360), CFrame = CFrame.new(0, -2, 0), Color = Color3.fromRGB(70, 160, 70), Material = Enum.Material.Plastic })
		studs(floor)
	end)
	guard("section 2", function()
		-- paths
		local path = part({ Name = "Path", Size = Vector3.new(22, 0.2, 230), CFrame = CFrame.new(0, 0.1, 20), Color = Color3.fromRGB(140, 140, 150), Material = Enum.Material.Plastic })
		studs(path, 0.85)
		local cross = part({ Name = "CrossPath", Size = Vector3.new(200, 0.2, 18), CFrame = CFrame.new(0, 0.1, 15), Color = Color3.fromRGB(140, 140, 150), Material = Enum.Material.Plastic })
		studs(cross, 0.85)
	end)
	guard("section 3", function()
		-- centre plaza under the leaderboards
		part({ Name = "Plaza", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 70, 70), CFrame = CFrame.new(0, 0.3, -45) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(60, 60, 80), Material = Enum.Material.Slate })
		part({ Name = "PlazaGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 72, 72), CFrame = CFrame.new(0, 0.25, -45) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 200, 60), Material = Enum.Material.Neon })

		board(Vector3.new(-20, 0.8, -50), "Wins", "WINS", Color3.fromRGB(255, 200, 40))
		board(Vector3.new(0, 0.8, -50), "Time", "TIME", Color3.fromRGB(60, 120, 255))
		board(Vector3.new(20, 0.8, -50), "Kills", "KILLS", Color3.fromRGB(255, 60, 60))
		crown(Vector3.new(0, 34, -50))

	end)
	guard("section 4", function()
		-- crates: 4 on each side, cheapest nearest the spawn
		local left, right = {}, {}
		for _, c in ipairs(Config.Crates) do
			table.insert(if c.Side == "Left" then left else right, c)
		end
		for i, c in ipairs(left) do
			pedestal(Vector3.new(-62, 0, 75 - i * 26), c, false)
		end
		for i, c in ipairs(right) do
			pedestal(Vector3.new(62, 0, 75 - i * 26), c, true)
		end
		for _, side in ipairs({ -1, 1 }) do
			local sign = part({ Name = "CrateSign", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CFrame = CFrame.new(side * 62, 22, 90) })
			billboard(sign, { { text = "CRATES", h = 1, color = Color3.fromRGB(255, 220, 90) } }, Vector3.zero, UDim2.new(16, 0, 4, 0))
		end

	end)
	guard("section 5", function()
		-- spawn gate
		local spawnPad = Instance.new("SpawnLocation")
		spawnPad.Name = "Spawn"
		spawnPad.Anchored = true
		spawnPad.Neutral = true
		spawnPad.Duration = 0
		spawnPad.Size = Vector3.new(24, 1, 24)
		spawnPad.CFrame = CFrame.new(0, 0.5, 115)
		spawnPad.Color = Color3.fromRGB(60, 120, 255)
		spawnPad.Material = Enum.Material.Neon
		spawnPad.Transparency = 0.5
		spawnPad.Parent = folder
		for _, x in ipairs({ -15, 15 }) do
			part({ Name = "GatePillar", Size = Vector3.new(4, 22, 4), CFrame = CFrame.new(x, 11, 98), Color = Color3.fromRGB(40, 45, 75), Material = Enum.Material.Slate })
			part({ Name = "GateTrim", Size = Vector3.new(4.4, 1, 4.4), CFrame = CFrame.new(x, 22.5, 98), Color = Color3.fromRGB(255, 200, 60), Material = Enum.Material.Neon })
		end
		local beam = part({ Name = "GateBeam", Size = Vector3.new(36, 5, 4), CFrame = CFrame.new(0, 25, 98), Color = Color3.fromRGB(40, 45, 75), Material = Enum.Material.Slate })
		billboard(beam, { { text = Config.GameName, h = 1, color = Color3.fromRGB(255, 210, 60) } }, Vector3.new(0, 5, 0), UDim2.new(30, 0, 6, 0))
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			table.insert(Lobby.Spawns, CFrame.lookAt(Vector3.new(math.cos(a) * 7, 3.5, 115 + math.sin(a) * 7), Vector3.new(0, 3.5, 0)))
		end

	end)
	guard("section 6", function()
		-- decoration
		for _, z in ipairs({ -110, -70, 40, 140 }) do
			for _, x in ipairs({ -120, 120 }) do
				tree(Vector3.new(x, 0, z))
			end
		end
		for _, z in ipairs({ -10, 40, 80 }) do
			lamp(Vector3.new(-15, 0, z), Color3.fromRGB(255, 220, 150))
			lamp(Vector3.new(15, 0, z), Color3.fromRGB(255, 220, 150))
		end
		for _, d in ipairs({ { 0, 181, 364, 4 }, { 0, -181, 364, 4 }, { 181, 0, 4, 364 }, { -181, 0, 4, 364 } }) do
			part({ Name = "Wall", Size = Vector3.new(d[3], 6, d[4]), CFrame = CFrame.new(d[1], 3, d[2]), Color = Color3.fromRGB(45, 50, 80), Material = Enum.Material.Slate })
			part({ Name = "WallTrim", Size = Vector3.new(d[3] + 0.2, 0.6, d[4] + 0.2), CFrame = CFrame.new(d[1], 6.2, d[2]), Color = Color3.fromRGB(120, 90, 255), Material = Enum.Material.Neon })
		end
		for _, c in ipairs({ { -181, -181 }, { 181, -181 }, { -181, 181 }, { 181, 181 } }) do
			part({ Name = "Tower", Size = Vector3.new(12, 30, 12), CFrame = CFrame.new(c[1], 15, c[2]), Color = Color3.fromRGB(40, 45, 75), Material = Enum.Material.Slate })
			part({ Name = "TowerTop", Size = Vector3.new(14, 2, 14), CFrame = CFrame.new(c[1], 31, c[2]), Color = Color3.fromRGB(255, 200, 60), Material = Enum.Material.Neon })
		end


	end)
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(80, 80, 100)
	Lighting.OutdoorAmbient = Color3.fromRGB(130, 130, 160)
	Lighting.GlobalShadows = true
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local b = Instance.new("BloomEffect")
		b.Intensity = 0.7
		b.Size = 26
		b.Threshold = 1.5
		b.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("Sky") then
		Instance.new("Sky").Parent = Lighting
	end
end

return Lobby
