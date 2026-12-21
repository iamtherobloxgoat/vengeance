-- KillFx (ModuleScript under GameServer)
-- Every sword has its own kill effect: def.Kill = { body, extra, extra... }.
--   body  = what happens to the victim (Pixel, Dissolve, Shatter, Launch, Melt, Explode, Spin, Sink,
--           Crystallise, Shrink, Freeze, Vaporise, Ascend, Poof)
--   extra = what happens around them (Ring, Lightning, Fireworks, Tornado, Rain, Vines, Spikes, Pillar,
--           Wave, Portal, Slash, Nova, Meteor, BlackHole, Beam)
-- No two swords share the same combination. Godlies play everything twice as big.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local KillFx = {}

local function fxPart(props)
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
	p.Parent = workspace
	return p
end

local function tween(inst, t, goal, style, dir)
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

local function sound(id, pos, volume, pitch)
	local holder = fxPart({ Size = Vector3.new(0.2, 0.2, 0.2), Position = pos, Transparency = 1 })
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 1
	s.PlaybackSpeed = pitch or 1
	s.RollOffMaxDistance = 200
	s.Parent = holder
	s:Play()
	Debris:AddItem(holder, 4)
end

local function rnd(a)
	return (math.random() * 2 - 1) * a
end

local function burst(pos, count, colors, size, spread, up, life, material)
	for _ = 1, count do
		local p = fxPart({
			Size = Vector3.new(size, size, size),
			CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			Color = colors[math.random(#colors)],
			Material = material or Enum.Material.Neon,
		})
		tween(p, life, {
			Position = pos + Vector3.new(rnd(spread), math.random() * up, rnd(spread)),
			Size = Vector3.new(0.05, 0.05, 0.05),
			Transparency = 1,
			Orientation = Vector3.new(math.random(0, 360), math.random(0, 360), 0),
		})
		Debris:AddItem(p, life + 0.1)
	end
end

local function ring(pos, color, radius, life)
	local r = fxPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 2, 2),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Transparency = 0.1,
	})
	tween(r, life, { Size = Vector3.new(0.1, radius * 2, radius * 2), Transparency = 1 })
	Debris:AddItem(r, life + 0.1)
end

local function beam(pos, color, width, life)
	local b = fxPart({ Size = Vector3.new(width, 400, width), CFrame = CFrame.new(pos + Vector3.new(0, 200, 0)), Color = color, Transparency = 0.15 })
	tween(b, life, { Size = Vector3.new(0.1, 400, 0.1), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(b, life + 0.1)
end

local function bodyParts(character)
	local list = {}
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 1 and not d:FindFirstAncestorOfClass("Tool") then
			table.insert(list, d)
		end
	end
	return list
end

local function hideBody(character)
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.Transparency = 1
		end
	end
end

-- ghost copies of the victim's body parts (so effects can move them without physics)
local function ghosts(character, color, material, transparency)
	local list = {}
	for _, p in ipairs(bodyParts(character)) do
		local g = fxPart({ Size = p.Size, CFrame = p.CFrame, Color = color or p.Color, Material = material or Enum.Material.SmoothPlastic, Transparency = transparency or 0 })
		table.insert(list, g)
	end
	hideBody(character)
	return list
end

local function emitter(pos, props, duration)
	local holder = fxPart({ Size = Vector3.new(3, 5, 3), Position = pos, Transparency = 1 })
	local pe = Instance.new("ParticleEmitter")
	pe.LightEmission = 1
	pe.SpreadAngle = Vector2.new(180, 180)
	for k, v in pairs(props) do
		(pe :: any)[k] = v
	end
	pe.Parent = holder
	pe:Emit(props.Burst or 30)
	pe.Enabled = false
	Debris:AddItem(holder, duration or 3)
end

-- Body effects ----------------------------------------------------------------------------------
local Body = {}

function Body.Poof(char, pos, d)
	burst(pos, 10, { Color3.fromRGB(220, 220, 220), d.Blade }, 1.2, 4, 3, 0.6, Enum.Material.SmoothPlastic)
	hideBody(char)
	sound("rbxasset://sounds/snap.mp3", pos, 0.6)
end

function Body.Pixel(char, pos, d, s)
	for _, p in ipairs(bodyParts(char)) do
		for _ = 1, 4 do
			local c = fxPart({ Size = Vector3.new(0.5, 0.5, 0.5) * s, CFrame = p.CFrame * CFrame.new(rnd(0.5), rnd(0.8), rnd(0.3)), Color = if math.random() < 0.5 then p.Color else d.Edge, Material = Enum.Material.SmoothPlastic })
			tween(c, 0.9, { CFrame = c.CFrame + Vector3.new(rnd(4 * s), -2 + math.random() * 3, rnd(4 * s)), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(c, 1)
		end
	end
	hideBody(char)
	sound("rbxasset://sounds/snap.mp3", pos, 0.8, 0.7)
end

function Body.Dissolve(char, pos, d, s)
	for _, g in ipairs(ghosts(char, d.Edge, Enum.Material.Neon, 0.1)) do
		tween(g, 1.1, { Transparency = 1, Size = g.Size * 0.6, CFrame = g.CFrame + Vector3.new(0, 1.5, 0) })
		Debris:AddItem(g, 1.2)
	end
	emitter(pos, { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(d.Edge, d.Blade), Size = NumberSequence.new(0.4 * s, 0), Speed = NumberRange.new(1, 3), Lifetime = NumberRange.new(0.8, 1.4), Acceleration = Vector3.new(0, 4, 0), Burst = math.floor(40 * s) })
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 0.6, 0.8)
end

function Body.Shatter(char, pos, d)
	for _, p in ipairs(bodyParts(char)) do
		for _ = 1, 3 do
			local shard = fxPart({ Size = p.Size * 0.45, CFrame = p.CFrame, Color = d.Blade, Material = Enum.Material.Glass, Transparency = 0.2 })
			tween(shard, 0.9, { CFrame = p.CFrame * CFrame.new(rnd(5), math.random() * 4, rnd(5)) * CFrame.Angles(rnd(3), rnd(3), rnd(3)), Transparency = 1 })
			Debris:AddItem(shard, 1)
		end
	end
	hideBody(char)
	sound("rbxasset://sounds/glassbreak.wav", pos, 0.8)
end

function Body.Launch(char, pos, d, s)
	for _, g in ipairs(ghosts(char, nil, nil, 0)) do
		tween(g, 0.9, { CFrame = g.CFrame * CFrame.new(rnd(2), 60 * s, rnd(2)) * CFrame.Angles(rnd(6), rnd(6), rnd(6)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(g, 0.95)
	end
	task.delay(0.9, function()
		burst(pos + Vector3.new(0, 60 * s, 0), math.floor(26 * s), { d.Blade, d.Edge }, 1, 14 * s, 8, 0.9)
	end)
	sound("rbxasset://sounds/Rocket shot.wav", pos, 0.8, 1.2)
end

function Body.Melt(char, pos, d, s)
	local puddle = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 1, 1), CFrame = CFrame.new(pos - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = d.Blade, Material = Enum.Material.Neon, Transparency = 0.2 })
	tween(puddle, 0.8, { Size = Vector3.new(0.15, 7 * s, 7 * s) })
	for _, g in ipairs(ghosts(char, d.Blade, Enum.Material.Neon, 0)) do
		tween(g, 0.8, { Size = Vector3.new(g.Size.X * 1.3, 0.1, g.Size.Z * 1.3), CFrame = CFrame.new(g.Position.X, pos.Y - 2.9, g.Position.Z), Transparency = 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(g, 0.85)
	end
	task.delay(1.2, function()
		tween(puddle, 0.6, { Transparency = 1 })
	end)
	Debris:AddItem(puddle, 2)
	sound("rbxasset://sounds/impact_water.mp3", pos, 0.6, 0.6)
end

function Body.Explode(char, pos, d, s)
	local flash = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = pos, Color = d.Edge, Transparency = 0.1 })
	tween(flash, 0.35, { Size = Vector3.new(12, 12, 12) * s, Transparency = 1 })
	Debris:AddItem(flash, 0.4)
	for _, g in ipairs(ghosts(char)) do
		local dir = (g.Position - pos + Vector3.new(rnd(1), 1, rnd(1))).Unit
		tween(g, 0.9, { CFrame = (g.CFrame + dir * 14 * s) * CFrame.Angles(rnd(6), rnd(6), rnd(6)), Transparency = 1 })
		Debris:AddItem(g, 0.95)
	end
	burst(pos, math.floor(20 * s), { d.Blade, d.Edge }, 0.7, 12 * s, 10 * s, 0.8)
	sound("rbxasset://sounds/collide.wav", pos, 1, 0.8)
end

function Body.Spin(char, pos, d, s)
	for i, g in ipairs(ghosts(char, d.Blade, Enum.Material.Neon, 0.2)) do
		task.spawn(function()
			local a0 = i
			for step = 1, 24 do
				local a = a0 + step * 0.45
				local r = 1.5 + step * 0.12 * s
				tween(g, 0.05, { CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * r, step * 0.4 * s, math.sin(a) * r)) * CFrame.Angles(0, a, 0), Transparency = 0.2 + step / 30 })
				task.wait(0.05)
			end
			g:Destroy()
		end)
	end
	sound("rbxasset://sounds/swordlunge.wav", pos, 1, 0.8)
end

function Body.Sink(char, pos, d, s)
	local hole = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1, 1), CFrame = CFrame.new(pos - Vector3.new(0, 2.95, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
	local rim = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 1.4, 1.4), CFrame = hole.CFrame * CFrame.new(-0.02, 0, 0), Color = d.Edge })
	tween(hole, 0.3, { Size = Vector3.new(0.1, 5 * s, 5 * s) })
	tween(rim, 0.3, { Size = Vector3.new(0.08, 5.6 * s, 5.6 * s) })
	for _, g in ipairs(ghosts(char)) do
		tween(g, 1, { CFrame = g.CFrame - Vector3.new(0, 7, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(g, 1)
	end
	task.delay(1.1, function()
		tween(hole, 0.3, { Size = Vector3.new(0.1, 0.1, 0.1) })
		tween(rim, 0.3, { Size = Vector3.new(0.08, 0.1, 0.1), Transparency = 1 })
	end)
	Debris:AddItem(hole, 1.5)
	Debris:AddItem(rim, 1.5)
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 0.7, 0.4)
end

function Body.Crystallise(char, pos, d, s)
	local list = ghosts(char, d.Blade, Enum.Material.Glass, 0.15)
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 0.7, 1.6)
	task.delay(0.7, function()
		for _, g in ipairs(list) do
			for _ = 1, 3 do
				local shard = fxPart({ Size = g.Size * 0.4, CFrame = g.CFrame, Color = d.Edge, Material = Enum.Material.Glass, Transparency = 0.1 })
				tween(shard, 0.8, { CFrame = g.CFrame * CFrame.new(rnd(4 * s), math.random() * 3, rnd(4 * s)) * CFrame.Angles(rnd(3), rnd(3), rnd(3)), Transparency = 1 })
				Debris:AddItem(shard, 0.9)
			end
			g:Destroy()
		end
		sound("rbxasset://sounds/glassbreak.wav", pos, 1)
	end)
end

function Body.Shrink(char, pos, d)
	for _, g in ipairs(ghosts(char, d.Blade, Enum.Material.Neon, 0)) do
		tween(g, 0.6, { CFrame = CFrame.new(pos), Size = Vector3.new(0.05, 0.05, 0.05) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Debris:AddItem(g, 0.65)
	end
	task.delay(0.6, function()
		local pop = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), Position = pos, Color = d.Edge })
		tween(pop, 0.25, { Size = Vector3.new(3, 3, 3), Transparency = 1 })
		Debris:AddItem(pop, 0.3)
	end)
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 0.7, 0.6)
end

function Body.Freeze(char, pos, d, s)
	local block = fxPart({ Size = Vector3.new(5, 7, 5), CFrame = CFrame.new(pos), Color = d.Blade, Material = Enum.Material.Ice, Transparency = 0.35 })
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	task.delay(1.1, function()
		burst(pos, math.floor(24 * s), { d.Blade, Color3.new(1, 1, 1) }, 0.9, 9 * s, 8 * s, 0.9, Enum.Material.Ice)
		block:Destroy()
		hideBody(char)
		sound("rbxasset://sounds/glassbreak.wav", pos, 1, 0.8)
	end)
	Debris:AddItem(block, 1.3)
end

function Body.Vaporise(char, pos, d, s)
	for _, g in ipairs(ghosts(char, Color3.new(1, 1, 1), Enum.Material.Neon, 0)) do
		tween(g, 0.15, { Color = d.Edge, Size = g.Size * 1.15 })
		task.delay(0.15, function()
			tween(g, 0.35, { Transparency = 1, Size = g.Size * 0.2 })
		end)
		Debris:AddItem(g, 0.55)
	end
	emitter(pos, { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(60, 60, 60)), Size = NumberSequence.new(1 * s, 2.5 * s), Speed = NumberRange.new(1, 3), Lifetime = NumberRange.new(0.8, 1.2), Transparency = NumberSequence.new(0.4, 1), LightEmission = 0, Acceleration = Vector3.new(0, 3, 0), Burst = 14 })
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 1, 1.3)
end

function Body.Ascend(char, pos, d, s)
	for _, g in ipairs(ghosts(char, d.Blade, Enum.Material.Neon, 0.2)) do
		tween(g, 2, { CFrame = g.CFrame + Vector3.new(0, 18 * s, 0), Transparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		Debris:AddItem(g, 2.1)
	end
	local halo = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 3, 3), CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = d.Guard })
	tween(halo, 2, { CFrame = halo.CFrame + Vector3.new(0, 18 * s, 0), Transparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	Debris:AddItem(halo, 2.1)
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 0.9, 0.9)
end

-- Extra effects ---------------------------------------------------------------------------------
local Extra = {}

function Extra.Ring(pos, d, s)
	ring(pos - Vector3.new(0, 2.5, 0), d.Edge, 12 * s, 0.6)
	task.delay(0.12, ring, pos - Vector3.new(0, 2.5, 0), d.Blade, 9 * s, 0.6)
end

function Extra.Lightning(pos, d, s)
	for n = 1, if s > 1 then 4 else 2 do
		local top = pos + Vector3.new(rnd(6 * s), 80, rnd(6 * s))
		local last = top
		for i = 1, 9 do
			local nextPos = top:Lerp(pos, i / 9) + (if i < 9 then Vector3.new(rnd(3), 0, rnd(3)) else Vector3.zero)
			local seg = fxPart({ Size = Vector3.new(0.5 * s, 0.5 * s, (nextPos - last).Magnitude), CFrame = CFrame.lookAt((last + nextPos) / 2, nextPos), Color = if n % 2 == 0 then d.Blade else d.Edge })
			tween(seg, 0.5, { Transparency = 1 })
			Debris:AddItem(seg, 0.6)
			last = nextPos
		end
		task.wait(0.08)
	end
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 1, 0.5)
end

function Extra.Fireworks(pos, d, s)
	for i = 1, math.floor(4 * s) do
		local start = pos + Vector3.new(rnd(3), 0, rnd(3))
		local top = start + Vector3.new(rnd(6), 14 + math.random() * 8, rnd(6))
		local rocket = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Position = start, Color = if i % 2 == 0 then d.Blade else d.Edge })
		tween(rocket, 0.5, { Position = top })
		Debris:AddItem(rocket, 0.5)
		task.delay(0.5, function()
			burst(top, 16, { d.Blade, d.Edge, Color3.new(1, 1, 1) }, 0.45, 10, 6, 0.9)
			sound("rbxasset://sounds/snap.mp3", top, 0.5, 1.5)
		end)
		task.wait(0.15)
	end
end

function Extra.Tornado(pos, d, s)
	for i = 1, 10 do
		local r = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, (1 + i * 0.5) * s, (1 + i * 0.5) * s), CFrame = CFrame.new(pos + Vector3.new(0, -2.5 + i * 1.3 * s, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = if i % 2 == 0 then d.Blade else d.Edge, Transparency = 0.6 })
		tween(r, 1.4, { CFrame = r.CFrame * CFrame.Angles(math.rad(720), 0, 0), Transparency = 1 })
		Debris:AddItem(r, 1.5)
	end
	sound("rbxasset://sounds/swordlunge.wav", pos, 1, 0.6)
end

function Extra.Rain(pos, d, s)
	for _ = 1, math.floor(18 * s) do
		local from = pos + Vector3.new(rnd(8 * s), 25 + math.random() * 10, rnd(8 * s))
		local shard = fxPart({ Size = Vector3.new(0.2, 1.6, 0.2), CFrame = CFrame.new(from), Color = if math.random() < 0.5 then d.Blade else d.Edge })
		tween(shard, 0.6 + math.random() * 0.4, { CFrame = CFrame.new(from.X, pos.Y - 2.5, from.Z), Transparency = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(shard, 1.1)
	end
end

function Extra.Vines(pos, d, s)
	for i = 1, math.floor(7 * s) do
		local a = i / (7 * s) * math.pi * 2
		local vine = fxPart({ Size = Vector3.new(0.5, 0.5, 0.5), CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * 2, -2.5, math.sin(a) * 2)) * CFrame.Angles(math.cos(a) * 0.3, 0, math.sin(a) * 0.3), Color = d.Edge, Material = Enum.Material.Grass })
		tween(vine, 0.5, { Size = Vector3.new(0.6, 6 * s, 0.6), CFrame = vine.CFrame * CFrame.new(0, 3 * s, 0) })
		task.delay(1.2, function()
			tween(vine, 0.4, { Transparency = 1 })
		end)
		Debris:AddItem(vine, 1.7)
	end
end

function Extra.Spikes(pos, d, s)
	for i = 1, math.floor(8 * s) do
		local a = i / (8 * s) * math.pi * 2
		local base = pos + Vector3.new(math.cos(a) * 3 * s, -3, math.sin(a) * 3 * s)
		local spike = fxPart({ Size = Vector3.new(0.8, 0.2, 0.8), CFrame = CFrame.new(base) * CFrame.Angles(math.cos(a) * 0.35, a, math.sin(a) * -0.35), Color = d.Blade, Material = Enum.Material.Glass, Transparency = 0.1 })
		tween(spike, 0.2, { Size = Vector3.new(0.8, 5 * s, 0.8), CFrame = spike.CFrame * CFrame.new(0, 2.5 * s, 0) })
		task.delay(1, function()
			tween(spike, 0.4, { Transparency = 1 })
		end)
		Debris:AddItem(spike, 1.5)
	end
	sound("rbxasset://sounds/glassbreak.wav", pos, 0.6, 1.4)
end

function Extra.Pillar(pos, d, s)
	local pillar = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 3 * s, 3 * s), CFrame = CFrame.new(pos - Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = d.Edge, Transparency = 0.1 })
	tween(pillar, 0.3, { Size = Vector3.new(40 * s, 3 * s, 3 * s), CFrame = CFrame.new(pos + Vector3.new(0, 17 * s, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	task.delay(0.5, function()
		tween(pillar, 0.5, { Transparency = 1, Size = Vector3.new(40 * s, 0.2, 0.2) })
	end)
	Debris:AddItem(pillar, 1.1)
	sound("rbxasset://sounds/Rocket shot.wav", pos, 0.7, 0.7)
end

function Extra.Wave(pos, d, s)
	local water = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), Position = pos, Color = d.Blade, Material = Enum.Material.Glass, Transparency = 0.3 })
	tween(water, 0.5, { Size = Vector3.new(12, 12, 12) * s, Transparency = 1 })
	Debris:AddItem(water, 0.6)
	burst(pos, math.floor(24 * s), { d.Blade, Color3.fromRGB(210, 245, 255) }, 0.6, 10 * s, 12 * s, 1, Enum.Material.Glass)
	sound("rbxasset://sounds/impact_water.mp3", pos, 1)
end

function Extra.Portal(pos, d, s)
	local disc = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 0.5, 0.5), CFrame = CFrame.new(pos - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = d.Edge, Transparency = 0.2 })
	local core = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 0.3, 0.3), CFrame = disc.CFrame, Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
	tween(disc, 0.4, { Size = Vector3.new(0.1, 9 * s, 9 * s), CFrame = disc.CFrame * CFrame.Angles(math.rad(180), 0, 0) })
	tween(core, 0.4, { Size = Vector3.new(0.12, 7 * s, 7 * s) })
	task.delay(1.2, function()
		tween(disc, 0.35, { Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 })
		tween(core, 0.35, { Size = Vector3.new(0.12, 0.1, 0.1) })
	end)
	Debris:AddItem(disc, 1.7)
	Debris:AddItem(core, 1.7)
end

function Extra.Slash(pos, d, s)
	for i, ang in ipairs({ 45, -45 }) do
		task.delay((i - 1) * 0.1, function()
			local sl = fxPart({ Size = Vector3.new(0.15, 0.4, 0.1), CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(30), math.rad(ang)), Color = d.Edge })
			tween(sl, 0.15, { Size = Vector3.new(0.15, 12 * s, 0.5) })
			task.delay(0.25, function()
				tween(sl, 0.3, { Transparency = 1, Size = Vector3.new(0.05, 14 * s, 0.1) })
			end)
			Debris:AddItem(sl, 0.7)
			sound("rbxasset://sounds/swordslash.wav", pos, 0.8, 1.2)
		end)
	end
end

function Extra.Nova(pos, d, s)
	local nova = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Position = pos, Color = d.Edge, Transparency = 0.1 })
	tween(nova, 0.6, { Size = Vector3.new(16, 16, 16) * s, Transparency = 1 })
	Debris:AddItem(nova, 0.7)
	emitter(pos, { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(d.Edge, Color3.new(1, 1, 1)), Size = NumberSequence.new(0.6 * s, 0), Speed = NumberRange.new(8, 14), Lifetime = NumberRange.new(0.5, 0.9), Burst = math.floor(40 * s) })
end

function Extra.Meteor(pos, d, s)
	local from = pos + Vector3.new(30, 60, 20)
	local rock = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3) * s, Position = from, Color = d.Blade })
	local fire = Instance.new("Fire")
	fire.Size = 6 * s
	fire.Color = d.Edge
	fire.SecondaryColor = d.Blade
	fire.Parent = rock
	tween(rock, 0.45, { Position = pos }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.45, function()
		rock:Destroy()
		local boom = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), Position = pos, Color = d.Edge, Transparency = 0.1 })
		tween(boom, 0.4, { Size = Vector3.new(18, 18, 18) * s, Transparency = 1 })
		Debris:AddItem(boom, 0.5)
		ring(pos - Vector3.new(0, 2.5, 0), d.Blade, 16 * s, 0.7)
		burst(pos, math.floor(20 * s), { d.Blade, d.Edge, Color3.fromRGB(60, 50, 45) }, 0.9, 14 * s, 10 * s, 1, Enum.Material.Slate)
		sound("rbxasset://sounds/collide.wav", pos, 1, 0.5)
	end)
end

function Extra.BlackHole(pos, d, s)
	local hole = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Position = pos + Vector3.new(0, 2, 0), Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
	local halo = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), Position = hole.Position, Color = d.Edge, Transparency = 0.5 })
	tween(hole, 0.4, { Size = Vector3.new(7, 7, 7) * s })
	tween(halo, 0.4, { Size = Vector3.new(9, 9, 9) * s })
	task.delay(1.2, function()
		tween(hole, 0.25, { Size = Vector3.new(0.1, 0.1, 0.1) })
		tween(halo, 0.25, { Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 })
	end)
	Debris:AddItem(hole, 1.5)
	Debris:AddItem(halo, 1.5)
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 1, 0.3)
end

function Extra.Beam(pos, d, s)
	beam(pos, d.Edge, 5 * s, 1.4)
	task.delay(0.1, beam, pos, d.Blade, 3 * s, 1.2)
end

function KillFx.play(def, character)
	local root = character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso"))
	if not root then
		return
	end
	local pos = root.Position
	local kill = def.Kill or { "Poof" }
	local d = { Blade = def.Blade, Edge = def.Edge or def.Blade, Guard = def.Guard or def.Blade }
	local s = if def.Big then 2 else 1
	task.spawn(function()
		local ok, err = pcall(Body[kill[1]] or Body.Poof, character, pos, d, s)
		if not ok then
			warn("[KillFx] " .. tostring(err))
			hideBody(character)
		end
	end)
	for i = 2, #kill do
		local f = Extra[kill[i]]
		if f then
			task.spawn(f, pos, d, s)
		end
	end
end

KillFx.Bodies = Body
KillFx.Extras = Extra

return KillFx
