-- KillFx (ModuleScript under ClientMain)
-- Plays sword kill effects on this device (smooth, nothing sent back to the server).
-- Every sword has its own kill: def.Kill = { "RecipeName" } in SwordConfig (see RECIPES at the
-- bottom). Godlies summon something (an angel archer, a giant sword, a demon hand...), legendaries
-- get their own kind of explosion. Effects and debris linger for a few seconds.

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
		local t = 2 + math.random() * 0.8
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

-- more helpers -------------------------------------------------------------------------------
local player = Players.LocalPlayer

-- camera shake for anyone nearby
local function shake(pos, power, dur)
	local cam = workspace.CurrentCamera
	if not cam or Players.LocalPlayer:GetAttribute("Set_Shake") == false then
		return
	end
	local dist = (cam.CFrame.Position - pos).Magnitude
	local k = math.clamp(1 - dist / 120, 0, 1) * power
	if k <= 0.02 then
		return
	end
	local t0 = os.clock()
	local name = "VengeanceShake" .. tostring(math.random(1, 1e6))
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local t = (os.clock() - t0) / dur
		if t >= 1 then
			RunService:UnbindFromRenderStep(name)
			return
		end
		local a = k * (1 - t) * 0.6
		cam.CFrame = cam.CFrame * CFrame.Angles(rnd(a) * 0.05, rnd(a) * 0.05, 0) + Vector3.new(rnd(a), rnd(a), rnd(a)) * 0.35
	end)
end

-- dark burn mark left on the ground
local function scorch(base, radius, color, life)
	local m = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, radius * 2, radius * 2), CFrame = CFrame.new(base + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(25, 22, 24), Material = Enum.Material.SmoothPlastic, Transparency = 0.25 })
	local rim = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, radius * 1.3, radius * 1.3), CFrame = m.CFrame * CFrame.new(0.01, 0, 0), Color = color, Transparency = 0.35 })
	tween(rim, life * 0.6, { Transparency = 1 })
	task.delay(life, function()
		tween(m, 0.8, { Transparency = 1 })
	end)
	Debris:AddItem(m, life + 0.9)
	Debris:AddItem(rim, life)
end

-- smoke that hangs around after big hits
local function lingerSmoke(pos, color, size, dur)
	local e = emit(pos, 0, { Texture = Tex.get("smoke"), Color = ColorSequence.new(color), LightEmission = 0, Speed = NumberRange.new(0.5, 2), Acceleration = Vector3.new(0, 1.5, 0), Size = nsk({ { 0, size }, { 1, size * 2 } }), Transparency = nsk({ { 0, 0.5 }, { 1, 1 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30), Lifetime = NumberRange.new(2, 3) })
	e.Shape = Enum.ParticleEmitterShape.Disc
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = 10
	e.Enabled = true
	task.delay(dur, function()
		e.Enabled = false
	end)
	Debris:AddItem(e.Parent :: Instance, dur + 3.2)
end

local function ground(pos)
	return Vector3.new(pos.X, groundY(pos), pos.Z)
end

-- a big explosion: double flash, three rings, fireball, sparks, debris, smoke, burn mark, shake
local function bigBoom(pos, c1, c2, s)
	local base = ground(pos)
	flash(pos, c1, 14 * s, 0.45)
	task.delay(0.08, flash, pos, WHITE, 8 * s, 0.3)
	for k = 0, 2 do
		task.delay(k * 0.1, shock, base + Vector3.new(0, 0.2, 0), if k == 1 then c2 else c1, (10 + k * 6) * s, 0.7 + k * 0.15)
	end
	emit(pos, 5, { Texture = Tex.get("boom"), Color = ColorSequence.new(WHITE:Lerp(c1, 0.3), c2), Size = nsk({ { 0, 4 * s }, { 1, 14 * s } }), Transparency = nsk({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), Speed = NumberRange.new(2, 6), Lifetime = NumberRange.new(0.6, 0.9) })
	emit(pos, math.floor(30 * s), { Texture = Tex.get("fire"), Color = ColorSequence.new(c1, c2), Speed = NumberRange.new(10, 22), Drag = 4, Acceleration = Vector3.new(0, 6, 0), Size = nsk({ { 0, 3 * s }, { 1, 0 } }), Lifetime = NumberRange.new(0.6, 1.1) })
	sparks(pos, { WHITE, c1 }, math.floor(40 * s), 60, 1.4, 30)
	for _ = 1, math.floor(10 * s) do
		chunk(base + Vector3.new(rnd(2), 1, rnd(2)), 0.4 + math.random() * 0.6, if math.random() < 0.5 then c1 else Color3.fromRGB(60, 56, 54), if math.random() < 0.5 then Enum.Material.Neon else Enum.Material.Slate, Vector3.new(rnd(35), 25 + math.random() * 25, rnd(35)), 3)
	end
	smoke(pos, Color3.fromRGB(60, 56, 58), math.floor(14 * s), 4 * s, 3)
	lingerSmoke(base + Vector3.new(0, 1, 0), Color3.fromRGB(70, 66, 68), 3 * s, 2.5)
	scorch(base, 6 * s, c1, 4.5)
	shake(pos, 1.2 * s, 0.6)
end

-- a column of light from the sky
local function skyBeam(pos, color, width, dur, height)
	local base = ground(pos)
	height = height or 160
	local b = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, 0.2, 0.2), CFrame = CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 0.05 })
	local core = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, 0.1, 0.1), CFrame = b.CFrame, Color = WHITE })
	tween(b, 0.12, { Size = Vector3.new(height, width, width) })
	tween(core, 0.12, { Size = Vector3.new(height, width * 0.45, width * 0.45) })
	local e = emit(CFrame.new(base + Vector3.new(0, 1, 0)), 0, { Texture = Tex.get("spark4"), Color = ColorSequence.new(WHITE, color), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(70, 70), Speed = NumberRange.new(10, 25), Drag = 2, Size = nsk({ { 0, 0.7 }, { 1, 0 } }), Lifetime = NumberRange.new(0.5, 1) })
	e.Rate = 120
	e.Enabled = true
	light(base + Vector3.new(0, 3, 0), color, 40, 6, dur + 0.6)
	task.delay(dur, function()
		e.Enabled = false
		tween(b, 0.35, { Size = Vector3.new(height, 0.05, 0.05), Transparency = 1 })
		tween(core, 0.3, { Size = Vector3.new(height, 0.02, 0.02), Transparency = 1 })
	end)
	Debris:AddItem(b, dur + 0.4)
	Debris:AddItem(core, dur + 0.4)
	Debris:AddItem(e.Parent :: Instance, dur + 1.2)
end

-- a set of parts moved together: each part keeps an offset from a root CFrame
local function newRig()
	local rig = { parts = {} }
	function rig.add(p, offset)
		table.insert(rig.parts, { p = p, o = offset })
		return p
	end
	function rig.set(cf)
		for _, e in ipairs(rig.parts) do
			if e.p.Parent then
				e.p.CFrame = cf * e.o
			end
		end
	end
	function rig.alpha(a)
		for _, e in ipairs(rig.parts) do
			if e.p.Parent then
				e.p.Transparency = 1 - (1 - (e.base or e.p.Transparency)) * a
			end
		end
	end
	function rig.fade(t)
		for _, e in ipairs(rig.parts) do
			if e.p.Parent then
				tween(e.p, t, { Transparency = 1 })
				Debris:AddItem(e.p, t + 0.05)
			end
		end
	end
	return rig
end

-- runs fn(t) every frame for `dur` seconds (t goes 0 -> 1), then calls done
local function animate(dur, fn, done)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min((os.clock() - t0) / dur, 1)
		local ok = pcall(fn, t)
		if t >= 1 or not ok then
			conn:Disconnect()
			if done then
				task.spawn(done)
			end
		end
	end)
end

local function strip(handle)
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
	return handle
end

local function fadeModel(handle, t)
	for _, x in ipairs(handle:GetDescendants()) do
		if x:IsA("BasePart") and x.Transparency < 1 then
			tween(x, t, { Transparency = 1 })
		end
	end
	Debris:AddItem(handle, t + 0.05)
end

-- victim body effects ------------------------------------------------------------------------
local Body = {}

function Body.Cubes(char, pos, d, s)
	for _, p in ipairs(bodyParts(char)) do
		local n = math.clamp(math.floor(p.Size.Magnitude * 1.4), 2, 6)
		for _ = 1, n do
			local col = if math.random() < 0.35 then (if math.random() < 0.5 then d.Blade else d.Edge) else p.Color
			local mat = if col == p.Color then Enum.Material.SmoothPlastic else Enum.Material.Neon
			local at = p.CFrame * Vector3.new(rnd(p.Size.X / 2), rnd(p.Size.Y / 2), rnd(p.Size.Z / 2))
			local dir = (at - pos + Vector3.new(0, 1.5, 0)).Unit
			chunk(at, 0.45 + math.random() * 0.3, col, mat, dir * (18 + math.random() * 14) * s + Vector3.new(0, 14, 0), 3 + math.random())
		end
	end
	hideBody(char)
end

function Body.Shatter(char, pos, d, s, mat)
	for _, p in ipairs(bodyParts(char)) do
		for _ = 1, 3 do
			local sh = Instance.new("WedgePart")
			sh.Size = Vector3.new(0.15, 0.4 + math.random() * 0.6, 0.4 + math.random() * 0.6)
			sh.CFrame = p.CFrame * CFrame.new(rnd(0.4), rnd(0.6), rnd(0.3)) * CFrame.Angles(rnd(3), rnd(3), rnd(3))
			sh.Color = d.Blade
			sh.Material = mat or Enum.Material.Glass
			sh.Transparency = 0.2
			sh.CanQuery = false
			sh.CanTouch = false
			sh.CastShadow = false
			sh.Parent = FX
			sh.AssemblyLinearVelocity = ((sh.Position - pos).Unit * 22 + Vector3.new(0, 16, 0)) * s
			sh.AssemblyAngularVelocity = Vector3.new(rnd(15), rnd(15), rnd(15))
			task.delay(3, function()
				if sh.Parent then
					sh.Anchored = true
					tween(sh, 0.5, { Transparency = 1 })
				end
			end)
			Debris:AddItem(sh, 3.6)
		end
	end
	hideBody(char)
	emit(pos, math.floor(24 * s), { Texture = Tex.get("shard"), Color = ColorSequence.new(d.Edge, WHITE), Speed = NumberRange.new(10, 22), Drag = 4, Size = nsk({ { 0, 0.6 }, { 1, 0 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), Lifetime = NumberRange.new(0.6, 1.2) })
end

function Body.Dissolve(char, pos, d, s, tex)
	local list = ghosts(char, d.Edge, Enum.Material.Neon, 0.1)
	hideBody(char)
	for _, g in ipairs(list) do
		local e = Instance.new("ParticleEmitter")
		e.Texture = Tex.get(tex or "spark4")
		e.Color = ColorSequence.new(d.Edge, d.Blade)
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Rate = 30 * s
		e.Speed = NumberRange.new(0.5, 1.5)
		e.Acceleration = Vector3.new(0, 4, 0)
		e.Size = nsk({ { 0, 0.4 }, { 1, 0 } })
		e.Rotation = NumberRange.new(0, 360)
		e.Lifetime = NumberRange.new(0.9, 1.6)
		e.Parent = g
		task.delay(1.8, function()
			e.Enabled = false
		end)
	end
	fadeOut(list, 2.2, function(g)
		return { Size = g.Size * 0.4, CFrame = g.CFrame + Vector3.new(0, 2, 0) }
	end)
	task.delay(2.2, function()
		for _, g in ipairs(list) do
			g.Parent = nil
		end
	end)
end

function Body.Ghosts(char, color, material)
	local list = ghosts(char, color, material)
	hideBody(char)
	return list
end

-- recipes: one unique kill per sword ---------------------------------------------------------
local R = {}

-- COMMON / UNCOMMON / RARE ----------------------------------------------------------------------

R.BlockBreak = function(char, pos, d, s)
	Body.Cubes(char, pos, d, s)
	smoke(pos, Color3.fromRGB(200, 195, 190), 10, 2, 1)
	flash(pos, WHITE, 4, 0.2)
end

R.EmberFade = function(char, pos, d, s)
	Body.Dissolve(char, pos, d, s, "embers")
	emit(pos, 40, { Texture = Tex.get("embers"), Color = ColorSequence.new(d.Edge, Color3.fromRGB(255, 80, 30)), Speed = NumberRange.new(2, 6), Drag = 1, Acceleration = Vector3.new(0, 6, 0), Size = nsk({ { 0, 0.4 }, { 1, 0 } }), Lifetime = NumberRange.new(1.5, 2.5) })
	scorch(ground(pos), 2.5, d.Edge, 3.5)
end

R.ThunderShatter = function(char, pos, d, s)
	local base = ground(pos)
	local top = base + Vector3.new(rnd(6), 70, rnd(6))
	local last = top
	for i = 1, 10 do
		local nx = top:Lerp(base, i / 10) + (if i < 10 then Vector3.new(rnd(2.5), 0, rnd(2.5)) else Vector3.zero)
		local sg = part({ Size = Vector3.new(0.4, 0.4, (nx - last).Magnitude), CFrame = CFrame.lookAt((last + nx) / 2, nx), Color = if i % 2 == 0 then WHITE else d.Edge })
		tween(sg, 0.6, { Transparency = 1 })
		Debris:AddItem(sg, 0.65)
		last = nx
	end
	flash(pos, d.Edge, 9, 0.35)
	Body.Shatter(char, pos, d, s)
	shock(base + Vector3.new(0, 0.2, 0), d.Edge, 8, 0.6)
	scorch(base, 3, d.Edge, 4)
	shake(pos, 0.6, 0.3)
end

R.Wilt = function(char, pos, d, s)
	local base = ground(pos)
	local puddle = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1, 1), CFrame = CFrame.new(base + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = d.Blade, Material = Enum.Material.Grass })
	tween(puddle, 1, { Size = Vector3.new(0.1, 7, 7) })
	local list = Body.Ghosts(char, d.Blade, Enum.Material.Grass)
	for _, g in ipairs(list) do
		tween(g, 1.4, { Size = Vector3.new(g.Size.X * 1.3, 0.1, g.Size.Z * 1.3), CFrame = CFrame.new(g.Position.X, base.Y + 0.1, g.Position.Z) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(g, 1.5)
	end
	emit(base + Vector3.new(0, 0.5, 0), 30, { Texture = Tex.get("leaf"), Color = ColorSequence.new(d.Edge, d.Blade), LightEmission = 0.2, Speed = NumberRange.new(2, 5), Acceleration = Vector3.new(0, -1, 0), Size = ns(0.5), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Lifetime = NumberRange.new(2, 3) })
	task.delay(3, function()
		tween(puddle, 0.8, { Transparency = 1 })
	end)
	Debris:AddItem(puddle, 3.9)
end

R.LeafStorm = function(char, pos, d, s)
	local list = Body.Ghosts(char, d.Edge, Enum.Material.Neon)
	local base = ground(pos)
	local starts = {}
	for i, g in ipairs(list) do
		starts[i] = g.CFrame
	end
	animate(2.2, function(t)
		for i, g in ipairs(list) do
			local a = i * 1.3 + t * 14
			local r = 1.2 + t * 5
			g.CFrame = CFrame.new(base + Vector3.new(math.cos(a) * r, 1 + t * 12, math.sin(a) * r)) * CFrame.Angles(t * 9, a, 0)
			g.Transparency = t
		end
	end, function()
		for _, g in ipairs(list) do
			g:Destroy()
		end
	end)
	local e = emit(base, 0, { Texture = Tex.get("leaf"), Color = ColorSequence.new(d.Edge, d.Blade), LightEmission = 0.3, Speed = NumberRange.new(4, 8), Acceleration = Vector3.new(0, 6, 0), Size = ns(0.6), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), Lifetime = NumberRange.new(1.5, 2.2) })
	e.Shape = Enum.ParticleEmitterShape.Disc
	e.Rate = 70
	e.Enabled = true
	task.delay(2.2, function()
		e.Enabled = false
	end)
	Debris:AddItem(e.Parent :: Instance, 5)
end

R.AcidRain = function(char, pos, d, s)
	local base = ground(pos)
	local cloud = emit(base + Vector3.new(0, 18, 0), 0, { Texture = Tex.get("smoke"), Color = ColorSequence.new(Color3.fromRGB(50, 70, 45)), LightEmission = 0, Size = ns(5), Transparency = nsk({ { 0, 0.4 }, { 1, 1 } }), Lifetime = NumberRange.new(2, 2.5), Speed = NumberRange.new(0.5) })
	cloud.Shape = Enum.ParticleEmitterShape.Disc
	cloud.Rate = 20
	cloud.Enabled = true
	local rain = emit(base + Vector3.new(0, 17, 0), 0, { Texture = Tex.get("streak"), Color = ColorSequence.new(d.Blade), Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(0, 0), Speed = NumberRange.new(30), Size = ns(0.5), Lifetime = NumberRange.new(0.55) })
	rain.Shape = Enum.ParticleEmitterShape.Disc
	rain.Rate = 160
	rain.Enabled = true
	task.delay(0.6, Body.Dissolve, char, pos, d, s, "bubble")
	task.delay(2.4, function()
		cloud.Enabled = false
		rain.Enabled = false
	end)
	Debris:AddItem(cloud.Parent :: Instance, 5.2)
	Debris:AddItem(rain.Parent :: Instance, 3.2)
	scorch(base, 4, d.Blade, 4)
end

R.CoralBurst = function(char, pos, d, s)
	for _, p in ipairs(bodyParts(char)) do
		local c = chunk(p.Position, 0.6, p.Color, Enum.Material.SmoothPlastic, ((p.Position - pos).Unit * 26 + Vector3.new(0, 22, 0)), 3)
		c.Size = p.Size
	end
	hideBody(char)
	flash(pos, d.Edge, 8, 0.35)
	emit(pos, 50, { Texture = Tex.get("bubble"), Color = ColorSequence.new(d.Edge, WHITE), Speed = NumberRange.new(4, 10), Drag = 2, Acceleration = Vector3.new(0, 5, 0), Size = nsk({ { 0, 0.3 }, { 1, 0.8 } }), Transparency = nsk({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }), Lifetime = NumberRange.new(1.5, 2.5) })
end

R.Riptide = function(char, pos, d, s)
	local base = ground(pos) + Vector3.new(0, 0.15, 0)
	emit(CFrame.new(base), 1, { Texture = Tex.get("rune"), Color = ColorSequence.new(d.Edge), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(0, 0), Speed = NumberRange.new(0.01), Size = nsk({ { 0, 1 }, { 0.2, 9 }, { 1, 2 } }), RotSpeed = NumberRange.new(-260), Transparency = nsk({ { 0, 0.2 }, { 1, 1 } }), Lifetime = NumberRange.new(2.2) })
	local list = Body.Ghosts(char, d.Blade, Enum.Material.Glass)
	local starts = {}
	for i, g in ipairs(list) do
		starts[i] = g.Position - base
	end
	animate(1.6, function(t)
		for i, g in ipairs(list) do
			local v = starts[i]
			local a = t * 10
			local r = Vector3.new(v.X, 0, v.Z).Magnitude * (1 - t) + 0.01
			local ang = math.atan2(v.Z, v.X) + a
			g.CFrame = CFrame.new(base + Vector3.new(math.cos(ang) * r, v.Y * (1 - t), math.sin(ang) * r)) * CFrame.Angles(0, a, 0)
			g.Size = g.Size * 0.985
		end
	end, function()
		for _, g in ipairs(list) do
			g:Destroy()
		end
		emit(base, 40, { Texture = Tex.get("bubble"), Color = ColorSequence.new(WHITE, d.Edge), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(20, 20), Speed = NumberRange.new(8, 16), Acceleration = Vector3.new(0, -10, 0), Size = nsk({ { 0, 0.5 }, { 1, 0.2 } }), Lifetime = NumberRange.new(1, 1.6) })
	end)
end

R.SharkFrenzy = function(char, pos, d, s, def)
	Body.Cubes(char, pos, d, s)
	local base = ground(pos)
	-- sword fins circling, then snapping in
	local fins = {}
	for i = 1, 5 do
		local ok, h = pcall(SwordModel.build, def, 0.7)
		if ok and h then
			table.insert(fins, { h = strip(h), a = i / 5 * math.pi * 2 })
		end
	end
	animate(1.4, function(t)
		for _, f in ipairs(fins) do
			local a = f.a + t * 9
			local r = 8 * (1 - t * 0.85)
			local p = base + Vector3.new(math.cos(a) * r, 0.6, math.sin(a) * r)
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
			SwordModel.place(f.h, CFrame.lookAt(p, p - Vector3.new(0, 1, 0), tangent) * CFrame.new(0, 0, -1.6))
		end
	end, function()
		emit(base + Vector3.new(0, 1, 0), 60, { Texture = Tex.get("bubble"), Color = ColorSequence.new(WHITE, d.Edge), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(40, 40), Speed = NumberRange.new(10, 20), Acceleration = Vector3.new(0, -20, 0), Size = nsk({ { 0, 0.5 }, { 1, 0.2 } }), Lifetime = NumberRange.new(1, 1.6) })
		shock(base + Vector3.new(0, 0.2, 0), d.Edge, 9, 0.7)
		for _, f in ipairs(fins) do
			fadeModel(f.h, 1.2)
		end
	end)
end

R.BurnOut = function(char, pos, d, s)
	for _, p in ipairs(bodyParts(char)) do
		for _ = 1, 3 do
			chunk(p.CFrame * Vector3.new(rnd(0.4), rnd(0.6), rnd(0.3)), 0.5, Color3.fromRGB(40, 36, 36), Enum.Material.Slate, Vector3.new(rnd(8), 6 + math.random() * 6, rnd(8)), 3)
		end
	end
	hideBody(char)
	emit(pos, 60, { Texture = Tex.get("embers"), Color = ColorSequence.new(d.Edge, Color3.fromRGB(255, 60, 20)), Speed = NumberRange.new(3, 9), Drag = 1, Acceleration = Vector3.new(0, 7, 0), Size = nsk({ { 0, 0.45 }, { 1, 0 } }), Lifetime = NumberRange.new(1.6, 2.6) })
	lingerSmoke(ground(pos) + Vector3.new(0, 1, 0), Color3.fromRGB(45, 40, 40), 1.5, 2)
end

R.Meltdown = function(char, pos, d, s)
	local base = ground(pos)
	local puddle = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1, 1), CFrame = CFrame.new(base + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = d.Edge, Material = Enum.Material.CrackedLava })
	tween(puddle, 0.9, { Size = Vector3.new(0.1, 8, 8) })
	local list = Body.Ghosts(char, d.Edge, Enum.Material.Neon)
	for _, g in ipairs(list) do
		tween(g, 1, { Size = Vector3.new(g.Size.X * 1.4, 0.1, g.Size.Z * 1.4), CFrame = CFrame.new(g.Position.X, base.Y + 0.1, g.Position.Z) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(g, 1.05)
	end
	task.delay(0.9, function()
		local fire = emit(base, 0, { Texture = Tex.get("fire"), Color = ColorSequence.new(d.Edge, d.Blade), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(8, 8), Speed = NumberRange.new(18, 26), Size = nsk({ { 0, 2.5 }, { 1, 0.5 } }), Lifetime = NumberRange.new(0.7, 1) })
		fire.Rate = 90
		fire.Enabled = true
		light(base + Vector3.new(0, 4, 0), d.Edge, 25, 4, 2)
		task.delay(1.4, function()
			fire.Enabled = false
		end)
		Debris:AddItem(fire.Parent :: Instance, 2.6)
	end)
	task.delay(3.4, function()
		tween(puddle, 0.8, { Transparency = 1 })
	end)
	Debris:AddItem(puddle, 4.3)
end

R.HellBurst = function(char, pos, d, s)
	for _, p in ipairs(bodyParts(char)) do
		local c = chunk(p.Position, 0.6, d.Blade, Enum.Material.Neon, ((p.Position - pos).Unit * 30 + Vector3.new(0, 25, 0)), 3)
		c.Size = p.Size
	end
	hideBody(char)
	local base = ground(pos)
	flash(pos, d.Edge, 10, 0.4)
	for k = 1, 12 do
		local a = k / 12 * math.pi * 2
		local p = base + Vector3.new(math.cos(a) * 4, 0, math.sin(a) * 4)
		local f = emit(p, 0, { Texture = Tex.get("fire"), Color = ColorSequence.new(d.Edge, d.Blade), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(10, 10), Speed = NumberRange.new(6, 10), Size = nsk({ { 0, 1.6 }, { 1, 0 } }), Lifetime = NumberRange.new(0.5, 0.8) })
		f.Rate = 30
		f.Enabled = true
		task.delay(2, function()
			f.Enabled = false
		end)
		Debris:AddItem(f.Parent :: Instance, 3)
	end
	shock(base + Vector3.new(0, 0.2, 0), d.Edge, 10, 0.7)
	scorch(base, 5, d.Edge, 4)
	shake(pos, 0.7, 0.4)
end

R.ColdSnap = function(char, pos, d, s)
	local block = part({ Size = Vector3.new(4.5, 6.5, 4.5), CFrame = CFrame.new(pos), Color = d.Blade, Material = Enum.Material.Glass, Transparency = 0.4 })
	local list = Body.Ghosts(char, d.Blade, Enum.Material.Ice)
	task.delay(1.4, function()
		block:Destroy()
		for _, g in ipairs(list) do
			for _ = 1, 3 do
				chunk(g.Position, 0.5 + math.random() * 0.3, if math.random() < 0.5 then d.Blade else WHITE, Enum.Material.Ice, Vector3.new(rnd(16), 12 + math.random() * 10, rnd(16)), 3)
			end
			g:Destroy()
		end
		flash(pos, WHITE, 6, 0.3)
	end)
end

R.FlashFreeze = function(char, pos, d, s)
	local list = Body.Ghosts(char, d.Blade, Enum.Material.Glass)
	local e = emit(pos, 0, { Texture = Tex.get("snowflake"), Color = ColorSequence.new(WHITE, d.Blade), Speed = NumberRange.new(1, 3), Size = nsk({ { 0, 0.6 }, { 1, 0 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Lifetime = NumberRange.new(1.5, 2) })
	e.Shape = Enum.ParticleEmitterShape.Box
	e.Rate = 30
	e.Enabled = true
	task.delay(1.6, function()
		e.Enabled = false
		for _, g in ipairs(list) do
			g:Destroy()
		end
		Body.Shatter(char, pos, { Blade = d.Blade, Edge = WHITE }, s)
		flash(pos, WHITE, 6, 0.3)
	end)
	Debris:AddItem(e.Parent :: Instance, 4)
end

R.Glacier = function(char, pos, d, s)
	local base = ground(pos)
	Body.Cubes(char, pos, { Blade = d.Blade, Edge = WHITE }, s)
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2
		task.delay(i * 0.04, function()
			local p = base + Vector3.new(math.cos(a) * (2 + i % 3), 0, math.sin(a) * (2 + i % 3))
			local sp = part({ Size = Vector3.new(1, 0.2, 1), CFrame = CFrame.new(p) * CFrame.Angles(math.cos(a) * 0.4, a, math.sin(a) * -0.4), Color = d.Blade, Material = Enum.Material.Glass, Transparency = 0.15 })
			local h = 4 + math.random() * 4
			tween(sp, 0.18, { Size = Vector3.new(1, h, 1), CFrame = sp.CFrame * CFrame.new(0, h / 2, 0) })
			task.delay(3, function()
				tween(sp, 0.6, { Transparency = 1, Size = Vector3.new(0.2, h, 0.2) })
			end)
			Debris:AddItem(sp, 3.7)
		end)
	end
	shake(pos, 0.5, 0.3)
end

R.FadeAway = function(char, pos, d, s)
	local base = ground(pos)
	shock(base + Vector3.new(0, 0.15, 0), d.Edge, 4, 2.4, "rune")
	local list = Body.Ghosts(char, Color3.fromRGB(20, 18, 24), Enum.Material.SmoothPlastic)
	for _, g in ipairs(list) do
		tween(g, 2, { CFrame = g.CFrame - Vector3.new(0, 7, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		Debris:AddItem(g, 2)
	end
	lingerSmoke(base + Vector3.new(0, 0.5, 0), d.Blade, 1.5, 2)
end

R.Implode = function(char, pos, d, s)
	local list = Body.Ghosts(char, d.Blade, Enum.Material.Neon)
	for _, g in ipairs(list) do
		tween(g, 0.9, { CFrame = CFrame.new(pos), Size = Vector3.new(0.05, 0.05, 0.05) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Debris:AddItem(g, 0.92)
	end
	local orb = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), Position = pos, Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
	tween(orb, 0.9, { Size = Vector3.new(3, 3, 3) })
	emit(pos, 1, { Texture = Tex.get("implode"), Color = ColorSequence.new(d.Edge), Size = nsk({ { 0, 9 }, { 1, 0.5 } }), Transparency = nsk({ { 0, 0.4 }, { 1, 0 } }), Lifetime = NumberRange.new(0.9) })
	task.delay(1.4, function()
		tween(orb, 0.15, { Size = Vector3.new(0.1, 0.1, 0.1) })
		task.delay(0.15, function()
			flash(pos, d.Edge, 9, 0.4)
			sparks(pos, { d.Edge, WHITE }, 40, 45, 1, 5)
			shake(pos, 0.5, 0.3)
		end)
	end)
	Debris:AddItem(orb, 1.6)
end

R.Reap = function(char, pos, d, s)
	for i, rot in ipairs({ 30, -40, 80, -10 }) do
		task.delay((i - 1) * 0.12, function()
			emit(pos + Vector3.new(0, 0.5, 0), 1, { Texture = Tex.get("slash"), Color = ColorSequence.new(WHITE, d.Edge), Size = nsk({ { 0, 3 }, { 0.4, 9 }, { 1, 10 } }), Rotation = NumberRange.new(rot), Transparency = nsk({ { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } }), Lifetime = NumberRange.new(0.5), ZOffset = 2 })
			sparks(pos, { WHITE, d.Edge }, 12, 30, 0.6, 10)
		end)
	end
	task.delay(0.5, Body.Dissolve, char, pos, { Blade = Color3.new(0, 0, 0), Edge = d.Edge }, s, "smoke")
end

R.Stardust = function(char, pos, d, s)
	Body.Cubes(char, pos, d, s)
	emit(pos, 60, { Texture = Tex.get("star"), Color = ColorSequence.new(WHITE, d.Edge), Speed = NumberRange.new(4, 12), Drag = 2, Acceleration = Vector3.new(0, -2, 0), Size = nsk({ { 0, 0.6 }, { 1, 0 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Lifetime = NumberRange.new(1.5, 2.5) })
end

R.Moonrise = function(char, pos, d, s)
	local list = Body.Ghosts(char, d.Edge, Enum.Material.Neon)
	fadeOut(list, 2.5, function(g)
		return { CFrame = g.CFrame + Vector3.new(0, 16, 0) }
	end)
	emit(pos + Vector3.new(0, 18, 0), 1, { Texture = Tex.get("orb"), Color = ColorSequence.new(Color3.fromRGB(230, 235, 255)), Size = nsk({ { 0, 0 }, { 0.3, 7 }, { 1, 7 } }), Transparency = nsk({ { 0, 0.2 }, { 0.7, 0.3 }, { 1, 1 } }), Lifetime = NumberRange.new(3) })
	emit(pos, 30, { Texture = Tex.get("spark4"), Color = ColorSequence.new(WHITE, d.Edge), Speed = NumberRange.new(1, 3), Acceleration = Vector3.new(0, 6, 0), Size = nsk({ { 0, 0.5 }, { 1, 0 } }), Lifetime = NumberRange.new(1.5, 2.5) })
end

R.CometStrike = function(char, pos, d, s)
	local from = pos + Vector3.new(30, 40, 10)
	local head = emit(from, 0, { Texture = Tex.get("glow"), Color = ColorSequence.new(WHITE, d.Edge), Size = nsk({ { 0, 3 }, { 1, 0 } }), Lifetime = NumberRange.new(0.3, 0.5) })
	head.Rate = 200
	head.Enabled = true
	local a = head.Parent :: Attachment
	tween(a, 0.4, { CFrame = CFrame.new(pos) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.4, function()
		head.Enabled = false
		Body.Shatter(char, pos, d, s)
		flash(pos, d.Edge, 10, 0.4)
		shock(ground(pos) + Vector3.new(0, 0.2, 0), d.Edge, 10, 0.7)
		scorch(ground(pos), 3.5, d.Edge, 4)
		shake(pos, 0.7, 0.3)
	end)
	Debris:AddItem(a, 1.2)
end

R.Blessed = function(char, pos, d, s)
	Body.Dissolve(char, pos, d, s, "star")
	local base = ground(pos) + Vector3.new(0, 0.2, 0)
	shock(base, d.Edge, 8, 1)
	task.delay(0.3, shock, base, WHITE, 6, 1)
	emit(pos + Vector3.new(0, 4, 0), 1, { Texture = Tex.get("glow"), Color = ColorSequence.new(d.Edge), Size = nsk({ { 0, 2 }, { 0.5, 8 }, { 1, 3 } }), Squash = ns(-2), Transparency = nsk({ { 0, 0.5 }, { 1, 1 } }), Lifetime = NumberRange.new(2.4) })
end

R.HaloLift = function(char, pos, d, s)
	local list = Body.Ghosts(char, d.Edge, Enum.Material.Neon)
	fadeOut(list, 2.6, function(g)
		return { CFrame = g.CFrame + Vector3.new(0, 18, 0) }
	end)
	local halo = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 2.2, 2.2), CFrame = CFrame.new(pos + Vector3.new(0, 3.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = d.Guard })
	tween(halo, 2.6, { CFrame = halo.CFrame + Vector3.new(0, 18, 0), Transparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	Debris:AddItem(halo, 2.7)
	emit(pos, 40, { Texture = Tex.get("petal"), Color = ColorSequence.new(WHITE), LightEmission = 0.5, Speed = NumberRange.new(2, 5), Acceleration = Vector3.new(0, -1, 0), Size = ns(0.5), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Lifetime = NumberRange.new(2, 3) })
end

R.Judgement = function(char, pos, d, s)
	skyBeam(pos, d.Edge, 4, 1.4)
	task.delay(0.15, Body.Shatter, char, pos, d, s, Enum.Material.Neon)
	shock(ground(pos) + Vector3.new(0, 0.2, 0), d.Edge, 10, 0.8)
	scorch(ground(pos), 3, d.Edge, 4)
	shake(pos, 0.6, 0.4)
end

-- LEGENDARY: each has its own kind of explosion ---------------------------------------------

-- a golden beam from the sky, then the blast
R.GoldenBeam = function(char, pos, d, s)
	local base = ground(pos)
	shock(base + Vector3.new(0, 0.15, 0), d.Edge, 3, 0.7, "rune")
	task.delay(0.45, function()
		skyBeam(pos, d.Edge, 7, 1)
		Body.Cubes(char, pos, d, s)
		task.delay(0.5, bigBoom, pos, d.Edge, d.Guard, 1)
	end)
end

-- a green mushroom cloud
R.NatureBomb = function(char, pos, d, s)
	local base = ground(pos)
	Body.Cubes(char, pos, d, s)
	flash(pos, d.Edge, 12, 0.5)
	local col = emit(base, 0, { Texture = Tex.get("smoke"), Color = ColorSequence.new(d.Edge, d.Blade), LightEmission = 0.4, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(6, 6), Speed = NumberRange.new(16, 20), Size = nsk({ { 0, 2.5 }, { 1, 4 } }), Transparency = nsk({ { 0, 0.2 }, { 1, 1 } }), Lifetime = NumberRange.new(1, 1.2) })
	col.Rate = 60
	col.Enabled = true
	task.delay(0.7, function()
		col.Enabled = false
		local top = base + Vector3.new(0, 18, 0)
		emit(top, 30, { Texture = Tex.get("smoke"), Color = ColorSequence.new(d.Edge, d.Blade), LightEmission = 0.4, Speed = NumberRange.new(6, 12), Drag = 2, Size = nsk({ { 0, 4 }, { 1, 7 } }), Transparency = nsk({ { 0, 0.2 }, { 1, 1 } }), Rotation = NumberRange.new(0, 360), Lifetime = NumberRange.new(2, 3) })
		shock(top, d.Edge, 12, 1.2, "ringthin")
		emit(top, 50, { Texture = Tex.get("leaf"), Color = ColorSequence.new(d.Edge, d.Blade), LightEmission = 0.2, Speed = NumberRange.new(10, 18), Drag = 2, Acceleration = Vector3.new(0, -4, 0), Size = ns(0.7), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Lifetime = NumberRange.new(2.5, 3.5) })
	end)
	shock(base + Vector3.new(0, 0.2, 0), d.Edge, 16, 0.9)
	scorch(base, 6, d.Edge, 5)
	shake(pos, 1, 0.6)
	Debris:AddItem(col.Parent :: Instance, 3)
end

-- a geyser that blasts the body sky-high
R.Geyser = function(char, pos, d, s)
	local base = ground(pos)
	local list = Body.Ghosts(char)
	local col = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 3, 3), CFrame = CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90)), Color = d.Blade, Material = Enum.Material.Glass, Transparency = 0.3 })
	tween(col, 0.35, { Size = Vector3.new(36, 3.5, 3.5), CFrame = CFrame.new(base + Vector3.new(0, 18, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	for _, g in ipairs(list) do
		tween(g, 0.5, { CFrame = (g.CFrame + Vector3.new(0, 36, 0)) * CFrame.Angles(rnd(3), rnd(3), rnd(3)) }, Enum.EasingStyle.Quad)
		Debris:AddItem(g, 0.52)
	end
	task.delay(0.5, function()
		local top = base + Vector3.new(0, 36, 0)
		bigBoom(top, d.Edge, d.Blade, 0.8)
		emit(top, 80, { Texture = Tex.get("bubble"), Color = ColorSequence.new(WHITE, d.Edge), Speed = NumberRange.new(10, 20), Acceleration = Vector3.new(0, -25, 0), Size = nsk({ { 0, 0.5 }, { 1, 0.3 } }), Lifetime = NumberRange.new(1.8, 2.4) })
	end)
	task.delay(1.6, function()
		tween(col, 0.6, { Size = Vector3.new(36, 0.2, 0.2), Transparency = 1 })
	end)
	Debris:AddItem(col, 2.3)
	shock(base + Vector3.new(0, 0.2, 0), d.Edge, 10, 0.8)
end

-- three meteors, the last one right on top of them
R.MeteorShower = function(char, pos, d, s)
	local base = ground(pos)
	local spots = { base + Vector3.new(7, 0, -4), base + Vector3.new(-6, 0, 5), base }
	for i, hit in ipairs(spots) do
		task.delay((i - 1) * 0.35, function()
			local from = hit + Vector3.new(30, 60, 12)
			local rock = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.5, 2.5, 2.5), Position = from, Color = Color3.fromRGB(70, 55, 50), Material = Enum.Material.CrackedLava })
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = Tex.get("fire")
			fire.Color = ColorSequence.new(d.Edge, d.Blade)
			fire.LightEmission = 1
			fire.Rate = 90
			fire.Size = nsk({ { 0, 3 }, { 1, 0 } })
			fire.Lifetime = NumberRange.new(0.3, 0.5)
			fire.Speed = NumberRange.new(0)
			fire.Parent = rock
			tween(rock, 0.45, { Position = hit + Vector3.new(0, 1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.45, function()
				rock:Destroy()
				if i == #spots then
					Body.Cubes(char, pos, d, s)
					bigBoom(hit + Vector3.new(0, 1, 0), d.Edge, d.Blade, 1)
				else
					flash(hit, d.Edge, 8, 0.35)
					shock(hit + Vector3.new(0, 0.2, 0), d.Edge, 8, 0.6)
					scorch(hit, 3, d.Edge, 4)
					smoke(hit, Color3.fromRGB(60, 55, 55), 8, 2.5, 3)
					shake(hit, 0.6, 0.3)
				end
			end)
		end)
	end
end

-- a wave of ice spikes racing outwards
R.FrostNova = function(char, pos, d, s)
	local base = ground(pos)
	Body.Cubes(char, pos, { Blade = d.Blade, Edge = WHITE }, s)
	flash(pos, WHITE, 12, 0.4)
	for ring = 1, 3 do
		local r = ring * 4
		local n = 6 + ring * 4
		task.delay(ring * 0.12, function()
			for i = 1, n do
				local a = i / n * math.pi * 2 + ring
				local p = base + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				local h = 6 - ring + math.random() * 2
				local sp = part({ Size = Vector3.new(1.1, 0.2, 1.1), CFrame = CFrame.new(p) * CFrame.Angles(math.cos(a) * 0.5, a, math.sin(a) * -0.5), Color = if i % 2 == 0 then d.Blade else WHITE, Material = Enum.Material.Glass, Transparency = 0.15 })
				tween(sp, 0.15, { Size = Vector3.new(1.1, h, 1.1), CFrame = sp.CFrame * CFrame.new(0, h / 2, 0) })
				task.delay(3, function()
					tween(sp, 0.6, { Transparency = 1 })
				end)
				Debris:AddItem(sp, 3.7)
			end
			shock(base + Vector3.new(0, 0.2, 0), d.Blade, r + 3, 0.6)
		end)
	end
	local snow = emit(base + Vector3.new(0, 1, 0), 0, { Texture = Tex.get("snowflake"), Color = ColorSequence.new(WHITE, d.Blade), Speed = NumberRange.new(8, 14), Drag = 1, Size = nsk({ { 0, 0.6 }, { 1, 0.2 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Lifetime = NumberRange.new(1.5, 2) })
	snow.Rate = 80
	snow.Enabled = true
	task.delay(2.5, function()
		snow.Enabled = false
	end)
	Debris:AddItem(snow.Parent :: Instance, 4.6)
	shake(pos, 0.9, 0.5)
end

-- a black hole that eats everything, then bursts
R.VoidCollapse = function(char, pos, d, s)
	local c = pos + Vector3.new(0, 2, 0)
	local list = Body.Ghosts(char, d.Blade, Enum.Material.Neon)
	local hole = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), Position = c, Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
	tween(hole, 0.4, { Size = Vector3.new(6, 6, 6) })
	for _, g in ipairs(list) do
		tween(g, 1.4, { CFrame = CFrame.new(c) * CFrame.Angles(rnd(6), rnd(6), rnd(6)), Size = Vector3.new(0.05, 0.05, 0.05) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(g, 1.42)
	end
	local holder = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(20, 20, 20), Position = c, Transparency = 1 })
	local pull = Instance.new("ParticleEmitter")
	pull.Texture = Tex.get("streak")
	pull.Color = ColorSequence.new(d.Edge, WHITE)
	pull.LightEmission = 1
	pull.Shape = Enum.ParticleEmitterShape.Sphere
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	pull.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pull.Orientation = Enum.ParticleOrientation.VelocityParallel
	pull.Speed = NumberRange.new(18, 24)
	pull.Rate = 140
	pull.Size = nsk({ { 0, 0.6 }, { 1, 0 } })
	pull.Lifetime = NumberRange.new(0.4, 0.5)
	pull.Parent = holder
	emit(c, 1, { Texture = Tex.get("glow"), Color = ColorSequence.new(d.Edge), Size = ns(12), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NumberRange.new(1.8) })
	shake(pos, 0.4, 1.6)
	task.delay(1.6, function()
		pull.Enabled = false
		tween(hole, 0.15, { Size = Vector3.new(0.1, 0.1, 0.1) })
		task.delay(0.15, bigBoom, c, d.Edge, d.Blade, 1.1)
	end)
	Debris:AddItem(hole, 1.9)
	Debris:AddItem(holder, 2.2)
end

-- a falling star crashes into them
R.StarFall = function(char, pos, d, s)
	local from = pos + Vector3.new(-40, 70, 20)
	local holder = part({ Size = Vector3.new(0.2, 0.2, 0.2), Position = from, Transparency = 1 })
	local at = Instance.new("Attachment")
	at.Parent = holder
	local star = Instance.new("ParticleEmitter")
	star.Texture = Tex.get("star")
	star.Color = ColorSequence.new(WHITE, d.Edge)
	star.LightEmission = 1
	star.Rate = 30
	star.Size = nsk({ { 0, 6 }, { 1, 1 } })
	star.RotSpeed = NumberRange.new(200)
	star.Lifetime = NumberRange.new(0.25)
	star.Speed = NumberRange.new(0)
	star.Parent = at
	local trail = star:Clone()
	trail.Texture = Tex.get("glow")
	trail.Rate = 150
	trail.Size = nsk({ { 0, 3 }, { 1, 0 } })
	trail.Lifetime = NumberRange.new(0.5, 0.8)
	trail.Parent = at
	tween(holder, 0.7, { Position = pos }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.7, function()
		holder:Destroy()
		Body.Cubes(char, pos, d, s)
		bigBoom(pos, d.Edge, d.Blade, 1)
		emit(pos, 40, { Texture = Tex.get("star"), Color = ColorSequence.new(WHITE, d.Edge), Speed = NumberRange.new(20, 35), Drag = 3, Size = nsk({ { 0, 1.2 }, { 1, 0 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Lifetime = NumberRange.new(1.2, 2) })
	end)
end

-- a burning cross of light
R.HolyCross = function(char, pos, d, s)
	local base = ground(pos)
	local v = part({ Size = Vector3.new(2, 0.2, 2), CFrame = CFrame.new(base), Color = d.Edge })
	local h = part({ Size = Vector3.new(0.2, 2, 2), CFrame = CFrame.new(base + Vector3.new(0, 9, 0)), Color = d.Edge, Transparency = 1 })
	tween(v, 0.3, { Size = Vector3.new(2, 24, 2), CFrame = CFrame.new(base + Vector3.new(0, 12, 0)) })
	task.delay(0.3, function()
		h.Transparency = 0
		tween(h, 0.2, { Size = Vector3.new(14, 2, 2) })
		Body.Shatter(char, pos, d, s, Enum.Material.Neon)
		bigBoom(pos, d.Edge, WHITE, 1)
	end)
	light(base + Vector3.new(0, 10, 0), d.Edge, 40, 5, 2.5)
	task.delay(2, function()
		tween(v, 0.6, { Transparency = 1, Size = Vector3.new(0.2, 24, 0.2) })
		tween(h, 0.6, { Transparency = 1, Size = Vector3.new(14, 0.2, 0.2) })
	end)
	Debris:AddItem(v, 2.7)
	Debris:AddItem(h, 2.7)
end

-- GODLY: summons ------------------------------------------------------------------------------

-- an angel flies down, fires a holy arrow, and the hit explodes
R.AngelArcher = function(char, pos, d, s)
	local list = Body.Ghosts(char)
	local camDir = Vector3.new(rnd(1), 0, rnd(1))
	camDir = if camDir.Magnitude < 0.1 then Vector3.new(1, 0, 0) else camDir.Unit
	local hover = pos + camDir * 10 + Vector3.new(0, 13, 0)
	local startP = hover + Vector3.new(0, 22, 0)
	local rig = newRig()
	local robe, gold, skin = Color3.fromRGB(250, 250, 255), Color3.fromRGB(255, 215, 90), Color3.fromRGB(255, 224, 196)
	rig.add(part({ Size = Vector3.new(2, 2.2, 1.1), Color = robe, Material = Enum.Material.SmoothPlastic }), CFrame.new(0, 0.6, 0))
	local skirt = part({ Size = Vector3.new(2.4, 2.4, 1.6), Color = robe, Material = Enum.Material.SmoothPlastic })
	rig.add(skirt, CFrame.new(0, -1.7, 0))
	rig.add(part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), Color = skin, Material = Enum.Material.SmoothPlastic }), CFrame.new(0, 2.4, 0))
	rig.add(part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.2, 1.4), Color = gold, Material = Enum.Material.SmoothPlastic }), CFrame.new(0, 2.7, 0.15))
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		rig.add(part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.28, 0.28, 0.28), Color = gold }), CFrame.new(math.cos(a) * 0.8, 3.55, math.sin(a) * 0.8))
	end
	-- arms: left holds the bow out front, right draws
	rig.add(part({ Size = Vector3.new(0.5, 0.5, 1.8), Color = robe, Material = Enum.Material.SmoothPlastic }), CFrame.new(-0.6, 1.2, -1))
	rig.add(part({ Size = Vector3.new(0.5, 0.5, 1.2), Color = robe, Material = Enum.Material.SmoothPlastic }), CFrame.new(0.6, 1.2, -0.5))
	-- bow: a golden arc in front of the left hand
	local tips = {}
	for i = 0, 6 do
		local y0, y1 = -1.5 + i * 0.5, -1.5 + (i + 1) * 0.5
		local z0, z1 = -2 - 0.55 * (1 - (y0 / 1.75) ^ 2), -2 - 0.55 * (1 - (y1 / 1.75) ^ 2)
		local p0, p1 = Vector3.new(-0.6, 1.2 + y0, z0), Vector3.new(-0.6, 1.2 + y1, z1)
		rig.add(part({ Size = Vector3.new(0.18, 0.18, (p1 - p0).Magnitude + 0.05), Color = gold }), CFrame.lookAt((p0 + p1) / 2, p1))
		if i == 0 then
			tips[1] = p0
		end
		if i == 6 then
			tips[2] = p1
		end
	end
	rig.add(part({ Size = Vector3.new(0.05, 0.05, (tips[2] - tips[1]).Magnitude), Color = WHITE }), CFrame.lookAt((tips[1] + tips[2]) / 2, tips[2]))
	-- wings: three feathers each side
	local wings = {}
	for _, side in ipairs({ -1, 1 }) do
		for f = 1, 3 do
			local w = part({ Size = Vector3.new(0.2, 3.6 - f * 0.6, 1.1), Color = robe, Material = Enum.Material.SmoothPlastic })
			table.insert(wings, { p = w, side = side, f = f })
			rig.add(w, CFrame.new())
		end
	end
	local arrow = part({ Size = Vector3.new(0.15, 0.15, 2.6), Color = gold, Transparency = 1 })
	local arrowGlow = Instance.new("ParticleEmitter")
	arrowGlow.Texture = Tex.get("glow")
	arrowGlow.Color = ColorSequence.new(WHITE, d.Edge)
	arrowGlow.LightEmission = 1
	arrowGlow.Rate = 0
	arrowGlow.Size = nsk({ { 0, 1.6 }, { 1, 0 } })
	arrowGlow.Lifetime = NumberRange.new(0.25, 0.4)
	arrowGlow.Speed = NumberRange.new(0)
	arrowGlow.Parent = arrow
	for _, e in ipairs(rig.parts) do
		e.base = e.p.Transparency
	end
	emit(startP, 40, { Texture = Tex.get("petal"), Color = ColorSequence.new(WHITE), LightEmission = 0.6, Speed = NumberRange.new(2, 6), Acceleration = Vector3.new(0, -3, 0), Size = ns(0.6), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-150, 150), Lifetime = NumberRange.new(2.5, 3.5) })
	light(startP, gold, 30, 4, 3)
	local function wingOffsets(t)
		local flap = math.sin(t * 18) * 0.35
		for _, w in ipairs(wings) do
			local e
			for _, x in ipairs(rig.parts) do
				if x.p == w.p then
					e = x
				end
			end
			if e then
				local spread = 0.55 + flap + w.f * 0.25
				e.o = CFrame.new(w.side * (0.8 + w.f * 0.35), 1.2 + w.f * 0.15, 0.7) * CFrame.Angles(0, w.side * 0.45, -w.side * spread) * CFrame.new(0, (3.6 - w.f * 0.6) / 2, 0)
			end
		end
	end
	local function aim(p)
		return CFrame.lookAt(p, pos)
	end
	rig.alpha(0)
	animate(1.0, function(t)
		local e = 1 - (1 - t) ^ 3
		wingOffsets(t * 1.5)
		rig.set(aim(startP:Lerp(hover, e)))
		rig.alpha(math.min(1, t * 2))
	end, function()
		-- draw the arrow
		arrow.Transparency = 0
		arrowGlow.Rate = 60
		animate(0.6, function(t)
			wingOffsets(1.5 + t)
			local cf = aim(hover + Vector3.new(0, math.sin(t * 6) * 0.15, 0))
			rig.set(cf)
			arrow.CFrame = cf * CFrame.new(-0.6, 1.2, -1.7 + t * 0.6)
		end, function()
			-- fire
			local from = arrow.Position
			arrowGlow.Rate = 200
			animate(0.22, function(t)
				local p = from:Lerp(pos, t)
				arrow.CFrame = CFrame.lookAt(p, pos)
			end, function()
				arrow:Destroy()
				for _, g in ipairs(list) do
					g:Destroy()
				end
				Body.Cubes(char, pos, { Blade = gold, Edge = d.Edge }, s)
				bigBoom(pos, d.Edge, gold, 1.5)
				skyBeam(pos, gold, 5, 0.8)
				emit(pos, 60, { Texture = Tex.get("petal"), Color = ColorSequence.new(WHITE, gold), LightEmission = 0.6, Speed = NumberRange.new(14, 26), Drag = 2, Acceleration = Vector3.new(0, -3, 0), Size = ns(0.7), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Lifetime = NumberRange.new(2.5, 3.5) })
				-- the angel hovers, then flies back up
				animate(1.6, function(t)
					wingOffsets(2.1 + t * 1.5)
					local up = if t > 0.4 then (t - 0.4) / 0.6 else 0
					rig.set(aim(hover + Vector3.new(0, up * up * 30, 0)))
					rig.alpha(1 - up)
				end, function()
					for _, e in ipairs(rig.parts) do
						e.p:Destroy()
					end
				end)
			end)
		end)
	end)
end

-- a giant copy of the sword drops from the sky and impales the ground
R.TitanSword = function(char, pos, d, s, def)
	local base = ground(pos)
	local scale = 6
	local ok, handle = pcall(SwordModel.build, def, scale)
	if not ok or not handle then
		return R.GoldenBeam(char, pos, d, s)
	end
	strip(handle)
	local lo, hi = SwordModel.bounds(def)
	local landY = base.Y + hi * scale - 2.5
	local function cfAt(y)
		local p = Vector3.new(base.X, y, base.Z)
		return CFrame.lookAt(p, p + Vector3.new(0, 1, 0), Vector3.new(1, 0, 0))
	end
	shock(base + Vector3.new(0, 0.15, 0), d.Edge, 5, 0.9, "rune")
	local startY = landY + 80
	SwordModel.place(handle, cfAt(startY))
	animate(0.55, function(t)
		SwordModel.place(handle, cfAt(startY + (landY - startY) * t * t))
	end, function()
		Body.Cubes(char, pos, d, s)
		bigBoom(base + Vector3.new(0, 1, 0), d.Edge, d.Blade, 1.5)
		for i = 1, 16 do
			local a = i / 16 * math.pi * 2
			chunk(base + Vector3.new(math.cos(a) * 3, 1, math.sin(a) * 3), 1 + math.random() * 0.8, Color3.fromRGB(110, 100, 90), Enum.Material.Slate, Vector3.new(math.cos(a) * 25, 30 + math.random() * 20, math.sin(a) * 25), 3.5)
		end
		shake(base, 2, 0.8)
		task.delay(3.2, function()
			local y0 = landY
			animate(0.9, function(t)
				SwordModel.place(handle, cfAt(y0 - t * hi * scale * 0.9))
			end, function()
				handle:Destroy()
			end)
		end)
		local _ = lo
	end)
end

-- a giant demon hand rises from the ground, crushes them and drags them under
R.DemonHand = function(char, pos, d, s)
	local base = ground(pos)
	local list = Body.Ghosts(char)
	local rig = newRig()
	local dark = Color3.fromRGB(35, 18, 24)
	rig.add(part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.5, 7, 7), Color = dark, Material = Enum.Material.CrackedLava }), CFrame.Angles(0, 0, math.rad(90)))
	local fingers = {}
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		local segs = {}
		for k = 1, 3 do
			local sg = part({ Size = Vector3.new(1.1 - k * 0.15, 1.1 - k * 0.15, 2.6), Color = dark, Material = Enum.Material.CrackedLava })
			rig.add(sg, CFrame.new())
			table.insert(segs, sg)
		end
		local claw = part({ Size = Vector3.new(0.4, 0.4, 1.2), Color = d.Edge })
		rig.add(claw, CFrame.new())
		table.insert(fingers, { a = a, segs = segs, claw = claw })
	end
	local function pose(curl)
		for _, f in ipairs(fingers) do
			local cf = CFrame.Angles(0, -f.a, 0) * CFrame.new(3, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90 - curl * 40))
			for k, sg in ipairs(f.segs) do
				for _, e in ipairs(rig.parts) do
					if e.p == sg then
						e.o = cf * CFrame.new(1.3, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
					end
				end
				cf = cf * CFrame.new(2.6, 0, 0) * CFrame.Angles(0, 0, math.rad(curl * 38 + k * 4))
			end
			for _, e in ipairs(rig.parts) do
				if e.p == f.claw then
					e.o = cf * CFrame.new(0.6, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
				end
			end
		end
	end
	shock(base + Vector3.new(0, 0.15, 0), d.Edge, 6, 1.2, "rune")
	lingerSmoke(base + Vector3.new(0, 0.5, 0), d.Blade, 2.5, 3)
	local fire = emit(base, 0, { Texture = Tex.get("fire"), Color = ColorSequence.new(d.Edge, Color3.new(0, 0, 0)), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30), Speed = NumberRange.new(4, 10), Size = nsk({ { 0, 2 }, { 1, 0 } }), Lifetime = NumberRange.new(0.6, 1) })
	fire.Shape = Enum.ParticleEmitterShape.Disc
	fire.Rate = 60
	fire.Enabled = true
	shake(base, 0.8, 0.6)
	local ghostStart = {}
	for i, g in ipairs(list) do
		ghostStart[i] = g.CFrame
	end
	animate(0.6, function(t)
		pose(0)
		rig.set(CFrame.new(base + Vector3.new(0, -9 + t * 9, 0)))
	end, function()
		animate(0.35, function(t)
			pose(t)
			rig.set(CFrame.new(base))
		end, function()
			shake(base, 1.2, 0.4)
			flash(pos, d.Edge, 8, 0.3)
			sparks(pos, { d.Edge, Color3.new(0, 0, 0) }, 20, 30, 0.6, 20)
			task.delay(0.5, function()
				animate(0.9, function(t)
					pose(1)
					rig.set(CFrame.new(base + Vector3.new(0, -t * t * 12, 0)))
					for i, g in ipairs(list) do
						g.CFrame = ghostStart[i] - Vector3.new(0, t * t * 12, 0)
					end
				end, function()
					fire.Enabled = false
					for _, e in ipairs(rig.parts) do
						e.p:Destroy()
					end
					for _, g in ipairs(list) do
						g:Destroy()
					end
					bigBoom(base + Vector3.new(0, 1, 0), d.Edge, Color3.fromRGB(30, 0, 20), 1.3)
				end)
			end)
		end)
	end)
	Debris:AddItem(fire.Parent :: Instance, 4)
end

-- a phoenix made of fire dives into them
R.Phoenix = function(char, pos, d, s)
	local p0 = pos + Vector3.new(-45, 40, -25)
	local p1 = pos + Vector3.new(10, 30, 15)
	local holder = part({ Size = Vector3.new(0.2, 0.2, 0.2), Position = p0, Transparency = 1 })
	local points = {}
	local function fireAt(offset, size, rate)
		local a = Instance.new("Attachment")
		a.Position = offset
		a.Parent = holder
		local e = Instance.new("ParticleEmitter")
		e.Texture = Tex.get("fire")
		e.Color = ColorSequence.new(Color3.fromRGB(255, 240, 160), d.Edge)
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Rate = rate
		e.Size = nsk({ { 0, size }, { 1, 0 } })
		e.Lifetime = NumberRange.new(0.35, 0.6)
		e.Speed = NumberRange.new(0)
		e.Parent = a
		table.insert(points, { a = a, base = offset })
		return e
	end
	fireAt(Vector3.new(0, 0, 0), 3.5, 90)
	fireAt(Vector3.new(0, 0.3, -2), 2, 50)
	for k = 1, 4 do
		fireAt(Vector3.new(k * 1.8, 0, 0.3 * k), 2.6 - k * 0.3, 60)
		fireAt(Vector3.new(-k * 1.8, 0, 0.3 * k), 2.6 - k * 0.3, 60)
	end
	for k = 1, 3 do
		fireAt(Vector3.new(0, 0, 1.8 * k), 2 - k * 0.4, 50)
	end
	local glow = Instance.new("PointLight")
	glow.Color = d.Edge
	glow.Range = 30
	glow.Brightness = 4
	glow.Parent = holder
	animate(1.3, function(t)
		local a = p0:Lerp(p1, t)
		local b = p1:Lerp(pos, t)
		local p = a:Lerp(b, t)
		local nxt = p0:Lerp(p1, math.min(1, t + 0.02)):Lerp(p1:Lerp(pos, math.min(1, t + 0.02)), math.min(1, t + 0.02))
		holder.CFrame = CFrame.lookAt(p, if (nxt - p).Magnitude > 0.01 then nxt else pos)
		for _, pt in ipairs(points) do
			if pt.base.X ~= 0 then
				pt.a.Position = pt.base + Vector3.new(0, math.sin(t * 20) * math.abs(pt.base.X) * 0.35, 0)
			end
		end
	end, function()
		holder:Destroy()
		Body.Cubes(char, pos, { Blade = d.Blade, Edge = Color3.fromRGB(255, 240, 160) }, s)
		bigBoom(pos, d.Edge, d.Blade, 1.5)
		local base = ground(pos)
		for k = 1, 3 do
			local spin = Instance.new("Attachment")
			spin.Parent = workspace.Terrain
			local e = Instance.new("ParticleEmitter")
			e.Texture = Tex.get("fire")
			e.Color = ColorSequence.new(d.Edge, d.Blade)
			e.LightEmission = 1
			e.Rate = 60
			e.Size = nsk({ { 0, 2.5 }, { 1, 0 } })
			e.Lifetime = NumberRange.new(0.5, 0.8)
			e.Speed = NumberRange.new(2)
			e.Parent = spin
			animate(2, function(t)
				local a = k * 2.1 + t * 16
				local r = 2 + t * 2
				spin.CFrame = CFrame.new(base + Vector3.new(math.cos(a) * r, t * 16, math.sin(a) * r))
			end, function()
				e.Enabled = false
				Debris:AddItem(spin, 1)
			end)
		end
	end)
end

-- a tidal wave crashes through, then a whirlpool
R.Tsunami = function(char, pos, d, s)
	local base = ground(pos)
	local dir = Vector3.new(rnd(1), 0, rnd(1))
	dir = if dir.Magnitude < 0.1 then Vector3.new(1, 0, 0) else dir.Unit
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local wall = {}
	for i = -5, 5 do
		local h = 12 - math.abs(i) * 0.8
		local w = part({ Size = Vector3.new(3.2, h, 3), Color = d.Blade, Material = Enum.Material.Glass, Transparency = 0.25 })
		local foam = part({ Size = Vector3.new(3.4, 1, 3.4), Color = WHITE, Material = Enum.Material.SmoothPlastic, Transparency = 0.2 })
		table.insert(wall, { w = w, foam = foam, i = i, h = h })
	end
	local spray = emit(base, 0, { Texture = Tex.get("smoke"), Color = ColorSequence.new(WHITE), LightEmission = 0.2, Speed = NumberRange.new(4, 8), Acceleration = Vector3.new(0, -10, 0), Size = nsk({ { 0, 2 }, { 1, 3 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NumberRange.new(0.8, 1.2) })
	spray.Shape = Enum.ParticleEmitterShape.Box
	spray.Rate = 80
	spray.Enabled = true
	local sa = spray.Parent :: Attachment
	local list = Body.Ghosts(char)
	local swept = false
	animate(1.5, function(t)
		local center = base - dir * 28 + dir * 56 * t
		for _, e in ipairs(wall) do
			local p = center + side * e.i * 3 + Vector3.new(0, e.h / 2, 0)
			local cf = CFrame.lookAt(p, p + dir) * CFrame.Angles(math.rad(-15), 0, 0)
			e.w.CFrame = cf
			e.foam.CFrame = cf * CFrame.new(0, e.h / 2, -0.8)
		end
		sa.CFrame = CFrame.new(center + Vector3.new(0, 10, 0))
		if not swept and (center - base):Dot(dir) > 0 then
			swept = true
			shake(base, 1, 0.6)
			for _, g in ipairs(list) do
				tween(g, 0.8, { CFrame = (g.CFrame + dir * 22 + Vector3.new(0, 4, 0)) * CFrame.Angles(rnd(4), rnd(4), rnd(4)), Transparency = 1 })
				Debris:AddItem(g, 0.85)
			end
		end
	end, function()
		spray.Enabled = false
		Debris:AddItem(sa, 1.5)
		for _, e in ipairs(wall) do
			tween(e.w, 0.5, { Transparency = 1, Size = Vector3.new(3.2, 0.2, 3) })
			tween(e.foam, 0.5, { Transparency = 1 })
			Debris:AddItem(e.w, 0.55)
			Debris:AddItem(e.foam, 0.55)
		end
		local b2 = base + Vector3.new(0, 0.15, 0)
		emit(CFrame.new(b2), 1, { Texture = Tex.get("rune"), Color = ColorSequence.new(d.Edge), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(0, 0), Speed = NumberRange.new(0.01), Size = nsk({ { 0, 2 }, { 0.3, 14 }, { 1, 3 } }), RotSpeed = NumberRange.new(-240), Transparency = nsk({ { 0, 0.2 }, { 1, 1 } }), Lifetime = NumberRange.new(2.5) })
		for k = 0, 2 do
			task.delay(k * 0.2, shock, b2, d.Edge, 12 - k * 3, 1)
		end
		emit(b2 + Vector3.new(0, 1, 0), 80, { Texture = Tex.get("bubble"), Color = ColorSequence.new(WHITE, d.Edge), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30), Speed = NumberRange.new(10, 22), Acceleration = Vector3.new(0, -14, 0), Size = nsk({ { 0, 0.6 }, { 1, 0.2 } }), Lifetime = NumberRange.new(1.5, 2.2) })
	end)
end

-- giant vines burst up and wrap them, then everything blossoms
R.WorldTree = function(char, pos, d, s)
	local base = ground(pos)
	local list = Body.Ghosts(char, d.Blade, Enum.Material.Grass)
	local vines = {}
	for v = 1, 5 do
		local segs = {}
		for k = 1, 14 do
			table.insert(segs, part({ Size = Vector3.new(0.9 - k * 0.04, 0.9 - k * 0.04, 1.4), Color = if k % 3 == 0 then d.Edge else Color3.fromRGB(70, 110, 45), Material = Enum.Material.Grass, Transparency = 1 }))
		end
		table.insert(vines, { a0 = v / 5 * math.pi * 2, segs = segs })
	end
	shake(base, 0.6, 1)
	animate(1.2, function(t)
		for _, vn in ipairs(vines) do
			local last = base + Vector3.new(math.cos(vn.a0) * 3, 0, math.sin(vn.a0) * 3)
			for k, sg in ipairs(vn.segs) do
				local u = k / #vn.segs
				if u <= t then
					local a = vn.a0 + u * 7
					local r = 3 - u * 1.6
					local p = base + Vector3.new(math.cos(a) * r, u * 12, math.sin(a) * r)
					sg.Transparency = 0
					sg.CFrame = CFrame.lookAt((last + p) / 2, p)
					sg.Size = Vector3.new(sg.Size.X, sg.Size.Y, (p - last).Magnitude + 0.2)
					last = p
				end
			end
		end
	end, function()
		for _, g in ipairs(list) do
			g:Destroy()
		end
		hideBody(char)
		local top = base + Vector3.new(0, 12, 0)
		flash(top, d.Edge, 14, 0.5)
		shock(base + Vector3.new(0, 0.2, 0), d.Edge, 18, 1)
		shock(top, Color3.fromRGB(255, 160, 210), 14, 1.2, "ringthin")
		emit(top, 120, { Texture = Tex.get("petal"), Color = ColorSequence.new(Color3.fromRGB(255, 170, 215), WHITE), LightEmission = 0.4, Speed = NumberRange.new(12, 26), Drag = 2, Acceleration = Vector3.new(0, -4, 0), Size = nsk({ { 0, 0.9 }, { 1, 0.5 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Lifetime = NumberRange.new(3, 4) })
		emit(top, 60, { Texture = Tex.get("leaf"), Color = ColorSequence.new(d.Edge, d.Blade), LightEmission = 0.2, Speed = NumberRange.new(10, 20), Drag = 2, Acceleration = Vector3.new(0, -5, 0), Size = ns(0.8), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Lifetime = NumberRange.new(3, 4) })
		light(top, d.Edge, 40, 5, 2.5)
		shake(base, 1, 0.5)
		task.delay(2.2, function()
			for _, vn in ipairs(vines) do
				for _, sg in ipairs(vn.segs) do
					tween(sg, 0.8, { Transparency = 1, Size = sg.Size * 0.3 })
					Debris:AddItem(sg, 0.85)
				end
			end
		end)
	end)
end

-- an ice cage closes around them, then explodes into a blizzard
R.IcePrison = function(char, pos, d, s)
	local base = ground(pos)
	local list = Body.Ghosts(char, d.Blade, Enum.Material.Glass)
	local spikes = {}
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		local p = base + Vector3.new(math.cos(a) * 3.2, 0, math.sin(a) * 3.2)
		local sp = part({ Size = Vector3.new(0.9, 0.2, 0.9), CFrame = CFrame.lookAt(p, base), Color = if i % 2 == 0 then d.Blade else WHITE, Material = Enum.Material.Glass, Transparency = 0.15 })
		table.insert(spikes, { p = sp, base = p, a = a })
	end
	animate(0.35, function(t)
		for _, sp in ipairs(spikes) do
			local h = 9 * t
			local lean = CFrame.lookAt(sp.base, base) * CFrame.Angles(math.rad(-25 * t), 0, 0)
			sp.p.Size = Vector3.new(0.9, h + 0.2, 0.9)
			sp.p.CFrame = lean * CFrame.new(0, h / 2, 0)
		end
	end)
	local snowIn = emit(base + Vector3.new(0, 3, 0), 0, { Texture = Tex.get("snowflake"), Color = ColorSequence.new(WHITE), Speed = NumberRange.new(1, 2), Size = ns(0.4), Rotation = NumberRange.new(0, 360), Lifetime = NumberRange.new(1, 1.5) })
	snowIn.Shape = Enum.ParticleEmitterShape.Box
	snowIn.Rate = 40
	snowIn.Enabled = true
	shake(base, 0.6, 0.3)
	task.delay(1.6, function()
		snowIn.Enabled = false
		for _, sp in ipairs(spikes) do
			for _ = 1, 3 do
				chunk(sp.p.Position + Vector3.new(0, rnd(3), 0), 0.6 + math.random() * 0.5, sp.p.Color, Enum.Material.Glass, ((sp.p.Position - base).Unit * 30 + Vector3.new(0, 25, 0)), 3.5)
			end
			sp.p:Destroy()
		end
		for _, g in ipairs(list) do
			g:Destroy()
		end
		bigBoom(pos, d.Blade, WHITE, 1.4)
		local storm = emit(base + Vector3.new(0, 2, 0), 0, { Texture = Tex.get("snowflake"), Color = ColorSequence.new(WHITE, d.Blade), Speed = NumberRange.new(14, 24), Drag = 1.5, Size = nsk({ { 0, 0.8 }, { 1, 0.2 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), Lifetime = NumberRange.new(1.5, 2.5) })
		storm.Rate = 120
		storm.Enabled = true
		task.delay(2.2, function()
			storm.Enabled = false
		end)
		Debris:AddItem(storm.Parent :: Instance, 5)
	end)
	Debris:AddItem(snowIn.Parent :: Instance, 3.2)
end

-- a target locks on, then a laser from orbit
R.OrbitalStrike = function(char, pos, d, s)
	local base = ground(pos) + Vector3.new(0, 0.15, 0)
	emit(CFrame.new(base), 1, { Texture = Tex.get("rune"), Color = ColorSequence.new(Color3.fromRGB(255, 60, 60)), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(0, 0), Speed = NumberRange.new(0.01), Size = nsk({ { 0, 12 }, { 0.5, 6 }, { 1, 5 } }), RotSpeed = NumberRange.new(180), Transparency = nsk({ { 0, 0.1 }, { 0.9, 0.1 }, { 1, 1 } }), Lifetime = NumberRange.new(1.1) })
	for k = 0, 2 do
		task.delay(k * 0.3, flash, base + Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 60, 60), 3, 0.15)
	end
	local list = Body.Ghosts(char)
	task.delay(1, function()
		skyBeam(pos, d.Edge, 1, 0.12, 400)
		task.delay(0.12, function()
			skyBeam(pos, d.Edge, 9, 1.3, 400)
			for _, g in ipairs(list) do
				tween(g, 0.4, { Color = WHITE, Transparency = 1, Size = g.Size * 0.2 })
				Debris:AddItem(g, 0.45)
			end
			hideBody(char)
			shake(base, 1.4, 1.3)
			task.delay(1.3, bigBoom, base + Vector3.new(0, 1, 0), d.Edge, d.Blade, 1.6)
		end)
	end)
end

-- EXCLUSIVE: Limis Katana - "Violet Requiem" ---------------------------------------------------
-- time stops (the world turns lilac), three rune circles lock them in place, eight ghost katanas
-- appear in the air and fire into them one by one, then a giant Limis Katana slashes straight
-- through, a crescent moon flashes and everything bursts into purple butterflies and petals.
local function spectral(handle, color)
	for _, x in ipairs(handle:GetDescendants()) do
		if x:IsA("BasePart") and x.Name ~= "Handle" and x.Transparency < 1 then
			x.Material = Enum.Material.Neon
			x.Color = if x.Name == "Edge" or x.Name == "Gem" then WHITE else color
			x.Transparency = 0.15
		end
	end
end

R.Limis = function(char, pos, d, s, def)
	local base = ground(pos)
	local purple, lav = d.Blade, d.Edge
	local cam = workspace.CurrentCamera
	local Lighting = game:GetService("Lighting")
	-- 1. time stops
	local cc
	if cam and (cam.CFrame.Position - pos).Magnitude < 170 then
		local old = Lighting:FindFirstChild("LimisTint")
		if old then
			old:Destroy()
		end
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "LimisTint"
		cc.Parent = Lighting
		tween(cc, 0.35, { TintColor = Color3.fromRGB(226, 196, 255), Saturation = -0.55, Contrast = 0.18 })
	end
	local list = Body.Ghosts(char, purple, Enum.Material.Glass)
	for _, g in ipairs(list) do
		g.Transparency = 0.3
	end
	for k, h in ipairs({ 0.15, 3.2, 6.4 }) do
		local size = if k == 1 then 15 else 8
		emit(CFrame.new(base + Vector3.new(0, h, 0)), 1, {
			Texture = Tex.get("rune"),
			Color = ColorSequence.new(if k == 2 then lav else purple),
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(0, 0),
			Speed = NumberRange.new(0.01),
			Size = nsk({ { 0, 0 }, { 0.1, size }, { 0.88, size }, { 1, 0 } }),
			RotSpeed = NumberRange.new(if k == 2 then -160 else 140),
			Transparency = nsk({ { 0, 0.05 }, { 0.85, 0.15 }, { 1, 1 } }),
			Lifetime = NumberRange.new(2.9),
		})
	end
	light(base + Vector3.new(0, 4, 0), lav, 45, 5, 3.6)
	-- butterflies drawn in from all around
	local holder = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(22, 22, 22), Position = pos, Transparency = 1 })
	local swirl = Instance.new("ParticleEmitter")
	swirl.Texture = Tex.get("butterfly")
	swirl.Color = ColorSequence.new(lav, purple)
	swirl.LightEmission = 0.8
	swirl.LightInfluence = 0
	swirl.Shape = Enum.ParticleEmitterShape.Sphere
	swirl.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	swirl.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	swirl.Speed = NumberRange.new(5, 8)
	swirl.Rate = 45
	swirl.Size = nsk({ { 0, 0 }, { 0.2, 0.9 }, { 1, 0.4 } })
	swirl.RotSpeed = NumberRange.new(-90, 90)
	swirl.Lifetime = NumberRange.new(1.2, 1.6)
	swirl.Parent = holder
	task.delay(2.1, function()
		swirl.Enabled = false
	end)
	Debris:AddItem(holder, 4)
	shake(pos, 0.4, 0.5)

	-- 2. eight ghost katanas appear in a ring and fire one after another
	task.delay(0.6, function()
		local blades = {}
		for i = 1, 8 do
			local a = i / 8 * math.pi * 2
			local p = pos + Vector3.new(math.cos(a) * 10, 5.5 + (i % 2) * 2.5, math.sin(a) * 10)
			local ok, h = pcall(SwordModel.build, def, 1.1)
			if ok and h then
				strip(h)
				spectral(h, if i % 2 == 0 then lav else purple)
				local dir = (pos - p).Unit
				SwordModel.place(h, CFrame.lookAt(p, p - dir))
				table.insert(blades, { h = h, p = p, dir = dir })
				task.delay(i * 0.04, flash, p, lav, 2.5, 0.2)
			end
		end
		for i, b in ipairs(blades) do
			task.delay(0.55 + i * 0.09, function()
				local stop = pos - b.dir * 2.4
				animate(0.13, function(t)
					local q = b.p:Lerp(stop, t * t)
					SwordModel.place(b.h, CFrame.lookAt(q, q - b.dir))
				end, function()
					sparks(pos, { lav, WHITE }, 10, 28, 0.5, 5)
					emit(pos, 6, { Texture = Tex.get("shard"), Color = ColorSequence.new(lav, WHITE), Speed = NumberRange.new(8, 16), Drag = 4, Size = nsk({ { 0, 0.5 }, { 1, 0 } }), Rotation = NumberRange.new(0, 360), Lifetime = NumberRange.new(0.3, 0.6) })
					shake(pos, 0.25, 0.12)
				end)
			end)
		end
		task.delay(1.95, function()
			for _, b in ipairs(blades) do
				fadeModel(b.h, 0.3)
			end
		end)
	end)

	-- 3. a giant Limis Katana slashes straight through
	task.delay(2.05, function()
		local ok, big = pcall(SwordModel.build, def, 5)
		if not ok or not big then
			return
		end
		strip(big)
		spectral(big, purple)
		local camPos = if cam then cam.CFrame.Position else pos + Vector3.new(0, 10, 30)
		local f = Vector3.new(camPos.X - pos.X, 0, camPos.Z - pos.Z)
		f = if f.Magnitude < 0.1 then Vector3.new(0, 0, 1) else f.Unit
		local frame = CFrame.lookAt(pos, pos + f) -- -Z towards the camera, X to the right, Y up
		local hilt = pos + frame.RightVector * -7 + Vector3.new(0, 8, 0)
		local function at(ang)
			local w = frame:VectorToWorldSpace(Vector3.new(math.cos(ang), math.sin(ang), 0))
			return CFrame.lookAt(hilt, hilt - w, f)
		end
		SwordModel.place(big, at(math.rad(40)))
		flash(hilt, lav, 6, 0.25)
		animate(0.3, function(t)
			SwordModel.place(big, at(math.rad(40 - 135 * (t ^ 0.55))))
		end, function()
			-- the cut
			for _, g in ipairs(list) do
				g:Destroy()
			end
			if cc then
				cc.Brightness = 0.45
				tween(cc, 1.4, { TintColor = Color3.new(1, 1, 1), Saturation = 0, Contrast = 0, Brightness = 0 })
				Debris:AddItem(cc, 1.5)
			end
			for k, rot in ipairs({ -38, 52 }) do
				task.delay((k - 1) * 0.06, function()
					emit(pos + Vector3.new(0, 1, 0), 1, { Texture = Tex.get("slash"), Color = ColorSequence.new(WHITE, lav), Size = nsk({ { 0, 8 }, { 0.35, 24 }, { 1, 26 } }), Rotation = NumberRange.new(rot), Transparency = nsk({ { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } }), Lifetime = NumberRange.new(0.55), ZOffset = 3 })
				end)
			end
			emit(pos + Vector3.new(0, 9, 0), 1, { Texture = Tex.get("crescent"), Color = ColorSequence.new(WHITE, lav), Size = nsk({ { 0, 3 }, { 0.15, 13 }, { 0.8, 14 }, { 1, 16 } }), Rotation = NumberRange.new(-20), RotSpeed = NumberRange.new(8), Transparency = nsk({ { 0, 0 }, { 0.75, 0.1 }, { 1, 1 } }), Lifetime = NumberRange.new(2.8) })
			Body.Shatter(char, pos, { Blade = purple, Edge = lav }, s, Enum.Material.Neon)
			Body.Cubes(char, pos, { Blade = purple, Edge = lav }, s)
			bigBoom(pos, lav, purple, 1.8)
			skyBeam(pos, purple, 8, 1.3)
			for k = 0, 3 do
				task.delay(k * 0.15, shock, base + Vector3.new(0, 0.25, 0), if k % 2 == 0 then lav else WHITE, 10 + k * 6, 0.9)
			end
			-- butterfly and petal storm that lingers
			emit(pos + Vector3.new(0, 2, 0), 140, { Texture = Tex.get("butterfly"), Color = ColorSequence.new(lav, purple), LightEmission = 0.8, Speed = NumberRange.new(10, 24), Drag = 2.2, Acceleration = Vector3.new(0, 2.5, 0), Size = nsk({ { 0, 0.4 }, { 0.2, 1.1 }, { 0.85, 0.9 }, { 1, 0 } }), Rotation = NumberRange.new(-40, 40), RotSpeed = NumberRange.new(-80, 80), Transparency = nsk({ { 0, 0 }, { 0.85, 0.05 }, { 1, 1 } }), Lifetime = NumberRange.new(3.5, 5) })
			emit(pos + Vector3.new(0, 2, 0), 90, { Texture = Tex.get("petal"), Color = ColorSequence.new(Color3.fromRGB(235, 190, 255), purple), LightEmission = 0.4, Speed = NumberRange.new(12, 26), Drag = 2, Acceleration = Vector3.new(0, -3, 0), Size = nsk({ { 0, 0.8 }, { 1, 0.4 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Lifetime = NumberRange.new(3, 4.5) })
			emit(base + Vector3.new(0, 0.2, 0), 1, { Texture = Tex.get("rune"), Color = ColorSequence.new(lav), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(0, 0), Speed = NumberRange.new(0.01), Size = nsk({ { 0, 20 }, { 1, 24 } }), RotSpeed = NumberRange.new(30), Transparency = nsk({ { 0, 0.2 }, { 0.8, 0.4 }, { 1, 1 } }), Lifetime = NumberRange.new(4.5) })
			lingerSmoke(base + Vector3.new(0, 1, 0), purple, 3.5, 3)
			shake(pos, 2.2, 0.9)
			-- the giant blade drops into the ground and fades
			local endCf = at(math.rad(-95))
			animate(0.25, function(t)
				SwordModel.place(big, endCf + Vector3.new(0, -t * 3, 0))
			end, function()
				task.delay(2.2, fadeModel, big, 0.8)
			end)
		end)
	end)
end

-- EXCLUSIVE: ENVY - "Green-Eyed Monster" -----------------------------------------------------------
-- the world goes dark green, green lightning crackles, a giant eye opens high up to the side and stares
-- them down, chains of green energy lift them into the air, the eye charges and fires a laser through
-- them, crushes them into a black orb, swallows it and blinks shut, then the ground erupts.
R.Envy = function(char, pos, d, s, def)
	local base = ground(pos)
	local green, dark = d.Edge, Color3.fromRGB(8, 14, 10)
	local cam = workspace.CurrentCamera
	local Lighting = game:GetService("Lighting")
	-- 1. darkness
	local cc
	if cam and (cam.CFrame.Position - pos).Magnitude < 170 then
		local old = Lighting:FindFirstChild("EnvyTint")
		if old then
			old:Destroy()
		end
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "EnvyTint"
		cc.Parent = Lighting
		tween(cc, 0.4, { TintColor = Color3.fromRGB(170, 235, 185), Saturation = -0.6, Contrast = 0.3, Brightness = -0.18 })
	end
	local list = Body.Ghosts(char, dark, Enum.Material.SmoothPlastic)
	local starts = {}
	for i, g in ipairs(list) do
		starts[i] = g.CFrame
		local glow = Instance.new("ParticleEmitter")
		glow.Texture = Tex.get("flame")
		glow.Color = ColorSequence.new(green, Color3.fromRGB(10, 60, 25))
		glow.LightEmission = 1
		glow.LightInfluence = 0
		glow.Shape = Enum.ParticleEmitterShape.Box
		glow.Rate = 14
		glow.Speed = NumberRange.new(0.5, 1.5)
		glow.Acceleration = Vector3.new(0, 4, 0)
		glow.Size = nsk({ { 0, 0.5 }, { 1, 0 } })
		glow.Lifetime = NumberRange.new(0.4, 0.7)
		glow.Parent = g
	end
	-- green lightning crackling around them
	for k = 1, 6 do
		task.delay(k * 0.18, function()
			local a = math.random() * math.pi * 2
			local from = pos + Vector3.new(math.cos(a) * 7, math.random() * 5, math.sin(a) * 7)
			local last = from
			for i = 1, 5 do
				local nx = from:Lerp(pos, i / 5) + (if i < 5 then Vector3.new(rnd(1.2), rnd(1.2), rnd(1.2)) else Vector3.zero)
				local sg = part({ Size = Vector3.new(0.18, 0.18, (nx - last).Magnitude), CFrame = CFrame.lookAt((last + nx) / 2, nx), Color = if i % 2 == 0 then WHITE else green })
				tween(sg, 0.25, { Transparency = 1 })
				Debris:AddItem(sg, 0.3)
				last = nx
			end
		end)
	end
	shock(base + Vector3.new(0, 0.15, 0), green, 9, 1.6, "rune")
	shake(pos, 0.5, 0.6)

	-- 2. the eye tears open in the sky
	local camPos = if cam then cam.CFrame.Position else pos + Vector3.new(0, 10, 30)
	-- off to the side and high up, so you see it side-on
	local look = Vector3.new(pos.X - camPos.X, 0, pos.Z - camPos.Z)
	look = if look.Magnitude < 0.1 then Vector3.new(0, 0, -1) else look.Unit
	local side = Vector3.new(-look.Z, 0, look.X)
	local eyePos = pos + side * 26 + look * 6 + Vector3.new(0, 26, 0)
	local R0 = 11 -- eye radius
	local function face(p, target)
		return CFrame.lookAt(p, target) * CFrame.Angles(0, math.rad(90), 0) -- cylinder axis (X) towards target
	end
	local eyeCf = face(eyePos, pos)
	local rim = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, R0 * 2 + 2.4, R0 * 2 + 2.4), CFrame = eyeCf * CFrame.new(-0.3, 0, 0), Color = green, Transparency = 0.2 })
	local sclera = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, R0 * 2, R0 * 2), CFrame = eyeCf, Color = Color3.fromRGB(230, 240, 225), Material = Enum.Material.SmoothPlastic })
	local iris = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, R0 * 1.1, R0 * 1.1), CFrame = eyeCf * CFrame.new(0.1, 0, 0), Color = green })
	local pupil = part({ Size = Vector3.new(0.8, R0 * 0.95, R0 * 0.22), CFrame = eyeCf * CFrame.new(0.2, 0, 0), Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
	local eyeParts = { rim, sclera, iris, pupil }
	local full = {}
	for _, p in ipairs(eyeParts) do
		full[p] = p.Size
		p.Size = Vector3.new(p.Size.X, 0.05, 0.05)
		p.Transparency = 1
	end
	local veins = emit(eyePos, 0, { Texture = Tex.get("bolt"), Color = ColorSequence.new(green), Size = nsk({ { 0, 3 }, { 1, 0 } }), Rotation = NumberRange.new(0, 360), Lifetime = NumberRange.new(0.15, 0.3) })
	veins.Shape = Enum.ParticleEmitterShape.Disc
	veins.Rate = 30
	task.delay(0.5, function()
		veins.Enabled = true
		flash(eyePos, green, 18, 0.4)
		for _, p in ipairs(eyeParts) do
			p.Transparency = if p == rim then 0.2 else 0
			tween(p, 0.45, { Size = full[p] }, Enum.EasingStyle.Back)
		end
		shake(pos, 0.9, 0.5)
	end)
	light(eyePos, green, 60, 6, 5)

	-- 3. chains of green energy lift them into the air
	task.delay(1.1, function()
		for c = 1, 4 do
			local a = c / 4 * math.pi * 2 + 0.4
			local anchor = base + Vector3.new(math.cos(a) * 9, 0.3, math.sin(a) * 9)
			local links = {}
			for i = 1, 9 do
				table.insert(links, part({ Size = Vector3.new(0.35, 0.9, 1.4), Color = if i % 2 == 0 then green else Color3.fromRGB(30, 140, 70), Transparency = 1 }))
			end
			local lift = pos + Vector3.new(0, 8, 0)
			animate(3.2, function(t)
				local target = pos:Lerp(lift, math.min(1, t * 2.2))
				for i, l in ipairs(links) do
					local u = i / #links
					if u <= t * 4 then
						local p0 = anchor:Lerp(target, (i - 1) / #links)
						local p1 = anchor:Lerp(target, u)
						l.Transparency = 0
						l.CFrame = CFrame.lookAt(p0:Lerp(p1, 0.5), p1) * CFrame.Angles(0, 0, if i % 2 == 0 then math.rad(90) else 0)
					end
				end
			end, function()
				for _, l in ipairs(links) do
					tween(l, 0.3, { Transparency = 1 })
					Debris:AddItem(l, 0.35)
				end
			end)
		end
		animate(1, function(t)
			for i, g in ipairs(list) do
				if g.Parent then
					g.CFrame = (starts[i] + Vector3.new(0, t * 8, 0)) * CFrame.Angles(0, t * 1.2, t * 0.3)
				end
			end
		end)
	end)

	-- 4. the eye charges and fires
	local center = pos + Vector3.new(0, 8, 0)
	task.delay(2.1, function()
		local pull = emit(eyePos, 0, { Texture = Tex.get("glow"), Color = ColorSequence.new(WHITE, green), Size = nsk({ { 0, 2 }, { 1, 0 } }), Lifetime = NumberRange.new(0.3, 0.4), Speed = NumberRange.new(0) })
		pull.Shape = Enum.ParticleEmitterShape.Disc
		pull.Rate = 90
		pull.Enabled = true
		tween(pupil, 0.5, { Size = Vector3.new(0.8, R0 * 0.95, R0 * 0.08) })
		task.delay(0.55, function()
			pull.Enabled = false
			Debris:AddItem(pull.Parent :: Instance, 1)
			local dir = (center - eyePos)
			local len = dir.Magnitude
			local beam = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, 0.3, 0.3), CFrame = CFrame.lookAt(eyePos:Lerp(center, 0.5), center) * CFrame.Angles(0, math.rad(90), 0), Color = green })
			local core = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, 0.15, 0.15), CFrame = beam.CFrame, Color = WHITE })
			tween(beam, 0.1, { Size = Vector3.new(len, 3.6, 3.6) })
			tween(core, 0.1, { Size = Vector3.new(len, 1.5, 1.5) })
			local burn = emit(center, 0, { Texture = Tex.get("spark4"), Color = ColorSequence.new(WHITE, green), Speed = NumberRange.new(12, 24), Drag = 3, Size = nsk({ { 0, 0.8 }, { 1, 0 } }), Lifetime = NumberRange.new(0.4, 0.7) })
			burn.Rate = 150
			burn.Enabled = true
			for _, g in ipairs(list) do
				g.Material = Enum.Material.Neon
				tween(g, 0.9, { Color = green })
			end
			shake(pos, 1.5, 1)
			task.delay(1, function()
				burn.Enabled = false
				Debris:AddItem(burn.Parent :: Instance, 1)
				tween(beam, 0.25, { Size = Vector3.new(len, 0.05, 0.05), Transparency = 1 })
				tween(core, 0.2, { Size = Vector3.new(len, 0.02, 0.02), Transparency = 1 })
				Debris:AddItem(beam, 0.3)
				Debris:AddItem(core, 0.3)
				-- 5. crushed into a black orb, pulled into the eye
				local orb = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), Position = center, Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
				for _, g in ipairs(list) do
					tween(g, 0.3, { CFrame = CFrame.new(center), Size = Vector3.new(0.1, 0.1, 0.1) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
					Debris:AddItem(g, 0.32)
				end
				flash(center, green, 9, 0.3)
				task.delay(0.35, function()
					tween(orb, 0.45, { Position = eyePos, Size = Vector3.new(1, 1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					Debris:AddItem(orb, 0.5)
				end)
				task.delay(0.8, function()
					-- the eye snaps shut and fades
					veins.Enabled = false
					Debris:AddItem(veins.Parent :: Instance, 1)
					flash(eyePos, green, 20, 0.4)
					for _, p in ipairs(eyeParts) do
						tween(p, 0.25, { Size = Vector3.new(p.Size.X, 0.05, 0.05), Transparency = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
						Debris:AddItem(p, 0.3)
					end
					-- 6. the ground erupts
					task.delay(0.15, function()
						if cc then
							cc.Brightness = 0.3
							tween(cc, 1.4, { TintColor = Color3.new(1, 1, 1), Saturation = 0, Contrast = 0, Brightness = 0 })
							Debris:AddItem(cc, 1.5)
						end
						Body.Cubes(char, pos, { Blade = dark, Edge = green }, s)
						bigBoom(base + Vector3.new(0, 1, 0), green, dark, 2)
						skyBeam(pos, green, 10, 1)
						for k = 0, 3 do
							task.delay(k * 0.14, shock, base + Vector3.new(0, 0.25, 0), if k % 2 == 0 then green else WHITE, 12 + k * 7, 1)
						end
						-- a ring of green fire that keeps burning for a few seconds
						for k = 1, 14 do
							local a = k / 14 * math.pi * 2
							local f = emit(base + Vector3.new(math.cos(a) * 9, 0.3, math.sin(a) * 9), 0, { Texture = Tex.get("flame"), Color = ColorSequence.new(green, Color3.fromRGB(10, 60, 25)), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(8, 8), Speed = NumberRange.new(5, 9), Size = nsk({ { 0, 2.2 }, { 1, 0 } }), Lifetime = NumberRange.new(0.5, 0.9) })
							f.Rate = 25
							f.Enabled = true
							task.delay(3.5, function()
								f.Enabled = false
							end)
							Debris:AddItem(f.Parent :: Instance, 4.6)
						end
						emit(base + Vector3.new(0, 2, 0), 70, { Texture = Tex.get("embers"), Color = ColorSequence.new(green, WHITE), Speed = NumberRange.new(10, 22), Drag = 1.5, Acceleration = Vector3.new(0, 6, 0), Size = nsk({ { 0, 0.5 }, { 1, 0 } }), Lifetime = NumberRange.new(2, 3.5) })
						lingerSmoke(base + Vector3.new(0, 1, 0), Color3.fromRGB(12, 30, 18), 4, 3.5)
						shake(pos, 2.4, 1)
					end)
				end)
			end)
		end)
	end)
	local _ = def
end

R.Poof = function(char, pos, d, s)
	smoke(pos, Color3.fromRGB(235, 235, 240), 14, 2.5, 1)
	flash(pos, WHITE, 3, 0.2)
	hideBody(char)
	local _ = d
end

-- shared bits for the newer exclusives ----------------------------------------------------------
local Lighting = game:GetService("Lighting")

-- screen tint for anyone close by; returns the effect (or nil) and a function that fades it away
local function screenTint(name, pos, goal, t)
	local cam = workspace.CurrentCamera
	if not cam or (cam.CFrame.Position - pos).Magnitude > 170 then
		return nil, function() end
	end
	local old = Lighting:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = name
	cc.Parent = Lighting
	tween(cc, t or 0.25, goal)
	return cc, function(fade)
		if cc.Parent then
			tween(cc, fade or 1, { TintColor = WHITE, Saturation = 0, Contrast = 0, Brightness = 0 })
			Debris:AddItem(cc, (fade or 1) + 0.1)
		end
	end
end

-- flat ritual circle on the ground (decal), grows in while spinning
local function sigilAt(base, size, color, spin, life)
	local p = part({ Size = Vector3.new(0.5, 0.05, 0.5), CFrame = CFrame.new(base + Vector3.new(0, 0.07, 0)), Transparency = 1 })
	local dc = Instance.new("Decal")
	dc.Face = Enum.NormalId.Top
	dc.Texture = Tex.get("sigil")
	dc.Color3 = color
	dc.Transparency = 0.05
	dc.Parent = p
	local t0 = os.clock()
	animate(life, function(t)
		local grow = math.min((os.clock() - t0) / 0.55, 1)
		local k = 1 - (1 - grow) ^ 3
		local sz = 0.5 + (size - 0.5) * k
		p.Size = Vector3.new(sz, 0.05, sz)
		p.CFrame = CFrame.new(base + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, (os.clock() - t0) * (spin or 0.6), 0)
		if t > 0.75 then
			dc.Transparency = 0.05 + (t - 0.75) / 0.25 * 0.95
		end
	end, function()
		p:Destroy()
	end)
	return p
end

-- red specks splattered on the floor
local function splatter(base, color, n, radius, life)
	for _ = 1, n do
		local sz = 0.3 + math.random() * 0.9
		local a, r = math.random() * math.pi * 2, math.random() * radius
		local sp = part({ Size = Vector3.new(sz, 0.03, sz * (0.6 + math.random() * 0.6)), CFrame = CFrame.new(base + Vector3.new(math.cos(a) * r, 0.05, math.sin(a) * r)) * CFrame.Angles(0, math.random() * 6, 0), Color = color, Material = Enum.Material.SmoothPlastic })
		task.delay(life * (0.7 + math.random() * 0.3), function()
			tween(sp, 0.8, { Transparency = 1 })
		end)
		Debris:AddItem(sp, life + 1)
	end
end

-- a burst of solid cubes (the blocky debris in the reference)
local function cubeBurst(pos, colors, n, speed, up, size, life)
	for _ = 1, n do
		local dir = Vector3.new(rnd(1), 0, rnd(1))
		dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(1, 0, 0)
		local col = colors[math.random(#colors)]
		chunk(pos + Vector3.new(rnd(0.6), rnd(0.6), rnd(0.6)), (size or 0.55) * (0.6 + math.random() * 0.8), col, Enum.Material.SmoothPlastic, dir * speed * (0.4 + math.random() * 0.8) + Vector3.new(0, up * (0.6 + math.random() * 0.7), 0), life or 3)
	end
end

-- EXCLUSIVE: Gravebringer - "Last Rites" --------------------------------------------------------
-- the screen flashes blood red, a black ritual circle burns into the floor, white crosses burst out
-- of the ground around them throwing up black blocks, their body turns black and rises, then blows
-- apart into black cubes and the crosses are flung away spinning.
R.LastRites = function(char, pos, d, s)
	local base = ground(pos)
	local black, blood = Color3.fromRGB(14, 12, 14), Color3.fromRGB(150, 12, 20)
	local _, untint = screenTint("RitesTint", pos, { TintColor = Color3.fromRGB(255, 150, 155), Saturation = -0.25, Contrast = 0.3, Brightness = -0.05 }, 0.12)
	flash(pos, Color3.fromRGB(255, 40, 50), 10, 0.4)
	shake(pos, 1.2, 0.4)
	local body = Body.Ghosts(char, black, Enum.Material.SmoothPlastic)
	sigilAt(base, 22, black, 0.5, 5.2)
	splatter(base, blood, 22, 8, 5)
	cubeBurst(pos, { black, black, blood }, 14, 14, 16, 0.5, 2.5)

	-- crosses burst out of the ground one after another
	local crosses = {}
	local n = 6
	for i = 1, n do
		task.delay(0.25 + i * 0.12, function()
			local a = (i / n) * math.pi * 2 + rnd(0.2)
			local r = 4.6 + math.random() * 1.4
			local at = base + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local h = 5.5 + math.random() * 1.5
			local model = Instance.new("Model")
			local post = part({ Size = Vector3.new(0.75, h, 0.75), Color = Color3.fromRGB(245, 245, 248), Material = Enum.Material.SmoothPlastic, CastShadow = true, CanCollide = true })
			local arm = part({ Size = Vector3.new(h * 0.55, 0.75, 0.75), Color = Color3.fromRGB(245, 245, 248), Material = Enum.Material.SmoothPlastic, CastShadow = true, CanCollide = true })
			post.Parent = model
			arm.Parent = model
			model.PrimaryPart = post
			model.Parent = FX
			local face = CFrame.lookAt(at, Vector3.new(base.X, at.Y, base.Z)) * CFrame.Angles(rnd(0.25), 0, rnd(0.25))
			local function place(cf)
				post.CFrame = cf
				arm.CFrame = cf * CFrame.new(0, h * 0.22, 0)
			end
			local from = face * CFrame.new(0, -h / 2 - 0.5, 0)
			local to = face * CFrame.new(0, h / 2 - 0.4, 0)
			place(from)
			animate(0.28, function(t)
				local k = 1 - (1 - t) ^ 3
				place(from:Lerp(to, k))
			end)
			cubeBurst(at + Vector3.new(0, 0.5, 0), { black, black, Color3.fromRGB(60, 55, 58) }, 9, 10, 22, 0.55, 2.6)
			shock(at + Vector3.new(0, 0.15, 0), black, 3, 0.5)
			shake(pos, 0.5, 0.15)
			table.insert(crosses, { model = model, post = post, arm = arm, at = at })
		end)
	end

	-- the body rises, trembling
	local starts = {}
	for i, g in ipairs(body) do
		starts[i] = g.CFrame
	end
	task.delay(0.9, function()
		animate(1.2, function(t)
			local lift = Vector3.new(0, 2.4 * (1 - (1 - t) ^ 2), 0)
			for i, g in ipairs(body) do
				g.CFrame = starts[i] + lift + Vector3.new(rnd(0.08 * t), rnd(0.08 * t), rnd(0.08 * t))
			end
		end)
	end)

	-- the burst
	task.delay(2.2, function()
		local center = pos + Vector3.new(0, 2.4, 0)
		flash(center, WHITE, 9, 0.25)
		task.delay(0.06, flash, center, Color3.fromRGB(255, 30, 40), 14, 0.5)
		shake(pos, 2.4, 0.6)
		for _, g in ipairs(body) do
			local count = math.clamp(math.floor(g.Size.Magnitude * 2.2), 3, 9)
			for _ = 1, count do
				local at = g.CFrame * Vector3.new(rnd(g.Size.X / 2), rnd(g.Size.Y / 2), rnd(g.Size.Z / 2))
				local dir = (at - center)
				dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 1, 0)
				chunk(at, 0.4 + math.random() * 0.45, if math.random() < 0.2 then blood else black, Enum.Material.SmoothPlastic, dir * (22 + math.random() * 18) + Vector3.new(0, 16, 0), 3.2 + math.random())
			end
			g:Destroy()
		end
		cubeBurst(center, { black, black, blood }, 30, 30, 26, 0.6, 3.4)
		for k = 0, 2 do
			task.delay(k * 0.09, shock, base + Vector3.new(0, 0.2, 0), if k == 1 then blood else black, 9 + k * 5, 0.7 + k * 0.15)
		end
		-- fling the crosses
		for _, c in ipairs(crosses) do
			local w = Instance.new("WeldConstraint")
			w.Part0 = c.post
			w.Part1 = c.arm
			w.Parent = c.post
			c.post.CanCollide = false -- don't knock anyone around
			c.arm.CanCollide = false
			c.post.Anchored = false
			c.arm.Anchored = false
			local out = (c.at - base)
			out = if out.Magnitude > 0.01 then out.Unit else Vector3.new(1, 0, 0)
			c.post.AssemblyLinearVelocity = out * (26 + math.random() * 14) + Vector3.new(0, 34 + math.random() * 14, 0)
			c.post.AssemblyAngularVelocity = Vector3.new(rnd(10), rnd(10), rnd(10))
			task.delay(2.6, function()
				for _, p in ipairs({ c.post, c.arm }) do
					if p.Parent then
						p.Anchored = true
						tween(p, 0.5, { Transparency = 1, Size = p.Size * 0.4 })
					end
				end
			end)
			Debris:AddItem(c.model, 3.3)
		end
		lingerSmoke(base + Vector3.new(0, 1, 0), Color3.fromRGB(20, 18, 20), 3, 2.2)
	end)
	task.delay(4.4, untint, 1.2)
end

-- EXCLUSIVE: Bloodmoon - "Crimson Eclipse" -----------------------------------------------------
-- the world turns deep red and a black eclipse opens in the sky above them; they float up towards
-- it, blood spikes erupt from the floor and skewer them, their body breaks into red and black cubes
-- that get sucked into the eclipse, which collapses and slams a red shockwave across the ground.
R.Eclipse = function(char, pos, d, s)
	local base = ground(pos)
	local red, dark, black = Color3.fromRGB(255, 40, 46), Color3.fromRGB(110, 4, 12), Color3.fromRGB(10, 6, 8)
	local _, untint = screenTint("EclipseTint", pos, { TintColor = Color3.fromRGB(255, 120, 120), Saturation = -0.35, Contrast = 0.4, Brightness = -0.22 }, 0.5)
	shake(pos, 0.8, 0.4)
	local body = Body.Ghosts(char, Color3.fromRGB(40, 6, 10), Enum.Material.SmoothPlastic)
	local sky = pos + Vector3.new(0, 17, 0)

	-- the eclipse: a black core inside a glowing red shell, with a ring and drifting red flares
	local shell = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(sky), Color = red, Transparency = 0.45 })
	local core = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(sky), Color = black, Material = Enum.Material.SmoothPlastic })
	local ring = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 0.2, 0.2), CFrame = CFrame.new(sky) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(math.rad(20), 0, 0), Color = red, Transparency = 0.2 })
	tween(shell, 0.7, { Size = Vector3.new(10, 10, 10) }, Enum.EasingStyle.Back)
	tween(core, 0.7, { Size = Vector3.new(8.6, 8.6, 8.6) }, Enum.EasingStyle.Back)
	tween(ring, 0.8, { Size = Vector3.new(0.15, 15, 15) }, Enum.EasingStyle.Back)
	light(sky, red, 40, 4, 3.6)
	local flares = emit(sky, 0, { Texture = Tex.get("flare"), Color = ColorSequence.new(red, dark), Speed = NumberRange.new(3, 6), Size = nsk({ { 0, 1.5 }, { 1, 0 } }), Lifetime = NumberRange.new(0.8, 1.2), Rotation = NumberRange.new(0, 360) })
	flares.Rate = 30
	flares.Enabled = true
	local spinT0 = os.clock()
	animate(3.3, function()
		ring.CFrame = CFrame.new(sky) * CFrame.Angles(0, (os.clock() - spinT0) * 1.4, 0) * CFrame.Angles(math.rad(20), 0, math.rad(90))
	end)

	-- they float up
	local starts = {}
	for i, g in ipairs(body) do
		starts[i] = g.CFrame
	end
	local liftTo = 7
	animate(1.8, function(t)
		local k = 1 - (1 - t) ^ 2
		for i, g in ipairs(body) do
			g.CFrame = (starts[i] + Vector3.new(0, liftTo * k, 0)) * CFrame.Angles(0, k * 0.8, 0)
		end
	end)
	emit(pos, 30, { Texture = Tex.get("smoke"), Color = ColorSequence.new(dark), Speed = NumberRange.new(1, 3), Acceleration = Vector3.new(0, 4, 0), Size = nsk({ { 0, 1 }, { 1, 3 } }), Transparency = nsk({ { 0, 0.4 }, { 1, 1 } }), Lifetime = NumberRange.new(1.2, 1.8) })

	-- blood spikes erupt in a ring and stab inwards
	local target = pos + Vector3.new(0, liftTo, 0)
	local spikes = {}
	for i = 1, 9 do
		task.delay(0.6 + i * 0.07, function()
			local a = i / 9 * math.pi * 2
			local at = base + Vector3.new(math.cos(a) * 7.5, 0, math.sin(a) * 7.5)
			local len = (target - at).Magnitude - 0.6
			local spike = part({ Size = Vector3.new(0.9, 0.9, 0.1), Color = dark, Material = Enum.Material.SmoothPlastic, CastShadow = true })
			local tip = part({ Size = Vector3.new(0.5, 0.5, 1.4), Color = red })
			local look = CFrame.lookAt(at, target)
			animate(0.22, function(t)
				local L = len * (1 - (1 - t) ^ 3)
				spike.Size = Vector3.new(0.9, 0.9, math.max(L, 0.1))
				spike.CFrame = look * CFrame.new(0, 0, -L / 2)
				tip.CFrame = look * CFrame.new(0, 0, -L - 0.5)
			end)
			cubeBurst(at, { dark, black }, 6, 8, 14, 0.5, 2.2)
			shake(pos, 0.4, 0.12)
			table.insert(spikes, { spike, tip })
		end)
	end

	-- skewered: body shatters, the cubes get pulled into the eclipse
	task.delay(1.75, function()
		flash(target, red, 12, 0.45)
		shake(pos, 2, 0.5)
		local cubes = {}
		for _, g in ipairs(body) do
			local count = math.clamp(math.floor(g.Size.Magnitude * 2), 3, 8)
			for _ = 1, count do
				local at = g.CFrame * Vector3.new(rnd(g.Size.X / 2), rnd(g.Size.Y / 2), rnd(g.Size.Z / 2))
				local sz = 0.35 + math.random() * 0.4
				local c = part({ Size = Vector3.new(sz, sz, sz), CFrame = CFrame.new(at) * CFrame.Angles(rnd(3), rnd(3), rnd(3)), Color = if math.random() < 0.5 then red else black, Material = if math.random() < 0.5 then Enum.Material.Neon else Enum.Material.SmoothPlastic })
				table.insert(cubes, { c = c, from = at, out = at + (at - target).Unit * (2 + math.random() * 2), rot = Vector3.new(rnd(8), rnd(8), rnd(8)) })
			end
			g:Destroy()
		end
		local t0 = os.clock()
		animate(1.4, function(t)
			for _, e in ipairs(cubes) do
				local p
				if t < 0.3 then
					p = e.from:Lerp(e.out, 1 - (1 - t / 0.3) ^ 2)
				else
					local k = ((t - 0.3) / 0.7) ^ 2
					p = e.out:Lerp(sky, k)
					e.c.Size = e.c.Size:Lerp(Vector3.new(0.05, 0.05, 0.05), k * 0.15)
				end
				local el = os.clock() - t0
				e.c.CFrame = CFrame.new(p) * CFrame.Angles(e.rot.X * el, e.rot.Y * el, e.rot.Z * el)
			end
		end, function()
			for _, e in ipairs(cubes) do
				e.c:Destroy()
			end
		end)
	end)

	-- the eclipse collapses and slams the ground
	task.delay(3.3, function()
		flares.Enabled = false
		tween(shell, 0.3, { Size = Vector3.new(0.2, 0.2, 0.2) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		tween(core, 0.3, { Size = Vector3.new(0.2, 0.2, 0.2) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		tween(ring, 0.3, { Size = Vector3.new(0.15, 0.2, 0.2), Transparency = 1 })
		task.delay(0.32, function()
			shell:Destroy()
			core:Destroy()
			ring:Destroy()
			flash(sky, WHITE, 16, 0.3)
			skyBeam(pos, red, 3, 0.5, 18)
			task.delay(0.15, function()
				flash(base + Vector3.new(0, 1, 0), red, 16, 0.5)
				shake(pos, 2.6, 0.7)
				for k = 0, 3 do
					task.delay(k * 0.08, shock, base + Vector3.new(0, 0.2, 0), if k % 2 == 0 then red else black, 10 + k * 6, 0.7 + k * 0.12)
				end
				sparks(base + Vector3.new(0, 1, 0), { red, dark }, 40, 40, 1, 30)
				splatter(base, dark, 18, 9, 4)
				scorch(base, 5, red, 4)
				for _, pair in ipairs(spikes) do
					for _, p in ipairs(pair) do
						if p.Parent then
							cubeBurst(p.Position, { dark, black }, 3, 10, 12, 0.45, 2)
							tween(p, 0.35, { Transparency = 1, Size = p.Size * 0.3 })
							Debris:AddItem(p, 0.4)
						end
					end
				end
				lingerSmoke(base + Vector3.new(0, 1, 0), Color3.fromRGB(70, 10, 16), 3, 2)
			end)
		end)
		Debris:AddItem(flares.Parent :: Instance, 1.5)
	end)
	task.delay(5, untint, 1.2)
end

-- EXCLUSIVE: NULL - "System Failure" -----------------------------------------------------------
-- the screen glitches out, they freeze and split into red and cyan copies that jitter around, then
-- break into a cloud of black and white pixels that twitch in mid-air, snap together into one big
-- cube, and implode in a white flash, leaving dead pixels scattered on the floor.
R.SystemFailure = function(char, pos, d, s)
	local base = ground(pos)
	local blackC, whiteC = Color3.fromRGB(8, 8, 10), Color3.fromRGB(250, 250, 255)
	local cyan, mag = Color3.fromRGB(0, 255, 240), Color3.fromRGB(255, 0, 90)
	local cc, untint = screenTint("NullGlitch", pos, { Saturation = -1, Contrast = 0.4 }, 0.05)
	-- glitch flicker on the screen
	if cc then
		task.spawn(function()
			local looks = {
				{ TintColor = Color3.fromRGB(150, 255, 250), Saturation = 0.4, Contrast = 0.7, Brightness = 0.05 },
				{ TintColor = Color3.fromRGB(255, 140, 190), Saturation = 0.4, Contrast = 0.7, Brightness = -0.05 },
				{ TintColor = WHITE, Saturation = -1, Contrast = 0.9, Brightness = 0.25 },
				{ TintColor = WHITE, Saturation = -1, Contrast = 0.3, Brightness = -0.2 },
			}
			for _ = 1, 20 do
				if not cc.Parent then
					return
				end
				for k, v in pairs(looks[math.random(#looks)]) do
					(cc :: any)[k] = v
				end
				task.wait(0.04 + math.random() * 0.05)
			end
			if cc.Parent then
				cc.TintColor = WHITE
				cc.Saturation = -1
				cc.Contrast = 0.35
				cc.Brightness = 0
			end
		end)
	end
	shake(pos, 1, 0.3)

	-- frozen body with red and cyan copies jittering off it
	local copyR = ghosts(char, mag, Enum.Material.Neon, 0.45)
	local copyC = ghosts(char, cyan, Enum.Material.Neon, 0.45)
	local main = Body.Ghosts(char, blackC, Enum.Material.SmoothPlastic)
	local starts = {}
	for i, g in ipairs(main) do
		starts[i] = g.CFrame
	end
	animate(1.4, function()
		local jr = if math.random() < 0.3 then Vector3.new(rnd(0.9), rnd(0.3), rnd(0.9)) else Vector3.new(rnd(0.25), 0, rnd(0.25))
		local jc = if math.random() < 0.3 then Vector3.new(rnd(0.9), rnd(0.3), rnd(0.9)) else Vector3.new(rnd(0.25), 0, rnd(0.25))
		for i = 1, #starts do
			if copyR[i] then
				copyR[i].CFrame = starts[i] + jr
			end
			if copyC[i] then
				copyC[i].CFrame = starts[i] + jc
			end
			if math.random() < 0.08 then
				main[i].CFrame = starts[i] + Vector3.new(rnd(0.4), 0, rnd(0.4))
			else
				main[i].CFrame = starts[i]
			end
		end
	end)

	-- break into pixels
	task.delay(1.4, function()
		flash(pos, WHITE, 6, 0.15)
		local px = {}
		for _, list in ipairs({ copyR, copyC }) do
			for _, g in ipairs(list) do
				g:Destroy()
			end
		end
		for _, g in ipairs(main) do
			local step = 0.5
			local nx, ny, nz = math.max(1, math.floor(g.Size.X / step)), math.max(1, math.floor(g.Size.Y / step)), math.max(1, math.floor(g.Size.Z / step))
			for x = 1, nx do
				for y = 1, ny do
					for z = 1, nz do
						if #px < 160 and math.random() < 0.55 then
							local local_ = Vector3.new((x - 0.5) / nx - 0.5, (y - 0.5) / ny - 0.5, (z - 0.5) / nz - 0.5) * g.Size
							local at = g.CFrame * local_
							local c = part({ Size = Vector3.new(0.42, 0.42, 0.42), CFrame = CFrame.new(at), Color = if math.random() < 0.7 then blackC else whiteC, Material = Enum.Material.SmoothPlastic })
							table.insert(px, { c = c, home = at, drift = at + Vector3.new(rnd(1.6), math.random() * 1.6, rnd(1.6)) })
						end
					end
				end
			end
			g:Destroy()
		end
		-- pixels drift apart and twitch
		animate(0.9, function(t)
			for _, e in ipairs(px) do
				local p = e.home:Lerp(e.drift, 1 - (1 - t) ^ 2)
				if math.random() < 0.1 then
					p += Vector3.new(rnd(0.5), rnd(0.5), rnd(0.5))
				end
				e.c.CFrame = CFrame.new(p)
				e.c.Transparency = if math.random() < 0.06 then 1 else 0
			end
		end, function()
			-- snap into one big cube above them
			local n = #px
			local side = math.max(2, math.ceil(n ^ (1 / 3)))
			local center = pos + Vector3.new(0, 4.5, 0)
			for i, e in ipairs(px) do
				local k = i - 1
				local gx, gy, gz = k % side, math.floor(k / side) % side, math.floor(k / (side * side))
				e.target = center + (Vector3.new(gx, gy, gz) - Vector3.new(side - 1, side - 1, side - 1) / 2) * 0.44
				e.start = e.c.Position
				e.c.Transparency = 0
			end
			local t0 = os.clock()
			animate(0.4, function(t)
				local k = 1 - (1 - t) ^ 3
				for _, e in ipairs(px) do
					e.c.CFrame = CFrame.new(e.start:Lerp(e.target, k))
				end
			end, function()
				shake(pos, 0.8, 0.2)
				-- the cube spins and twitches, then implodes
				animate(0.75, function(t)
					local spin = CFrame.Angles((os.clock() - t0) * 3, (os.clock() - t0) * 4, 0)
					local squeeze = 1 - t * t * 0.35
					for _, e in ipairs(px) do
						local rel = (e.target - center) * squeeze
						e.c.CFrame = CFrame.new(center) * spin * CFrame.new(rel) + (if math.random() < 0.05 then Vector3.new(rnd(0.6), rnd(0.6), rnd(0.6)) else Vector3.zero)
					end
				end, function()
					animate(0.18, function(t)
						for _, e in ipairs(px) do
							e.c.CFrame = CFrame.new(e.c.Position:Lerp(center, t))
							e.c.Size = Vector3.new(0.42, 0.42, 0.42) * (1 - t)
						end
					end, function()
						for _, e in ipairs(px) do
							e.c:Destroy()
						end
						flash(center, WHITE, 18, 0.35)
						task.delay(0.05, flash, center, cyan, 10, 0.3)
						shake(pos, 2.4, 0.5)
						for k = 0, 2 do
							task.delay(k * 0.08, shock, base + Vector3.new(0, 0.2, 0), if k == 1 then whiteC else blackC, 9 + k * 5, 0.6 + k * 0.12)
						end
						cubeBurst(center, { blackC, blackC, whiteC }, 28, 28, 20, 0.45, 3)
						-- dead pixels on the floor
						for _ = 1, 26 do
							local a, r = math.random() * math.pi * 2, 1 + math.random() * 8
							local sz = 0.4 + math.random() * 0.7
							local dp = part({ Size = Vector3.new(sz, 0.04, sz), CFrame = CFrame.new(base + Vector3.new(math.cos(a) * r, 0.05, math.sin(a) * r)), Color = if math.random() < 0.75 then blackC else (if math.random() < 0.5 then cyan else mag), Material = if math.random() < 0.75 then Enum.Material.SmoothPlastic else Enum.Material.Neon })
							task.delay(2.4 + math.random(), function()
								tween(dp, 0.5, { Transparency = 1 })
							end)
							Debris:AddItem(dp, 4)
						end
						task.delay(0.6, untint, 1)
					end)
				end)
			end)
		end)
	end)
end

-- a giant glowing copy of the killer's sword, pointing straight down with its centre at `center`
local function giantSword(def, scale, color)
	local ok, big, grip = pcall(SwordModel.build, def, scale)
	if not ok or not big then
		return nil
	end
	strip(big)
	spectral(big, color)
	local lo, hi = -2, 2
	pcall(function()
		local a, b = SwordModel.bounds(def)
		if a and b then
			lo, hi = a, b
		end
	end)
	local length = (hi - lo) * scale
	local rot = grip - grip.Position
	local mid = (lo + hi) / 2 * scale
	local function placeDown(center)
		-- upright (tip up) centred on `center`, then flipped so the tip points at the ground
		local up = CFrame.new(center) * rot:Inverse() * CFrame.new(0, 0, -mid)
		SwordModel.place(big, CFrame.new(center) * CFrame.Angles(math.pi, 0, 0) * CFrame.new(-center) * up)
	end
	return big, placeDown, length
end

-- a jagged glowing crack running out across the floor
local function crack(base, dir, len, core, life)
	local segs = {}
	local p = base
	local n = math.max(3, math.floor(len / 2.4))
	for i = 1, n do
		local side = Vector3.new(-dir.Z, 0, dir.X) * rnd(1.1)
		local q = base + dir * (len * i / n) + side
		task.delay(i * 0.025, function()
			local m = (p + q) / 2
			local l = (q - p).Magnitude
			local dark = part({ Size = Vector3.new(0.9, 0.06, l + 0.3), CFrame = CFrame.lookAt(m + Vector3.new(0, 0.05, 0), q + Vector3.new(0, 0.05, 0)), Color = Color3.fromRGB(26, 22, 20), Material = Enum.Material.SmoothPlastic })
			local glow = part({ Size = Vector3.new(0.32, 0.08, l + 0.3), CFrame = dark.CFrame + Vector3.new(0, 0.02, 0), Color = core })
			table.insert(segs, dark)
			table.insert(segs, glow)
			task.delay(life, function()
				tween(dark, 0.8, { Transparency = 1 })
				tween(glow, 0.8, { Transparency = 1 })
			end)
			Debris:AddItem(dark, life + 0.9)
			Debris:AddItem(glow, life + 0.9)
			p = q
		end)
		p = p
	end
end

-- EXCLUSIVE: Judgement - "Final Verdict" -------------------------------------------------------
-- the sky turns gold, halos open overhead and a pillar of light locks onto them; a colossal glowing
-- copy of the sword falls from the heavens and impales them, the ground cracks open with golden
-- light, stone slabs burst up all around, and the sword bursts into a storm of feathers.
R.FinalVerdict = function(char, pos, d, s, def)
	local base = ground(pos)
	local gold, white = Color3.fromRGB(255, 210, 90), Color3.fromRGB(255, 252, 240)
	local _, untint = screenTint("VerdictTint", pos, { TintColor = Color3.fromRGB(255, 238, 200), Brightness = 0.08, Contrast = 0.25, Saturation = 0.15 }, 0.5)
	local body = Body.Ghosts(char, Color3.fromRGB(255, 226, 150), Enum.Material.Neon)
	local starts = {}
	for i, g in ipairs(body) do
		starts[i] = g.CFrame
	end
	animate(2.5, function(t)
		for i, g in ipairs(body) do
			g.CFrame = starts[i] + Vector3.new(0, 1.2 * math.sin(math.min(t * 2, 1) * math.pi / 2), 0)
		end
	end)
	-- halos and the pillar of light
	for k, h in ipairs({ 34, 42, 50 }) do
		task.delay(k * 0.15, function()
			local e = emit(CFrame.new(base + Vector3.new(0, h, 0)), 1, { Texture = Tex.get("ringthin"), Color = ColorSequence.new(gold), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(0, 0), Speed = NumberRange.new(0.01), Size = nsk({ { 0, 2 }, { 0.15, 10 + k * 5 }, { 0.85, 11 + k * 5 }, { 1, 14 + k * 5 } }), Transparency = nsk({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }), RotSpeed = NumberRange.new(40 * (k % 2 == 0 and -1 or 1)), Lifetime = NumberRange.new(3.6) })
			local _ = e
		end)
	end
	skyBeam(pos, gold, 6, 3.2, 90)
	light(pos + Vector3.new(0, 8, 0), gold, 40, 5, 4)
	local feathers = emit(base + Vector3.new(0, 30, 0), 0, { Texture = Tex.get("petal"), Color = ColorSequence.new(white), Speed = NumberRange.new(1, 3), Acceleration = Vector3.new(0, -3, 0), SpreadAngle = Vector2.new(180, 180), Size = nsk({ { 0, 0.8 }, { 1, 0.6 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Lifetime = NumberRange.new(4, 6) })
	feathers.Rate = 25
	feathers.Enabled = true

	-- the sword falls
	task.delay(0.9, function()
		local big, placeDown, length = giantSword(def, 10, gold)
		if not big then
			return
		end
		local final = base + Vector3.new(0, length / 2 - 2.5, 0) -- tip buried a little
		local start = final + Vector3.new(0, 110, 0)
		placeDown(start)
		local t0 = os.clock()
		animate(1.6, function(t)
			local k = t ^ 3
			placeDown(start:Lerp(final, k) + Vector3.new(0, 0, 0))
			local _ = t0
		end, function()
			-- impact
			for _, g in ipairs(body) do
				g:Destroy()
			end
			feathers.Enabled = false
			flash(base + Vector3.new(0, 3, 0), WHITE, 34, 0.5)
			task.delay(0.05, flash, base + Vector3.new(0, 3, 0), gold, 24, 0.7)
			shake(pos, 3.4, 0.9)
			for k = 0, 4 do
				task.delay(k * 0.08, shock, base + Vector3.new(0, 0.25, 0), if k % 2 == 0 then gold else white, 14 + k * 8, 0.8 + k * 0.15)
			end
			cubeBurst(base + Vector3.new(0, 1.5, 0), { gold, white, Color3.fromRGB(140, 130, 120) }, 40, 34, 30, 0.7, 3.5)
			sparks(base + Vector3.new(0, 2, 0), { gold, white }, 60, 50, 1.2, 30)
			-- golden cracks
			for i = 1, 14 do
				local a = i / 14 * math.pi * 2 + rnd(0.15)
				crack(base, Vector3.new(math.cos(a), 0, math.sin(a)), 12 + math.random() * 14, gold, 4)
			end
			-- stone slabs burst up, tilted outwards
			for i = 1, 12 do
				local a = i / 12 * math.pi * 2 + rnd(0.2)
				local r = 6 + math.random() * 7
				local at = base + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				local sz = Vector3.new(3 + math.random() * 2.5, 0.9 + math.random() * 0.6, 2.5 + math.random() * 2)
				local tilt = CFrame.lookAt(at, at + Vector3.new(math.cos(a), 0, math.sin(a))) * CFrame.Angles(math.rad(-25 - math.random() * 30), 0, rnd(0.3))
				local slab = part({ Size = sz, CFrame = tilt * CFrame.new(0, -2, 0), Color = Color3.fromRGB(128, 122, 116), Material = Enum.Material.Slate, CastShadow = true })
				tween(slab, 0.18, { CFrame = tilt * CFrame.new(0, sz.Y * 0.6, 0) }, Enum.EasingStyle.Back)
				task.delay(3.6 + math.random() * 0.6, function()
					tween(slab, 0.9, { CFrame = tilt * CFrame.new(0, -3, 0), Transparency = 1 })
				end)
				Debris:AddItem(slab, 5.4)
			end
			lingerSmoke(base + Vector3.new(0, 1, 0), Color3.fromRGB(200, 186, 160), 4, 2.5)
			-- the sword glows, then bursts into feathers
			task.delay(1.4, function()
				local burst = final + Vector3.new(0, length * 0.2, 0)
				flash(burst, WHITE, 20, 0.4)
				shake(pos, 1.4, 0.4)
				emit(burst, 120, { Texture = Tex.get("petal"), Color = ColorSequence.new(white, gold), Speed = NumberRange.new(10, 26), Drag = 2, Acceleration = Vector3.new(0, -4, 0), SpreadAngle = Vector2.new(180, 180), Size = nsk({ { 0, 1.2 }, { 1, 0.6 } }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Lifetime = NumberRange.new(2.5, 4) })
				emit(burst, 40, { Texture = Tex.get("spark4"), Color = ColorSequence.new(gold), Speed = NumberRange.new(6, 16), Drag = 3, Size = nsk({ { 0, 1 }, { 1, 0 } }), Lifetime = NumberRange.new(1, 2) })
				fadeModel(big, 0.35)
			end)
		end)
	end)
	task.delay(5.6, untint, 1.2)
	Debris:AddItem(feathers.Parent :: Instance, 8)
end

-- EXCLUSIVE: Leviathan - "From the Deep" -------------------------------------------------------
-- the light drains away and a black void tears open under them; tentacles burst out, coil and grab
-- them, drag them under, then a ring of giant teeth erupts from the void and snaps shut, and the
-- void slams closed throwing up a geyser of debris.
R.FromTheDeep = function(char, pos, d, s)
	local base = ground(pos)
	local teal, purple, black = Color3.fromRGB(80, 255, 220), Color3.fromRGB(110, 40, 190), Color3.fromRGB(8, 6, 14)
	local flesh = Color3.fromRGB(58, 22, 84)
	local _, untint = screenTint("DeepTint", pos, { TintColor = Color3.fromRGB(170, 160, 255), Saturation = -0.35, Contrast = 0.35, Brightness = -0.22 }, 0.4)
	shake(pos, 1, 0.5)
	local body = Body.Ghosts(char, Color3.fromRGB(30, 16, 44), Enum.Material.SmoothPlastic)
	local starts = {}
	for i, g in ipairs(body) do
		starts[i] = g.CFrame
	end

	-- the void
	local R0 = 15
	local rim = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, 0.5, 0.5), CFrame = CFrame.new(base + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = teal })
	local hole = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 0.4, 0.4), CFrame = CFrame.new(base + Vector3.new(0, 0.09, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = black, Material = Enum.Material.SmoothPlastic })
	tween(rim, 0.6, { Size = Vector3.new(0.06, R0 * 2 + 1.2, R0 * 2 + 1.2) }, Enum.EasingStyle.Back)
	tween(hole, 0.6, { Size = Vector3.new(0.08, R0 * 2, R0 * 2) }, Enum.EasingStyle.Back)
	sigilAt(base + Vector3.new(0, 0.05, 0), R0 * 2.3, purple, -0.7, 5.2)
	light(base + Vector3.new(0, 2, 0), teal, 30, 3, 4.6)
	local bubbles = emit(base + Vector3.new(0, 0.3, 0), 0, { Texture = Tex.get("bubble"), Color = ColorSequence.new(teal, purple), Speed = NumberRange.new(2, 6), Acceleration = Vector3.new(0, 4, 0), SpreadAngle = Vector2.new(35, 35), Size = nsk({ { 0, 0.5 }, { 1, 1.2 } }), Transparency = nsk({ { 0, 0.2 }, { 1, 1 } }), Lifetime = NumberRange.new(1, 2) })
	bubbles.Rate = 40
	bubbles.Enabled = true

	-- tentacles: chains of balls along a curve from the rim up and over to the victim
	local tentacles = {}
	local grabAt = pos + Vector3.new(0, 1.5, 0)
	local function curvePoint(tt, from, ctrl, to)
		local a = from:Lerp(ctrl, tt)
		local b = ctrl:Lerp(to, tt)
		return a:Lerp(b, tt)
	end
	for i = 1, 7 do
		task.delay(0.5 + i * 0.06, function()
			local a = i / 7 * math.pi * 2 + rnd(0.2)
			local from = base + Vector3.new(math.cos(a) * 9, -1, math.sin(a) * 9)
			local ctrl = base + Vector3.new(math.cos(a) * 12, 16 + math.random() * 6, math.sin(a) * 12)
			local segs = {}
			local N = 16
			for k = 1, N do
				local sz = 2.6 - (k / N) * 2
				local tip = k > N - 3
				segs[k] = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(sz, sz, sz), CFrame = CFrame.new(from), Color = if tip then teal else flesh:Lerp(purple, k / N * 0.5), Material = if tip then Enum.Material.Neon else Enum.Material.SmoothPlastic, Transparency = 1 })
			end
			local tent = { segs = segs, from = from, ctrl = ctrl, phase = math.random() * 6, reach = 0, grip = 0, sink = 0 }
			table.insert(tentacles, tent)
			cubeBurst(from + Vector3.new(0, 1.5, 0), { black, purple }, 6, 10, 18, 0.5, 2)
			shake(pos, 0.5, 0.15)
		end)
	end
	local t0 = os.clock()
	local stop = false
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if stop then
			conn:Disconnect()
			return
		end
		local el = os.clock() - t0
		for _, tent in ipairs(tentacles) do
			tent.reach = math.min(tent.reach + 0.04, 1)
			local to = grabAt + Vector3.new(0, -tent.sink, 0)
			local ctrl = tent.ctrl:Lerp(to + Vector3.new(0, 4, 0), tent.grip) + Vector3.new(0, -tent.sink, 0)
			local N = #tent.segs
			for k, sg in ipairs(tent.segs) do
				local u = k / N
				local shown = u <= tent.reach
				sg.Transparency = if shown then 0 else 1
				local p = curvePoint(u * tent.reach, tent.from, ctrl, to)
				local wig = math.sin(el * 6 + tent.phase + u * 5) * (1 - tent.grip * 0.8) * u * 1.4
				sg.CFrame = CFrame.new(p + Vector3.new(wig, 0, math.cos(el * 5 + tent.phase + u * 4) * u * (1 - tent.grip * 0.8)))
			end
		end
	end)
	-- grab
	task.delay(1.6, function()
		animate(0.35, function(t)
			for _, tent in ipairs(tentacles) do
				tent.grip = t
			end
		end)
		shake(pos, 1, 0.25)
	end)
	-- drag them under
	task.delay(2.4, function()
		animate(0.6, function(t)
			local k = t * t
			for i, g in ipairs(body) do
				g.CFrame = starts[i] + Vector3.new(rnd(0.15), -8 * k, rnd(0.15))
			end
			for _, tent in ipairs(tentacles) do
				tent.sink = 9 * k
			end
		end, function()
			for _, g in ipairs(body) do
				g:Destroy()
			end
			stop = true
			for _, tent in ipairs(tentacles) do
				for _, sg in ipairs(tent.segs) do
					sg:Destroy()
				end
			end
		end)
		shake(pos, 1.4, 0.6)
	end)
	-- the teeth
	task.delay(3.05, function()
		local teeth = {}
		local n = 18
		for i = 1, n do
			local a = i / n * math.pi * 2
			local at = base + Vector3.new(math.cos(a) * (R0 - 2), 0, math.sin(a) * (R0 - 2))
			local inward = CFrame.lookAt(at, Vector3.new(base.X, at.Y, base.Z))
			local h = 9 + math.random() * 3
			local tooth = part({ Size = Vector3.new(2.4, h, 2.6), Color = Color3.fromRGB(235, 230, 214), Material = Enum.Material.SmoothPlastic, CastShadow = true }, nil)
			local w = Instance.new("WedgePart")
			w.Anchored = true
			w.CanCollide = false
			w.CanQuery = false
			w.CastShadow = true
			w.Size = tooth.Size
			w.Color = tooth.Color
			w.Material = Enum.Material.SmoothPlastic
			w.Parent = tooth.Parent
			tooth:Destroy()
			table.insert(teeth, { p = w, at = at, inward = inward, h = h })
		end
		animate(0.3, function(t)
			local k = 1 - (1 - t) ^ 3
			for _, e in ipairs(teeth) do
				e.p.CFrame = e.inward * CFrame.new(0, -e.h / 2 + e.h * k, 0) * CFrame.Angles(0, math.pi, 0)
			end
		end, function()
			cubeBurst(base + Vector3.new(0, 1, 0), { black, purple, flesh }, 24, 22, 16, 0.6, 2.5)
			task.wait(0.35)
			-- snap shut
			animate(0.16, function(t)
				for _, e in ipairs(teeth) do
					e.p.CFrame = e.inward * CFrame.new(0, e.h / 2, 0) * CFrame.Angles(math.rad(-62) * t, math.pi, 0) * CFrame.new(0, 0, 0)
				end
			end, function()
				flash(base + Vector3.new(0, 5, 0), teal, 22, 0.45)
				shake(pos, 3.2, 0.8)
				for k = 0, 3 do
					task.delay(k * 0.07, shock, base + Vector3.new(0, 0.25, 0), if k % 2 == 0 then teal else purple, 14 + k * 7, 0.7 + k * 0.12)
				end
				task.delay(0.5, function()
					for _, e in ipairs(teeth) do
						tween(e.p, 0.45, { CFrame = e.p.CFrame + Vector3.new(0, -e.h - 2, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
						Debris:AddItem(e.p, 0.5)
					end
				end)
			end)
		end)
	end)
	-- the void slams shut
	task.delay(4.4, function()
		bubbles.Enabled = false
		tween(rim, 0.3, { Size = Vector3.new(0.06, 0.2, 0.2) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		tween(hole, 0.3, { Size = Vector3.new(0.08, 0.2, 0.2) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(0.3, function()
			rim:Destroy()
			hole:Destroy()
			flash(base + Vector3.new(0, 2, 0), WHITE, 14, 0.3)
			shake(pos, 2, 0.5)
			cubeBurst(base + Vector3.new(0, 1, 0), { black, purple, teal }, 36, 10, 48, 0.55, 3.5)
			emit(base + Vector3.new(0, 1, 0), 60, { Texture = Tex.get("bubble"), Color = ColorSequence.new(teal, purple), Speed = NumberRange.new(10, 30), SpreadAngle = Vector2.new(25, 25), Acceleration = Vector3.new(0, -20, 0), Size = nsk({ { 0, 1 }, { 1, 0.4 } }), Lifetime = NumberRange.new(1.2, 2) })
			splatter(base, purple, 20, 10, 4)
		end)
		Debris:AddItem(bubbles.Parent :: Instance, 2.5)
	end)
	task.delay(5.6, untint, 1.2)
end

-- EXCLUSIVE: Supernova - "Big Bang" ------------------------------------------------------------
-- the world goes dark as deep space and stars fill the air; they're lifted into a newborn star
-- with planets orbiting it, everything collapses into a single point, then a supernova blasts out
-- across the whole area and star fragments drift down.
R.BigBang = function(char, pos, d, s)
	local base = ground(pos)
	local white, blue, violet = Color3.fromRGB(255, 255, 255), Color3.fromRGB(110, 190, 255), Color3.fromRGB(190, 120, 255)
	local cc, untint = screenTint("NovaTint", pos, { TintColor = Color3.fromRGB(150, 160, 255), Brightness = -0.42, Contrast = 0.5, Saturation = -0.1 }, 0.6)
	local center = pos + Vector3.new(0, 13, 0)
	-- stars everywhere
	local field = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(70, 70, 70), CFrame = CFrame.new(center), Transparency = 1 })
	local stars = Instance.new("ParticleEmitter")
	stars.Texture = Tex.get("star")
	stars.Color = ColorSequence.new(white, blue)
	stars.LightEmission = 1
	stars.LightInfluence = 0
	stars.Shape = Enum.ParticleEmitterShape.Sphere
	stars.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	stars.Speed = NumberRange.new(0.2, 0.6)
	stars.Size = nsk({ { 0, 0 }, { 0.3, 0.5 }, { 0.7, 0.4 }, { 1, 0 } })
	stars.Lifetime = NumberRange.new(1.5, 3)
	stars.Rate = 160
	stars.Parent = field
	Debris:AddItem(field, 6)

	-- they rise into the newborn star
	local body = Body.Ghosts(char, Color3.fromRGB(220, 235, 255), Enum.Material.Neon)
	local starts = {}
	for i, g in ipairs(body) do
		starts[i] = g.CFrame
	end
	local core = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(center), Color = white })
	local shell = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(center), Color = blue, Transparency = 0.55 })
	tween(core, 1.4, { Size = Vector3.new(5, 5, 5) }, Enum.EasingStyle.Sine)
	tween(shell, 1.4, { Size = Vector3.new(8, 8, 8) }, Enum.EasingStyle.Sine)
	light(center, blue, 40, 4, 3.6)
	animate(1.6, function(t)
		local k = t * t
		for i, g in ipairs(body) do
			local p0 = starts[i].Position
			local p = p0:Lerp(center + (p0 - pos) * (1 - k) * 0.6, k)
			g.CFrame = CFrame.new(p) * starts[i].Rotation * CFrame.Angles(0, k * 6, 0)
			g.Size = g.Size:Lerp(Vector3.new(0.05, 0.05, 0.05), k * 0.04)
		end
	end, function()
		for _, g in ipairs(body) do
			g:Destroy()
		end
		flash(center, WHITE, 8, 0.25)
	end)

	-- orbiting planets in three tilted rings, spiralling in
	local orbiters = {}
	local tilts = { CFrame.Angles(math.rad(12), 0, 0), CFrame.Angles(math.rad(70), math.rad(30), 0), CFrame.Angles(math.rad(-40), math.rad(-50), 0) }
	for ringI, tilt in ipairs(tilts) do
		for k = 1, 7 do
			local sz = 0.6 + math.random() * 1.1
			local col = ({ blue, violet, white, Color3.fromRGB(255, 200, 120) })[math.random(4)]
			local o = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(sz, sz, sz), CFrame = CFrame.new(center), Color = col })
			table.insert(orbiters, { p = o, tilt = tilt, a = k / 7 * math.pi * 2, r = 7 + ringI * 2.6, speed = 1.6 + ringI * 0.5 })
		end
	end
	local t0 = os.clock()
	animate(3.2, function(t)
		local el = os.clock() - t0
		for _, o in ipairs(orbiters) do
			local r = o.r * (1 - t ^ 3 * 0.95)
			local a = o.a + el * o.speed * (1 + t * 3)
			o.p.CFrame = CFrame.new(center) * o.tilt * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)
		end
		shell.CFrame = CFrame.new(center + Vector3.new(rnd(0.1 * t), rnd(0.1 * t), rnd(0.1 * t)))
	end, function()
		for _, o in ipairs(orbiters) do
			o.p:Destroy()
		end
	end)

	-- collapse to a point
	task.delay(3.0, function()
		stars.Enabled = false
		tween(core, 0.35, { Size = Vector3.new(0.3, 0.3, 0.3) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		tween(shell, 0.35, { Size = Vector3.new(0.2, 0.2, 0.2) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		if cc then
			tween(cc, 0.35, { Brightness = -0.7 })
		end
	end)

	-- SUPERNOVA
	task.delay(3.7, function()
		core:Destroy()
		shell:Destroy()
		if cc and cc.Parent then
			cc.Brightness = 0.7
			cc.Contrast = 0.2
			tween(cc, 1.4, { Brightness = -0.1, Contrast = 0.3 })
		end
		flash(center, WHITE, 50, 0.6)
		task.delay(0.06, flash, center, blue, 36, 0.8)
		shake(pos, 4, 1.1)
		local nova = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(center), Color = white, Transparency = 0.1 })
		local nova2 = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(center), Color = violet, Transparency = 0.4 })
		tween(nova, 1.3, { Size = Vector3.new(90, 90, 90), Transparency = 1 }, Enum.EasingStyle.Quart)
		tween(nova2, 1.6, { Size = Vector3.new(120, 120, 120), Transparency = 1 }, Enum.EasingStyle.Quart)
		Debris:AddItem(nova, 1.35)
		Debris:AddItem(nova2, 1.65)
		-- a flat ring blasting out through the middle, and rings along the ground
		local disc = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2, 2), CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)), Color = blue, Transparency = 0.2 })
		tween(disc, 1.1, { Size = Vector3.new(0.1, 150, 150), Transparency = 1 }, Enum.EasingStyle.Quart)
		Debris:AddItem(disc, 1.15)
		for k = 0, 4 do
			task.delay(k * 0.09, shock, base + Vector3.new(0, 0.3, 0), if k % 2 == 0 then blue else white, 20 + k * 12, 0.9 + k * 0.15)
		end
		skyBeam(pos, white, 5, 0.8, 120)
		sparks(center, { white, blue }, 80, 70, 1.3, 10)
		cubeBurst(center, { white, blue, violet }, 30, 40, 20, 0.6, 3.5)
		-- star fragments hang in the air and drift down
		for _ = 1, 36 do
			local dir = Vector3.new(rnd(1), rnd(1), rnd(1))
			dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 1, 0)
			local sz = 0.4 + math.random() * 0.6
			local frag = part({ Size = Vector3.new(sz, sz, sz), CFrame = CFrame.new(center) * CFrame.Angles(rnd(3), rnd(3), rnd(3)), Color = ({ white, blue, violet })[math.random(3)] })
			local mid = center + dir * (12 + math.random() * 16)
			tween(frag, 0.6, { CFrame = CFrame.new(mid) * CFrame.Angles(rnd(3), rnd(3), rnd(3)) }, Enum.EasingStyle.Quart)
			task.delay(0.6, function()
				local land = Vector3.new(mid.X, base.Y + 0.3, mid.Z)
				tween(frag, 2.4 + math.random(), { CFrame = CFrame.new(land) * CFrame.Angles(rnd(3), rnd(3), rnd(3)), Transparency = 0.6 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
			end)
			task.delay(4, function()
				tween(frag, 0.6, { Transparency = 1, Size = Vector3.new(0.05, 0.05, 0.05) })
			end)
			Debris:AddItem(frag, 4.7)
		end
		scorch(base, 7, blue, 4)
		task.delay(1.6, untint, 1.4)
	end)
end

-- comic word for legendary and godly kills
local WORDS = { "BOOM!", "WOW!", "POW!", "K.O.!", "WHAM!", "SLICED!", "BYE!", "OOF!" }
local function comic(pos, color, big, word)
	local a = Instance.new("Attachment")
	a.CFrame = CFrame.new(pos + Vector3.new(rnd(1.5), 4, rnd(1.5)))
	a.Parent = workspace.Terrain
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(if big then 10 else 7, if big then 4.5 else 3.2)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	gui.MaxDistance = 250
	gui.Adornee = a
	gui.Parent = a
	local lbl = Instance.new("TextLabel")
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.Size = UDim2.fromScale(0.1, 0.1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.LuckiestGuy
	lbl.Text = word or WORDS[math.random(#WORDS)]
	lbl.TextScaled = true
	lbl.TextColor3 = WHITE
	lbl.Rotation = rnd(14)
	lbl.Parent = gui
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.fromRGB(20, 14, 30)
	st.Parent = lbl
	local gr = Instance.new("UIGradient")
	gr.Color = ColorSequence.new(WHITE:Lerp(color, 0.3), color)
	gr.Rotation = 90
	gr.Parent = lbl
	tween(lbl, 0.25, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
	task.delay(1.8, function()
		tween(lbl, 0.4, { TextTransparency = 1, Position = UDim2.fromScale(0.5, 0.2) })
		tween(st, 0.4, { Transparency = 1 })
	end)
	Debris:AddItem(a, 2.3)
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
	local name = (def.Kill and def.Kill[1]) or "Poof"
	local recipe = R[name] or R.Poof
	local d = { Blade = def.Blade, Edge = def.Edge or def.Blade, Guard = def.Guard or def.Blade }
	local s = if def.Big then 1.3 else 1
	if killerId == player.UserId then
		killerKick()
	end
	if not character or not character.Parent then
		character = Instance.new("Model")
	end
	if player:GetAttribute("Set_KillFx") == false then
		R.Poof(character, pos, d, s)
		return
	end
	task.spawn(function()
		local ok, err = pcall(recipe, character, pos, d, s, def)
		if not ok then
			warn("[KillFx] " .. name .. ": " .. tostring(err))
			pcall(hideBody, character)
		end
	end)
	local order = Config.Rarities[def.Rarity] and Config.Rarities[def.Rarity].Order or 1
	if order >= 6 then
		return -- exclusives have their own finish, no comic pop
	elseif order >= 4 then
		task.delay(if order >= 5 then 1.6 else 0.9, comic, pos, d.Edge, order >= 5)
	end
end

function KillFx.init(remote)
	remote.OnClientEvent:Connect(KillFx.play)
end

KillFx.Recipes = R

return KillFx
