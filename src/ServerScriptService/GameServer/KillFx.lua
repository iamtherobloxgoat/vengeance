-- KillFx (ModuleScript under GameServer)
-- Every sword has a kill effect, coloured with the sword's colours:
--   Common = Poof, Uncommon = Sparks, Rare = Shatter,
--   Legendary = its crate's theme (Lightning, Leaves, Splash, Flame, Freeze, BlackHole, Stars, Ascend),
--   Godly = a huge version of the theme with a shockwave and a sky beam.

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

-- Effects -------------------------------------------------------------------------------
local Fx = {}

function Fx.Poof(pos, def)
	burst(pos, 10, { Color3.fromRGB(220, 220, 220), def.Blade }, 1.2, 4, 3, 0.6, Enum.Material.SmoothPlastic)
	sound("rbxasset://sounds/snap.mp3", pos, 0.6)
end

function Fx.Sparks(pos, def)
	burst(pos, 22, { def.Blade, def.Guard, Color3.new(1, 1, 1) }, 0.45, 9, 8, 0.8)
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 0.5, 1.4)
end

function Fx.Shatter(pos, def, character)
	for _, p in ipairs(bodyParts(character)) do
		for _ = 1, 3 do
			local shard = fxPart({ Size = p.Size * 0.45, CFrame = p.CFrame, Color = def.Blade, Material = Enum.Material.Glass, Transparency = 0.2 })
			tween(shard, 0.9, { CFrame = p.CFrame * CFrame.new(rnd(5), math.random() * 4, rnd(5)) * CFrame.Angles(rnd(3), rnd(3), rnd(3)), Transparency = 1 })
			Debris:AddItem(shard, 1)
		end
	end
	hideBody(character)
	sound("rbxasset://sounds/glassbreak.wav", pos, 0.8)
end

function Fx.Lightning(pos, def, _character, scale)
	for n = 1, if scale > 1 then 4 else 1 do
		local top = pos + Vector3.new(rnd(6 * scale), 80, rnd(6 * scale))
		local last = top
		for i = 1, 9 do
			local nextPos = top:Lerp(pos, i / 9) + (if i < 9 then Vector3.new(rnd(3), 0, rnd(3)) else Vector3.zero)
			local seg = fxPart({ Size = Vector3.new(0.6 * scale, 0.6 * scale, (nextPos - last).Magnitude), CFrame = CFrame.lookAt((last + nextPos) / 2, nextPos), Color = if n % 2 == 0 then def.Guard else def.Blade })
			tween(seg, 0.5, { Transparency = 1 })
			Debris:AddItem(seg, 0.6)
			last = nextPos
		end
		task.wait(0.07)
	end
	local flash = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = pos, Color = def.Blade, Transparency = 0.2 })
	tween(flash, 0.4, { Size = Vector3.new(14, 14, 14) * scale, Transparency = 1 })
	Debris:AddItem(flash, 0.5)
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 1, 0.6)
end

function Fx.Leaves(pos, def, character, scale)
	burst(pos, math.floor(30 * scale), { def.Blade, def.Guard, Color3.fromRGB(60, 160, 50) }, 0.7, 10 * scale, 10 * scale, 1.4, Enum.Material.Grass)
	for i = 1, math.floor(6 * scale) do
		local a = i / (6 * scale) * math.pi * 2
		local vine = fxPart({ Size = Vector3.new(0.5, 0.5, 0.5), CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * 2, -2.5, math.sin(a) * 2)), Color = Color3.fromRGB(50, 130, 40), Material = Enum.Material.Grass })
		tween(vine, 0.5, { Size = Vector3.new(0.6, 6 * scale, 0.6), CFrame = vine.CFrame * CFrame.new(0, 3 * scale, 0) })
		task.delay(1, function()
			tween(vine, 0.4, { Transparency = 1 })
		end)
		Debris:AddItem(vine, 1.5)
	end
	hideBody(character)
	sound("rbxasset://sounds/action_jump.mp3", pos, 0.6, 0.7)
end

function Fx.Splash(pos, def, character, scale)
	local water = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), Position = pos, Color = def.Blade, Material = Enum.Material.Glass, Transparency = 0.3 })
	tween(water, 0.5, { Size = Vector3.new(12, 12, 12) * scale, Transparency = 1 })
	Debris:AddItem(water, 0.6)
	burst(pos, math.floor(30 * scale), { def.Blade, Color3.fromRGB(200, 240, 255) }, 0.6, 10 * scale, 14 * scale, 1.1, Enum.Material.Glass)
	hideBody(character)
	sound("rbxasset://sounds/impact_water.mp3", pos, 1)
end

function Fx.Flame(pos, def, character, scale)
	local pillar = fxPart({ Size = Vector3.new(3, 1, 3) * scale, CFrame = CFrame.new(pos - Vector3.new(0, 3, 0)), Color = def.Blade })
	tween(pillar, 0.35, { Size = Vector3.new(3 * scale, 30 * scale, 3 * scale), CFrame = CFrame.new(pos + Vector3.new(0, 12 * scale, 0)) })
	task.delay(0.5, function()
		tween(pillar, 0.5, { Transparency = 1, Size = Vector3.new(0.2, 30 * scale, 0.2) })
	end)
	Debris:AddItem(pillar, 1.1)
	local fire = Instance.new("Fire")
	fire.Size = 8 * scale
	fire.Heat = 20
	fire.Color = def.Blade
	fire.SecondaryColor = def.Guard
	fire.Parent = pillar
	burst(pos, math.floor(18 * scale), { def.Blade, def.Guard }, 0.6, 6 * scale, 16 * scale, 1)
	hideBody(character)
	sound("rbxasset://sounds/Rocket shot.wav", pos, 0.8, 0.8)
end

function Fx.Freeze(pos, def, character, scale)
	local block = fxPart({ Size = Vector3.new(5, 7, 5), CFrame = CFrame.new(pos), Color = def.Blade, Material = Enum.Material.Ice, Transparency = 0.35, Anchored = true })
	for _, p in ipairs(character:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	task.delay(1.2, function()
		burst(pos, math.floor(24 * scale), { def.Blade, Color3.new(1, 1, 1) }, 0.9, 9 * scale, 8 * scale, 0.9, Enum.Material.Ice)
		block:Destroy()
		hideBody(character)
		sound("rbxasset://sounds/glassbreak.wav", pos, 1, 0.8)
	end)
	Debris:AddItem(block, 1.3)
end

function Fx.BlackHole(pos, def, character, scale)
	local hole = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Position = pos, Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
	local halo = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), Position = pos, Color = def.Guard, Transparency = 0.5 })
	tween(hole, 0.4, { Size = Vector3.new(7, 7, 7) * scale })
	tween(halo, 0.4, { Size = Vector3.new(9, 9, 9) * scale })
	for _, p in ipairs(bodyParts(character)) do
		local ghost = fxPart({ Size = p.Size, CFrame = p.CFrame, Color = def.Blade })
		tween(ghost, 0.8, { CFrame = CFrame.new(pos), Size = Vector3.new(0.1, 0.1, 0.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(ghost, 0.9)
	end
	hideBody(character)
	task.delay(1, function()
		tween(hole, 0.25, { Size = Vector3.new(0.1, 0.1, 0.1) })
		tween(halo, 0.25, { Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 })
	end)
	Debris:AddItem(hole, 1.3)
	Debris:AddItem(halo, 1.3)
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 1, 0.3)
end

function Fx.Stars(pos, def, character, scale)
	for _ = 1, math.floor(14 * scale) do
		local star = fxPart({ Size = Vector3.new(0.8, 0.8, 0.8), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(45)), Color = if math.random() < 0.5 then def.Blade else def.Guard })
		local target = pos + Vector3.new(rnd(12 * scale), 4 + math.random() * 14 * scale, rnd(12 * scale))
		tween(star, 1.2, { Position = target, Orientation = Vector3.new(0, 360, 45), Transparency = 1 })
		Debris:AddItem(star, 1.3)
	end
	local nova = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Position = pos, Color = def.Guard, Transparency = 0.1 })
	tween(nova, 0.6, { Size = Vector3.new(16, 16, 16) * scale, Transparency = 1 })
	Debris:AddItem(nova, 0.7)
	hideBody(character)
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 0.8, 1.8)
end

function Fx.Ascend(pos, def, character, scale)
	for _, p in ipairs(bodyParts(character)) do
		local ghost = fxPart({ Size = p.Size, CFrame = p.CFrame, Color = def.Blade, Transparency = 0.2 })
		tween(ghost, 2, { CFrame = p.CFrame + Vector3.new(0, 18 * scale, 0), Transparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		Debris:AddItem(ghost, 2.1)
	end
	hideBody(character)
	local halo = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 3, 3), CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = def.Guard })
	tween(halo, 2, { CFrame = halo.CFrame + Vector3.new(0, 18 * scale, 0), Transparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	Debris:AddItem(halo, 2.1)
	beam(pos, def.Blade, 4 * scale, 1.6)
	sound("rbxasset://sounds/electronicpingshort.wav", pos, 0.9, 0.9)
end

function KillFx.play(swordDef, character)
	local root = character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso"))
	if not root then
		return
	end
	local pos = root.Position
	local f = Fx[swordDef.Effect] or Fx.Poof
	local scale = if swordDef.Big then 2 else 1
	task.spawn(f, pos, swordDef, character, scale)
	if swordDef.Big then
		ring(pos - Vector3.new(0, 2.5, 0), swordDef.Guard, 30, 0.8)
		task.delay(0.15, ring, pos - Vector3.new(0, 2.5, 0), swordDef.Blade, 22, 0.7)
		beam(pos, swordDef.Guard, 6, 1.2)
		sound("rbxasset://sounds/collide.wav", pos, 1, 0.5)
	end
end

return KillFx
