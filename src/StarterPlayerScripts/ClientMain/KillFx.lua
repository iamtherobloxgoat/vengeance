-- KillFx (ModuleScript under ClientMain)
-- Plays sword kill effects on this device (smooth, nothing sent back to the server).
-- Each sword has def.Kill = { body, extra, extra... } in SwordConfig:
--   body  : Cubes, Shatter, Dissolve, Launch, Explode, Freeze, Melt, Vaporise, Ascend, Sink, Shrink, Poof
--   extra : SwordStorm, Rockets, Vortex, Comic, Confetti, Fireworks, Lightning, Slash, Shockwave,
--           Petals, Pillar, Meteor, BlackHole, Snow, Embers
-- Godlies (def.Big) play bigger.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local SwordModel = require(ReplicatedStorage:WaitForChild("SwordModel"))
local Tex = require(ReplicatedStorage:WaitForChild("FxTextures"))

local KillFx = {}

local FX = Instance.new("Folder")
FX.Name = "LocalFx"
FX.Parent = workspace

local WHITE = Color3.new(1, 1, 1)

-- helpers ----------------------------------------------------------------------------------------
local function rnd(a)
	return (math.random() * 2 - 1) * a
end

local function ns(a, b)
	return NumberSequence.new(a, b or a)
end

local function nsk(list)
	local k = {}
	for _, p in ipairs(list) do
		table.insert(k, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(k)
end

local function tween(inst, t, goal, style, dir)
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	p.Parent = FX
	return p
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function groundY(pos)
	local ignore = { FX }
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then
			table.insert(ignore, pl.Character)
		end
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -30, 0), rayParams)
	return if hit then hit.Position.Y else pos.Y - 3
end

-- one-shot particle burst at a CFrame (an Attachment on Terrain holds the emitter)
local function emit(cf, count, props)
	local a = Instance.new("Attachment")
	a.CFrame = if typeof(cf) == "Vector3" then CFrame.new(cf) else cf
	a.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Rate = 0
	e.LightInfluence = 0
	e.LightEmission = 1
	e.SpreadAngle = Vector2.new(180, 180)
	e.Speed = NumberRange.new(0)
	local life = 1
	for k, v in pairs(props) do
		if k == "Lifetime" then
			life = v.Max
		end
		(e :: any)[k] = v
	end
	e.Parent = a
	e:Emit(count)
	Debris:AddItem(a, life + 0.5)
	return e, a
end

local function light(pos, color, range, brightness, t)
	local a = Instance.new("Attachment")
	a.CFrame = CFrame.new(pos)
	a.Parent = workspace.Terrain
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = a
	tween(l, t, { Brightness = 0 })
	Debris:AddItem(a, t + 0.1)
end

local function flash(pos, color, size, t)
	emit(pos, 1, { Texture = Tex.get("glow"), Color = ColorSequence.new(color), Size = nsk({ { 0, size * 0.4 }, { 0.3, size }, { 1, size * 1.2 } }), Transparency = nsk({ { 0, 0 }, { 1, 1 } }), Lifetime = NumberRange.new(t or 0.35), ZOffset = 2 })
	emit(pos, 1, { Texture = Tex.get("flare"), Color = ColorSequence.new(WHITE), Size = nsk({ { 0, size * 0.6 }, { 1, size * 0.2 } }), Transparency = nsk({ { 0, 0 }, { 1, 1 } }), Lifetime = NumberRange.new((t or 0.35) * 0.8), Rotation = NumberRange.new(0, 90), ZOffset = 3 })
	light(pos, color, size * 2.5, 4, (t or 0.35) * 1.5)
end

-- flat ring on the ground that grows outwards
local function shock(pos, color, radius, t, tex)
	emit(CFrame.new(pos), 1, {
		Texture = Tex.get(tex or "shock"),
		Color = ColorSequence.new(color),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(0, 0),
		Speed = NumberRange.new(0.01),
		Size = nsk({ { 0, 0.5 }, { 1, radius * 2 } }),
		Transparency = nsk({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(t),
	})
end

local function sparks(pos, colors, n, speed, life, gravity)
	emit(pos, n, {
		Texture = Tex.get("streak"),
		Color = ColorSequence.new(colors[1], colors[2] or colors[1]),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Speed = NumberRange.new(speed * 0.5, speed),
		Drag = 3,
		Acceleration = Vector3.new(0, -(gravity or 20), 0),
		Size = nsk({ { 0, 0.35 }, { 1, 0 } }),
		Lifetime = NumberRange.new(life * 0.6, life),
		ZOffset = 1,
	})
end

local function smoke(pos, color, n, size, rise)
	emit(pos, n, {
		Texture = Tex.get("smoke"),
		Color = ColorSequence.new(color),
		LightEmission = 0,
		Speed = NumberRange.new(1, 4),
		Drag = 2,
		Acceleration = Vector3.new(0, rise or 2, 0),
		Size = nsk({ { 0, size * 0.5 }, { 1, size * 1.4 } }),
		Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-60, 60),
		Lifetime = NumberRange.new(0.8, 1.4),
	})
end

-- small physics cube that bounces around and fades
local function chunk(pos, size, color, material, vel, life)
	local p = Instance.new("Part")
	p.Size = Vector3.new(size, size, size)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(rnd(3), rnd(3), rnd(3))
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = true
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CollisionGroup = "Default"
	p.CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.5, 0.4)
	p.Parent = FX
	p.AssemblyLinearVelocity = vel
	p.AssemblyAngularVelocity = Vector3.new(rnd(12), rnd(12), rnd(12))
	task.delay(life, function()
		if p.Parent then
			p.Anchored = true
			tween(p, 0.35, { Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 1 })
		end
	end)
	Debris:AddItem(p, life + 0.4)
	return p
end

-- confetti squares that fly out and drift down
local function confetti(pos, colors, n, spread, up)
	for _ = 1, n do
		local c = part({
			Size = Vector3.new(0.32, 0.32, 0.08),
			CFrame = CFrame.new(pos) * CFrame.Angles(rnd(3), rnd(3), rnd(3)),
			Color = colors[math.random(#colors)],
		})
		local t = 0.9 + math.random() * 0.5
		local mid = pos + Vector3.new(rnd(spread), math.random() * up, rnd(spread))
		tween(c, t * 0.35, { Position = mid, Orientation = Vector3.new(math.random(360), math.random(360), 0) })
		task.delay(t * 0.35, function()
			tween(c, t * 0.65, { Position = mid - Vector3.new(rnd(1), up * 0.4 + 1, rnd(1)), Transparency = 1, Orientation = Vector3.new(math.random(360), math.random(360), 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		end)
		Debris:AddItem(c, t + 0.05)
	end
end

-- victim body -------------------------------------------------------------------------------
local function bodyParts(char)
	local list = {}
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 1 and not d:FindFirstAncestorOfClass("Tool") then
			table.insert(list, d)
		end
	end
	return list
end

local function hideBody(char)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		elseif d:IsA("Decal") then
			d.Transparency = 1
		end
	end
end

-- anchored look-alike copies of the body (so effects can move them smoothly)
local function ghosts(char, color, material, transparency)
	local list = {}
	for _, p in ipairs(bodyParts(char)) do
		local ok, g = pcall(function()
			local c = p:Clone()
			for _, ch in ipairs(c:GetChildren()) do
				if not (ch:IsA("DataModelMesh") or (ch:IsA("Decal") and ch.Name == "face")) then
					ch:Destroy()
				end
			end
			return c
		end)
		if ok and g then
			g.Anchored = true
			g.CanCollide = false
			g.CanQuery = false
			g.CanTouch = false
			g.LocalTransparencyModifier = 0
			if color then
				g.Color = color
			end
			if material then
				g.Material = material
			end
			if transparency then
				g.Transparency = transparency
			end
			g.Parent = FX
			table.insert(list, g)
		end
	end
	return list
end

local function fadeOut(list, t, extra)
	for _, g in ipairs(list) do
		local goal = { Transparency = 1 }
		if extra then
			for k, v in pairs(extra(g)) do
				goal[k] = v
			end
		end
		tween(g, t, goal)
		Debris:AddItem(g, t + 0.05)
	end
end

local Body = {}

-- the body breaks into lots of little cubes in its own colours and the sword's colours
function Body.Cubes(char, pos, d, s)
	for _, p in ipairs(bodyParts(char)) do
		local n = math.clamp(math.floor(p.Size.Magnitude * 1.4), 2, 6)
		for _ = 1, n do
			local col = if math.random() < 0.35 then (if math.random() < 0.5 then d.Blade else d.Edge) else p.Color
			local mat = if col == p.Color then Enum.Material.SmoothPlastic else Enum.Material.Neon
			local at = p.CFrame * Vector3.new(rnd(p.Size.X / 2), rnd(p.Size.Y / 2), rnd(p.Size.Z / 2))
			local dir = (at - pos + Vector3.new(0, 1.5, 0)).Unit
			chunk(at, 0.45 + math.random() * 0.3, col, mat, dir * (18 + math.random() * 14) * s + Vector3.new(0, 14, 0), 1.6 + math.random() * 0.6)
		end
	end
	hideBody(char)
	flash(pos, d.Edge, 5 * s, 0.25)
end

function Body.Shatter(char, pos, d, s)
	for _, p in ipairs(bodyParts(char)) do
		for _ = 1, 3 do
			local sh = Instance.new("WedgePart")
			sh.Size = Vector3.new(0.15, 0.4 + math.random() * 0.6, 0.4 + math.random() * 0.6)
			sh.CFrame = p.CFrame * CFrame.new(rnd(0.4), rnd(0.6), rnd(0.3)) * CFrame.Angles(rnd(3), rnd(3), rnd(3))
			sh.Color = d.Blade
			sh.Material = Enum.Material.Glass
			sh.Transparency = 0.25
			sh.CanQuery = false
			sh.CanTouch = false
			sh.CastShadow = false
			sh.Parent = FX
			sh.AssemblyLinearVelocity = ((sh.Position - pos).Unit * 22 + Vector3.new(0, 16, 0)) * s
			sh.AssemblyAngularVelocity = Vector3.new(rnd(15), rnd(15), rnd(15))
			task.delay(1.4, function()
				if sh.Parent then
					sh.Anchored = true
					tween(sh, 0.3, { Transparency = 1 })
				end
			end)
			Debris:AddItem(sh, 1.8)
		end
	end
	hideBody(char)
	flash(pos, d.Edge, 6 * s)
	emit(pos, math.floor(24 * s), { Texture = Tex.get("shard"), Color = ColorSequence.new(d.Edge, WHITE), Speed = NumberRange.new(10, 22), Drag = 4, Size = nsk({ { 0, 0.6 }, { 1, 0 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), Lifetime = NumberRange.new(0.4, 0.8) })
end

function Body.Dissolve(char, pos, d, s)
	local list = ghosts(char, d.Edge, Enum.Material.Neon, 0.1)
	hideBody(char)
	for _, g in ipairs(list) do
		local e = Instance.new("ParticleEmitter")
		e.Texture = Tex.get("spark4")
		e.Color = ColorSequence.new(d.Edge, d.Blade)
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Rate = 40 * s
		e.Speed = NumberRange.new(0.5, 1.5)
		e.Acceleration = Vector3.new(0, 5, 0)
		e.Size = nsk({ { 0, 0.35 }, { 1, 0 } })
		e.Lifetime = NumberRange.new(0.6, 1.1)
		e.Parent = g
		task.delay(0.8, function()
			e.Enabled = false
		end)
	end
	fadeOut(list, 1.1, function(g)
		return { Size = g.Size * 0.5, CFrame = g.CFrame + Vector3.new(0, 1.2, 0) }
	end)
end

function Body.Launch(char, pos, d, s)
	local list = ghosts(char)
	hideBody(char)
	local h = 45 * s
	for _, g in ipairs(list) do
		tween(g, 0.7, { CFrame = (g.CFrame + Vector3.new(rnd(1), h, rnd(1))) * CFrame.Angles(rnd(4), rnd(4), rnd(4)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(g, 0.72)
	end
	local trail = emit(pos, 0, { Texture = Tex.get("smoke"), Color = ColorSequence.new(Color3.fromRGB(200, 200, 200)), LightEmission = 0, Size = nsk({ { 0, 1 }, { 1, 2.5 } }), Transparency = nsk({ { 0, 0.4 }, { 1, 1 } }), Lifetime = NumberRange.new(0.6, 0.9) })
	trail.Rate = 60
	trail.Enabled = true
	local a = trail.Parent :: Attachment
	tween(a, 0.7, { CFrame = CFrame.new(pos + Vector3.new(0, h, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.7, function()
		trail.Enabled = false
		local top = pos + Vector3.new(0, h, 0)
		flash(top, d.Edge, 10 * s)
		sparks(top, { d.Edge, d.Blade }, math.floor(40 * s), 40, 1.1, 15)
		confetti(top, { d.Blade, d.Edge, WHITE }, math.floor(18 * s), 10 * s, 6)
	end)
end

function Body.Explode(char, pos, d, s)
	flash(pos, d.Edge, 9 * s)
	shock(Vector3.new(pos.X, groundY(pos) + 0.2, pos.Z), d.Edge, 10 * s, 0.5)
	emit(pos, 3, { Texture = Tex.get("boom"), Color = ColorSequence.new(d.Edge, d.Blade), Size = nsk({ { 0, 3 * s }, { 1, 9 * s } }), Transparency = nsk({ { 0, 0 }, { 1, 1 } }), Rotation = NumberRange.new(0, 360), Lifetime = NumberRange.new(0.35, 0.5) })
	smoke(pos, Color3.fromRGB(70, 66, 70), math.floor(10 * s), 3 * s, 3)
	for _, p in ipairs(bodyParts(char)) do
		local c = chunk(p.Position, 0.6, p.Color, Enum.Material.SmoothPlastic, ((p.Position - pos).Unit * 30 + Vector3.new(0, 25, 0)) * s, 1.8)
		c.Size = p.Size
	end
	hideBody(char)
	sparks(pos, { d.Edge, d.Blade }, math.floor(30 * s), 45, 0.9, 25)
end

function Body.Freeze(char, pos, d, s)
	local block = part({ Size = Vector3.new(4.5, 6.5, 4.5), CFrame = CFrame.new(pos), Color = d.Blade, Material = Enum.Material.Glass, Transparency = 0.4 })
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	emit(pos, 30, { Texture = Tex.get("snowflake"), Color = ColorSequence.new(WHITE, d.Blade), Speed = NumberRange.new(2, 6), Drag = 2, Size = nsk({ { 0, 0.5 }, { 1, 0 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Lifetime = NumberRange.new(0.8, 1.2) })
	task.delay(0.9, function()
		block:Destroy()
		Body.Cubes(char, pos, { Blade = d.Blade, Edge = WHITE }, s)
	end)
end

function Body.Melt(char, pos, d, s)
	local gy = groundY(pos)
	local puddle = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 1, 1), CFrame = CFrame.new(pos.X, gy + 0.06, pos.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = d.Blade })
	tween(puddle, 0.8, { Size = Vector3.new(0.12, 7 * s, 7 * s) })
	local list = ghosts(char, d.Blade, Enum.Material.Neon, 0)
	hideBody(char)
	for _, g in ipairs(list) do
		tween(g, 0.8, { Size = Vector3.new(g.Size.X * 1.4, 0.1, g.Size.Z * 1.4), CFrame = CFrame.new(g.Position.X, gy + 0.1, g.Position.Z), Transparency = 0.4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(g, 0.85)
	end
	smoke(Vector3.new(pos.X, gy + 0.5, pos.Z), d.Edge, 12, 2, 4)
	task.delay(1.4, function()
		tween(puddle, 0.6, { Transparency = 1 })
	end)
	Debris:AddItem(puddle, 2.1)
end

function Body.Vaporise(char, pos, d, s)
	local list = ghosts(char, WHITE, Enum.Material.Neon, 0)
	hideBody(char)
	for _, g in ipairs(list) do
		tween(g, 0.12, { Color = d.Edge, Size = g.Size * 1.1 })
	end
	task.delay(0.12, function()
		fadeOut(list, 0.35, function(g)
			return { Size = g.Size * 0.2 }
		end)
	end)
	flash(pos, d.Edge, 7 * s)
	emit(pos, math.floor(40 * s), { Texture = Tex.get("glow"), Color = ColorSequence.new(Color3.fromRGB(40, 38, 44)), LightEmission = 0, Speed = NumberRange.new(1, 4), Acceleration = Vector3.new(0, 3, 0), Drag = 1, Size = nsk({ { 0, 0.4 }, { 1, 0 } }), Lifetime = NumberRange.new(1, 1.8) })
end

function Body.Ascend(char, pos, d, s)
	local list = ghosts(char, d.Edge, Enum.Material.Neon, 0.2)
	hideBody(char)
	fadeOut(list, 1.8, function(g)
		return { CFrame = g.CFrame + Vector3.new(0, 14 * s, 0) }
	end)
	emit(pos + Vector3.new(0, 6, 0), 1, { Texture = Tex.get("glow"), Color = ColorSequence.new(d.Edge), Size = nsk({ { 0, 4 }, { 0.5, 6 * s }, { 1, 2 } }), Squash = ns(-2.5), Transparency = nsk({ { 0, 0.6 }, { 0.3, 0.2 }, { 1, 1 } }), Lifetime = NumberRange.new(1.8) })
	emit(pos, math.floor(30 * s), { Texture = Tex.get("spark4"), Color = ColorSequence.new(WHITE, d.Edge), Speed = NumberRange.new(1, 3), Acceleration = Vector3.new(0, 8, 0), Size = nsk({ { 0, 0.4 }, { 1, 0 } }), Lifetime = NumberRange.new(1, 1.6) })
end

function Body.Sink(char, pos, d, s)
	local gy = groundY(pos)
	shock(Vector3.new(pos.X, gy + 0.15, pos.Z), d.Edge, 4 * s, 1.4, "rune")
	local list = ghosts(char)
	hideBody(char)
	for _, g in ipairs(list) do
		tween(g, 1, { CFrame = g.CFrame - Vector3.new(0, 7, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(g, 1)
	end
	smoke(Vector3.new(pos.X, gy + 0.3, pos.Z), d.Blade, 10, 2, 3)
end

function Body.Shrink(char, pos, d, s)
	local list = ghosts(char, d.Blade, Enum.Material.Neon, 0)
	hideBody(char)
	for _, g in ipairs(list) do
		tween(g, 0.5, { CFrame = CFrame.new(pos), Size = Vector3.new(0.05, 0.05, 0.05) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Debris:AddItem(g, 0.52)
	end
	emit(pos, 1, { Texture = Tex.get("implode"), Color = ColorSequence.new(d.Edge), Size = nsk({ { 0, 8 * s }, { 1, 0.5 } }), Transparency = nsk({ { 0, 0.4 }, { 1, 0 } }), Lifetime = NumberRange.new(0.5) })
	task.delay(0.5, function()
		flash(pos, d.Edge, 5 * s, 0.25)
		sparks(pos, { d.Edge, WHITE }, 20, 30, 0.6, 10)
	end)
end

function Body.Poof(char, pos, d, s)
	smoke(pos, Color3.fromRGB(235, 235, 240), math.floor(14 * s), 2.5, 1)
	flash(pos, WHITE, 3, 0.2)
	hideBody(char)
	local _ = d
end

-- extras -------------------------------------------------------------------------------------
local Extra = {}

-- copies of the killer's own sword burst out in a ring and stick into the ground
function Extra.SwordStorm(pos, d, s, def)
	local gy = groundY(pos)
	local n = math.floor(14 * s)
	local swords = {}
	for i = 1, n do
		local ok, handle = pcall(SwordModel.build, def, 0.75)
		if ok and handle then
			for _, x in ipairs(handle:GetDescendants()) do
				if x:IsA("ParticleEmitter") or x:IsA("Trail") or x:IsA("Light") or x:IsA("BillboardGui") then
					x:Destroy()
				elseif x:IsA("BasePart") then
					x.Anchored = true
					x.CanCollide = false
					x.CanQuery = false
				end
			end
			handle.Anchored = true
			handle.Parent = FX
			local a = (i / n) * math.pi * 2 + rnd(0.15)
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local dist = (9 + math.random() * 6) * s
			local tip = Vector3.new(pos.X, gy, pos.Z) + dir * dist
			table.insert(swords, { h = handle, dir = dir, tip = tip, start = pos + dir * 0.5 })
		end
	end
	local t0 = os.clock()
	local dur = 0.28
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min((os.clock() - t0) / dur, 1)
		local e = 1 - (1 - t) ^ 3
		for _, sw in ipairs(swords) do
			if sw.h.Parent then
				-- blade (+Z) points outwards and dips into the ground as it lands
				local p = sw.start:Lerp(sw.tip - sw.dir * 1.8 + Vector3.new(0, 1.3, 0), e)
				local aim = (sw.dir + Vector3.new(0, -0.15 - 0.55 * e, 0)).Unit
				SwordModel.place(sw.h, CFrame.lookAt(p, p - aim) * CFrame.new(0, 0, 0.6))
			end
		end
		if t >= 1 then
			conn:Disconnect()
		end
	end)
	task.delay(dur, function()
		for _, sw in ipairs(swords) do
			emit(sw.tip + Vector3.new(0, 0.2, 0), 4, { Texture = Tex.get("smoke"), Color = ColorSequence.new(Color3.fromRGB(150, 140, 130)), LightEmission = 0, Speed = NumberRange.new(1, 3), Size = nsk({ { 0, 0.4 }, { 1, 1.2 } }), Transparency = nsk({ { 0, 0.5 }, { 1, 1 } }), Lifetime = NumberRange.new(0.4, 0.7) })
		end
	end)
	task.delay(1.7, function()
		for _, sw in ipairs(swords) do
			for _, x in ipairs(sw.h:GetDescendants()) do
				if x:IsA("BasePart") and x.Transparency < 1 then
					tween(x, 0.5, { Transparency = 1 })
				end
			end
			Debris:AddItem(sw.h, 0.55)
		end
	end)
end

-- thin coloured rockets that streak out low and pop into confetti
function Extra.Rockets(pos, d, s)
	local colors = { d.Edge, d.Blade, WHITE, Color3.fromRGB(255, 220, 80) }
	for i = 1, math.floor(4 * s) do
		task.delay((i - 1) * 0.12, function()
			local col = colors[(i - 1) % #colors + 1]
			local a = math.random() * math.pi * 2
			local target = pos + Vector3.new(math.cos(a) * (10 + math.random() * 6) * s, 3 + math.random() * 7, math.sin(a) * (10 + math.random() * 6) * s)
			local line = part({ Size = Vector3.new(0.14, 0.14, 0.1), CFrame = CFrame.lookAt(pos, target), Color = col })
			local head = emit(pos, 0, { Texture = Tex.get("glow"), Color = ColorSequence.new(WHITE, col), Size = nsk({ { 0, 1.4 }, { 1, 0 } }), Lifetime = NumberRange.new(0.15, 0.25) })
			head.Rate = 120
			head.Enabled = true
			local ha = head.Parent :: Attachment
			local t0 = os.clock()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local t = math.min((os.clock() - t0) / 0.4, 1)
				local p = pos:Lerp(target, 1 - (1 - t) ^ 2)
				local len = (p - pos).Magnitude
				if len > 0.05 then
					line.Size = Vector3.new(0.14, 0.14, len)
					line.CFrame = CFrame.lookAt((pos + p) / 2, p)
				end
				ha.CFrame = CFrame.new(p)
				if t >= 1 then
					conn:Disconnect()
				end
			end)
			task.delay(0.4, function()
				head.Enabled = false
				flash(target, col, 3, 0.25)
				confetti(target, { col, WHITE, d.Edge }, 14, 4, 3)
				emit(target, 18, { Texture = Tex.get("spark4"), Color = ColorSequence.new(col, WHITE), Speed = NumberRange.new(6, 12), Drag = 4, Size = nsk({ { 0, 0.5 }, { 1, 0 } }), Lifetime = NumberRange.new(0.5, 0.9) })
				tween(line, 0.5, { Transparency = 1 })
				Debris:AddItem(line, 0.55)
			end)
		end)
	end
end

-- glowing magic rings on the ground and a spiral of orbs flying outwards
function Extra.Vortex(pos, d, s)
	local gy = groundY(pos) + 0.15
	local base = Vector3.new(pos.X, gy, pos.Z)
	emit(CFrame.new(base), 1, { Texture = Tex.get("rune"), Color = ColorSequence.new(d.Edge), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(0, 0), Speed = NumberRange.new(0.01), Size = nsk({ { 0, 2 }, { 0.2, 9 * s }, { 1, 10 * s } }), RotSpeed = NumberRange.new(120), Transparency = nsk({ { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }), Lifetime = NumberRange.new(1.5) })
	for k = 0, 2 do
		task.delay(k * 0.15, shock, base, if k % 2 == 0 then d.Edge else d.Blade, (6 + k * 3) * s, 0.8, "ringthin")
	end
	local n = math.floor(22 * s)
	for i = 1, n do
		local orb = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Position = base + Vector3.new(0, 1, 0), Color = if i % 3 == 0 then WHITE else d.Edge })
		local a0 = i / n * math.pi * 2
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = (os.clock() - t0) / 0.9
			if t >= 1 or not orb.Parent then
				conn:Disconnect()
				return
			end
			local a = a0 + t * 4
			local r = 1 + t * 11 * s
			orb.Position = base + Vector3.new(math.cos(a) * r, 1 + t * 1.5, math.sin(a) * r)
			orb.Transparency = math.max(0, t - 0.5) * 2
		end)
		Debris:AddItem(orb, 0.95)
	end
	light(base + Vector3.new(0, 2, 0), d.Edge, 16 * s, 3, 1.2)
end

-- chunky comic text pop ("BOOM!", "WOW!"...)
local WORDS = { "BOOM!", "WOW!", "POW!", "OOF!", "OK", "K.O.!", "WHAM!", "SLICED!" }
function Extra.Comic(pos, d, s, def)
	local word = (def.Comic and def.Comic[math.random(#def.Comic)]) or WORDS[math.random(#WORDS)]
	local a = Instance.new("Attachment")
	a.CFrame = CFrame.new(pos + Vector3.new(rnd(1.5), 3.5, rnd(1.5)))
	a.Parent = workspace.Terrain
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(7 * s, 3.2 * s)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	gui.MaxDistance = 220
	gui.Adornee = a
	gui.Parent = a
	local lbl = Instance.new("TextLabel")
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.Size = UDim2.fromScale(0.1, 0.1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.LuckiestGuy
	lbl.Text = word
	lbl.TextScaled = true
	lbl.TextColor3 = WHITE
	lbl.Rotation = rnd(14)
	lbl.Parent = gui
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.fromRGB(20, 14, 30)
	st.Parent = lbl
	local gr = Instance.new("UIGradient")
	gr.Color = ColorSequence.new(WHITE:Lerp(d.Edge, 0.35), d.Edge)
	gr.Rotation = 90
	gr.Parent = lbl
	tween(lbl, 0.25, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
	task.delay(0.9, function()
		tween(lbl, 0.35, { TextTransparency = 1, Position = UDim2.fromScale(0.5, 0.2) })
		tween(st, 0.35, { Transparency = 1 })
	end)
	Debris:AddItem(a, 1.3)
end

function Extra.Confetti(pos, d, s)
	confetti(pos + Vector3.new(0, 1, 0), { d.Edge, d.Blade, WHITE, Color3.fromRGB(255, 120, 200), Color3.fromRGB(255, 220, 80) }, math.floor(30 * s), 7 * s, 8)
	emit(pos, math.floor(20 * s), { Texture = Tex.get("star"), Color = ColorSequence.new(d.Edge, WHITE), Speed = NumberRange.new(5, 10), Drag = 3, Size = nsk({ { 0, 0.5 }, { 1, 0 } }), Rotation = NumberRange.new(0, 360), Lifetime = NumberRange.new(0.6, 1) })
end

function Extra.Fireworks(pos, d, s)
	local colors = { d.Edge, d.Blade, WHITE }
	for i = 1, math.floor(3 * s) do
		task.delay((i - 1) * 0.18, function()
			local col = colors[(i - 1) % #colors + 1]
			local top = pos + Vector3.new(rnd(5), 16 + math.random() * 8, rnd(5))
			local trail = emit(pos, 0, { Texture = Tex.get("spark4"), Color = ColorSequence.new(col), Size = nsk({ { 0, 0.5 }, { 1, 0 } }), Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(0.5) })
			trail.Rate = 80
			trail.Enabled = true
			local ta = trail.Parent :: Attachment
			tween(ta, 0.5, { CFrame = CFrame.new(top) })
			task.delay(0.5, function()
				trail.Enabled = false
				flash(top, col, 5, 0.3)
				emit(top, 50, { Texture = Tex.get("spark4"), Color = ColorSequence.new(col, WHITE), Speed = NumberRange.new(14, 18), Drag = 2.5, Acceleration = Vector3.new(0, -6, 0), Size = nsk({ { 0, 0.6 }, { 1, 0 } }), Lifetime = NumberRange.new(0.9, 1.3) })
			end)
		end)
	end
end

function Extra.Lightning(pos, d, s)
	local gy = groundY(pos)
	for n = 1, if s > 1 then 3 else 2 do
		task.delay((n - 1) * 0.12, function()
			local hit = Vector3.new(pos.X + rnd(2), gy, pos.Z + rnd(2))
			local top = hit + Vector3.new(rnd(8), 70, rnd(8))
			local segs = {}
			local last = top
			for i = 1, 10 do
				local nx = top:Lerp(hit, i / 10) + (if i < 10 then Vector3.new(rnd(2.5), 0, rnd(2.5)) else Vector3.zero)
				table.insert(segs, part({ Size = Vector3.new(0.35, 0.35, (nx - last).Magnitude), CFrame = CFrame.lookAt((last + nx) / 2, nx), Color = if i % 2 == 0 then WHITE else d.Edge }))
				last = nx
			end
			flash(hit + Vector3.new(0, 1, 0), d.Edge, 8 * s, 0.3)
			shock(hit + Vector3.new(0, 0.2, 0), d.Edge, 6 * s, 0.4)
			sparks(hit + Vector3.new(0, 0.5, 0), { WHITE, d.Edge }, 20, 30, 0.6, 30)
			for _, sg in ipairs(segs) do
				task.delay(0.06, function()
					sg.Transparency = 0.7
				end)
				task.delay(0.1, function()
					sg.Transparency = 0
				end)
				tween(sg, 0.35, { Transparency = 1, Size = Vector3.new(0.05, 0.05, sg.Size.Z) })
				Debris:AddItem(sg, 0.4)
			end
		end)
	end
end

function Extra.Slash(pos, d, s)
	for i, rot in ipairs({ 35, -35, 90 }) do
		if i <= (if s > 1 then 3 else 2) then
			task.delay((i - 1) * 0.08, function()
				emit(pos + Vector3.new(0, 0.5, 0), 1, { Texture = Tex.get("slash"), Color = ColorSequence.new(WHITE, d.Edge), Size = nsk({ { 0, 3 * s }, { 0.4, 8 * s }, { 1, 9 * s } }), Rotation = NumberRange.new(rot), Transparency = nsk({ { 0, 0 }, { 0.5, 0.1 }, { 1, 1 } }), Lifetime = NumberRange.new(0.35), ZOffset = 2 })
				sparks(pos, { WHITE, d.Edge }, 10, 30, 0.5, 10)
			end)
		end
	end
end

function Extra.Shockwave(pos, d, s)
	local base = Vector3.new(pos.X, groundY(pos) + 0.2, pos.Z)
	shock(base, d.Edge, 12 * s, 0.6)
	task.delay(0.12, shock, base, d.Blade, 8 * s, 0.6)
	emit(base, math.floor(20 * s), { Texture = Tex.get("smoke"), Color = ColorSequence.new(Color3.fromRGB(170, 160, 150)), LightEmission = 0, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(85, 85), Speed = NumberRange.new(10, 16), Drag = 5, Size = nsk({ { 0, 1 }, { 1, 2.5 } }), Transparency = nsk({ { 0, 0.5 }, { 1, 1 } }), Lifetime = NumberRange.new(0.6, 0.9) })
end

function Extra.Petals(pos, d, s)
	emit(pos, math.floor(40 * s), { Texture = Tex.get("petal"), Color = ColorSequence.new(d.Edge, d.Blade), LightEmission = 0.3, Speed = NumberRange.new(6, 12), Drag = 2.5, Acceleration = Vector3.new(0, -2, 0), Size = nsk({ { 0, 0.5 }, { 1, 0.3 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Transparency = nsk({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }), Lifetime = NumberRange.new(1.4, 2) })
end

function Extra.Pillar(pos, d, s)
	local gy = groundY(pos)
	local col = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.4 * s, 2.4 * s), CFrame = CFrame.new(pos.X, gy, pos.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = d.Edge, Transparency = 0.2 })
	tween(col, 0.25, { Size = Vector3.new(60, 2.4 * s, 2.4 * s), CFrame = CFrame.new(pos.X, gy + 30, pos.Z) * CFrame.Angles(0, 0, math.rad(90)) })
	task.delay(0.35, function()
		tween(col, 0.5, { Size = Vector3.new(60, 0.1, 0.1), Transparency = 1 })
	end)
	Debris:AddItem(col, 0.9)
	shock(Vector3.new(pos.X, gy + 0.2, pos.Z), d.Edge, 7 * s, 0.6)
	emit(Vector3.new(pos.X, gy + 1, pos.Z), math.floor(30 * s), { Texture = Tex.get("spark4"), Color = ColorSequence.new(WHITE, d.Edge), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(12, 12), Speed = NumberRange.new(15, 30), Size = nsk({ { 0, 0.6 }, { 1, 0 } }), Lifetime = NumberRange.new(0.6, 1) })
end

function Extra.Meteor(pos, d, s)
	local gy = groundY(pos)
	local hit = Vector3.new(pos.X, gy + 1, pos.Z)
	local from = hit + Vector3.new(25, 55, 15)
	local rock = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.5, 2.5, 2.5) * s, Position = from, Color = Color3.fromRGB(70, 55, 50), Material = Enum.Material.Slate })
	local fire = Instance.new("ParticleEmitter")
	fire.Texture = Tex.get("fire")
	fire.Color = ColorSequence.new(d.Edge, d.Blade)
	fire.LightEmission = 1
	fire.Rate = 80
	fire.Size = nsk({ { 0, 2.5 * s }, { 1, 0 } })
	fire.Lifetime = NumberRange.new(0.3, 0.5)
	fire.Speed = NumberRange.new(0)
	fire.Parent = rock
	tween(rock, 0.45, { Position = hit }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.45, function()
		rock:Destroy()
		flash(hit, d.Edge, 12 * s, 0.4)
		shock(hit - Vector3.new(0, 0.8, 0), d.Edge, 14 * s, 0.6)
		smoke(hit, Color3.fromRGB(60, 55, 55), math.floor(14 * s), 3 * s, 3)
		for _ = 1, math.floor(12 * s) do
			chunk(hit, 0.5 + math.random() * 0.6, Color3.fromRGB(80, 65, 58), Enum.Material.Slate, Vector3.new(rnd(30), 20 + math.random() * 15, rnd(30)), 1.6)
		end
	end)
end

function Extra.BlackHole(pos, d, s)
	local c = pos + Vector3.new(0, 1.5, 0)
	local hole = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), Position = c, Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
	tween(hole, 0.3, { Size = Vector3.new(5, 5, 5) * s })
	local holder = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(14, 14, 14) * s, Position = c, Transparency = 1 })
	local pull = Instance.new("ParticleEmitter")
	pull.Texture = Tex.get("streak")
	pull.Color = ColorSequence.new(d.Edge, WHITE)
	pull.LightEmission = 1
	pull.Shape = Enum.ParticleEmitterShape.Sphere
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	pull.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pull.Orientation = Enum.ParticleOrientation.VelocityParallel
	pull.Speed = NumberRange.new(14, 18)
	pull.Rate = 80 * s
	pull.Size = nsk({ { 0, 0.5 }, { 1, 0 } })
	pull.Lifetime = NumberRange.new(0.35, 0.45)
	pull.Parent = holder
	emit(c, 1, { Texture = Tex.get("glow"), Color = ColorSequence.new(d.Edge), Size = ns(8 * s), Transparency = nsk({ { 0, 0.4 }, { 1, 1 } }), Lifetime = NumberRange.new(1.2) })
	task.delay(1.1, function()
		pull.Enabled = false
		tween(hole, 0.2, { Size = Vector3.new(0.1, 0.1, 0.1) })
		task.delay(0.2, function()
			flash(c, d.Edge, 8 * s)
			sparks(c, { d.Edge, WHITE }, 30, 40, 0.7, 5)
		end)
	end)
	Debris:AddItem(hole, 1.4)
	Debris:AddItem(holder, 1.6)
end

function Extra.Snow(pos, d, s)
	emit(pos + Vector3.new(0, 1, 0), math.floor(40 * s), { Texture = Tex.get("snowflake"), Color = ColorSequence.new(WHITE, d.Blade), Speed = NumberRange.new(6, 14), Drag = 3, Acceleration = Vector3.new(0, -3, 0), Size = nsk({ { 0, 0.6 }, { 1, 0.2 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Lifetime = NumberRange.new(1, 1.6) })
end

function Extra.Embers(pos, d, s)
	emit(pos, math.floor(50 * s), { Texture = Tex.get("embers"), Color = ColorSequence.new(d.Edge, d.Blade), Speed = NumberRange.new(4, 10), Drag = 2, Acceleration = Vector3.new(0, 8, 0), Size = nsk({ { 0, 0.4 }, { 1, 0 } }), Lifetime = NumberRange.new(0.8, 1.4) })
	smoke(pos, Color3.fromRGB(50, 40, 40), 8, 2, 4)
end

-- quick zoom kick for the player who got the kill
local function killerKick()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local fov = cam.FieldOfView
	tween(cam, 0.06, { FieldOfView = fov - 4 })
	task.delay(0.07, function()
		tween(cam, 0.25, { FieldOfView = fov })
	end)
end

function KillFx.play(swordId, character, pos, killerId)
	local def = Config.getSword(swordId or "Classic")
	if not def then
		return
	end
	local kill = def.Kill or { "Poof" }
	local d = { Blade = def.Blade, Edge = def.Edge or def.Blade, Guard = def.Guard or def.Blade }
	local s = if def.Big then 1.5 else 1
	if killerId == Players.LocalPlayer.UserId then
		killerKick()
	end
	if character and character.Parent then
		task.spawn(function()
			local ok, err = pcall(Body[kill[1]] or Body.Poof, character, pos, d, s)
			if not ok then
				warn("[KillFx] " .. tostring(err))
				pcall(hideBody, character)
			end
		end)
	end
	for i = 2, #kill do
		local f = Extra[kill[i]]
		if f then
			task.spawn(function()
				local ok, err = pcall(f, pos, d, s, def)
				if not ok then
					warn("[KillFx] " .. kill[i] .. ": " .. tostring(err))
				end
			end)
		end
	end
end

function KillFx.init(remote)
	remote.OnClientEvent:Connect(KillFx.play)
end

KillFx.Bodies = Body
KillFx.Extras = Extra

return KillFx
