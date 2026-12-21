-- SwordModel (ModuleScript in ReplicatedStorage)
-- Builds every sword from parts (no free models): an invisible "Handle" with the blade, guard,
-- grip and pommel welded on, plus the sword's glow, trail and particle aura.
-- Used for the sword in your hand, the floating swords on the crates and the menu pictures.
--   Shape  : Long, Broad, Saber, Katana, Jagged, Twin, Crystal, Energy, Flame, Greatblade, Runeblade
--            (Classic = the classic Roblox mesh)
--   Hilt   : Cross, Curved, Wings, Spiked, Disc
--   Pommel : Ball, Gem, Spike, Ring
--   Aura   : None, Embers, Electric, Sparkles, Void, Leaves, Toxic, Bubbles, Fire, Snow, Smoke, Stars, Rainbow
-- SwordModel.build returns (handle, grip). Handle space: the hand holds at z = -1.5, the blade points +Z.

local Config = require(script.Parent:WaitForChild("SwordConfig"))

local SwordModel = {}

SwordModel.MESH = "rbxasset://fonts/sword.mesh"
SwordModel.TEXTURE = "rbxasset://textures/SwordTexture.png"
SwordModel.CLASSIC_GRIP = CFrame.new(0, 0, -1.5, 0, 0, 1, 1, 0, 0, 0, 1, 0)
local CLASSIC_LUNGE = CFrame.new(0, 0, -1.5, 0, -1, 0, -1, 0, 0, 0, 0, -1)
SwordModel.LUNGE_TURN = SwordModel.CLASSIC_GRIP:Inverse() * CLASSIC_LUNGE

local MATERIALS = {
	Metal = Enum.Material.Metal,
	Neon = Enum.Material.Neon,
	Glass = Enum.Material.Glass,
	ForceField = Enum.Material.ForceField,
	Wood = Enum.Material.Wood,
}

local TEX = {
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	sparks = "rbxasset://textures/particles/fire_sparks_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	glow = "rbxasset://textures/particles/forcefield_glow_main.dds",
}

local function classicHandle()
	local handle = Instance.new("Part")
	handle.Size = Vector3.new(1, 0.8, 4)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = SwordModel.MESH
	mesh.TextureId = SwordModel.TEXTURE
	mesh.Parent = handle
	return handle
end

-- Builder: every piece is welded to the handle at an offset (kept in the Weld so place() can move it)
local function newBuilder(handle, scale)
	local b = {}
	local function sc(cf)
		return CFrame.new(cf.Position * scale) * cf.Rotation
	end
	function b.add(class, size, cf, color, material, transparency, shape)
		local p = Instance.new(class)
		if shape then
			p.Shape = shape
		end
		p.Size = size * scale
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Transparency = transparency or 0
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = handle.CFrame * sc(cf)
		local w = Instance.new("Weld")
		w.Part0 = handle
		w.Part1 = p
		w.C0 = sc(cf)
		w.Parent = p
		p.Parent = handle
		return p
	end
	function b.box(size, cf, color, mat, tr)
		return b.add("Part", size, cf, color, mat, tr)
	end
	function b.ball(d, cf, color, mat, tr)
		return b.add("Part", Vector3.new(d, d, d), cf, color, mat, tr, Enum.PartType.Ball)
	end
	function b.cyl(len, d, cf, color, mat, tr) -- cylinder along the frame's X axis
		return b.add("Part", Vector3.new(len, d, d), cf, color, mat, tr, Enum.PartType.Cylinder)
	end
	-- half of a pointed tip: a triangle in the blade plane (X = width, Z = length) in frame F
	function b.half(F, zBase, w, L, t, side, x0, color, mat, tr)
		local vX, vY, vZ = Vector3.new(0, side, 0), Vector3.new(side, 0, 0), Vector3.new(0, 0, -1)
		local pos = Vector3.new(x0 + side * w / 4, 0, zBase + L / 2)
		return b.add("WedgePart", Vector3.new(t, w / 2, L), F * CFrame.fromMatrix(pos, vX, vY, vZ), color, mat, tr)
	end
	function b.tip(F, zBase, w, L, t, color, mat, tr)
		b.half(F, zBase, w, L, t, 1, 0, color, mat, tr)
		b.half(F, zBase, w, L, t, -1, 0, color, mat, tr)
	end
	return b
end

local Z0 = -0.8 -- where the blade starts (just above the guard)

-- Blades ---------------------------------------------------------------------------------------
local Blades = {}

local function fuller(b, F, len, color, mat, w)
	b.box(Vector3.new(w or 0.09, 0.135, len), F * CFrame.new(0, 0, Z0 + len / 2 + 0.05), color, mat)
end

function Blades.Long(b, d, bm, em)
	local F = CFrame.new()
	b.box(Vector3.new(0.42, 0.12, 2.5), CFrame.new(0, 0, Z0 + 1.25), d.Blade, bm)
	fuller(b, F, 2.3, d.Edge, em)
	b.tip(F, Z0 + 2.5, 0.42, 0.62, 0.12, d.Blade, bm)
	return 3.1
end

function Blades.Broad(b, d, bm, em)
	local F = CFrame.new()
	b.box(Vector3.new(0.74, 0.14, 2.4), CFrame.new(0, 0, Z0 + 1.2), d.Blade, bm)
	b.box(Vector3.new(0.08, 0.155, 2.1), CFrame.new(0.16, 0, Z0 + 1.1), d.Edge, em)
	b.box(Vector3.new(0.08, 0.155, 2.1), CFrame.new(-0.16, 0, Z0 + 1.1), d.Edge, em)
	b.tip(F, Z0 + 2.4, 0.74, 0.7, 0.14, d.Blade, bm)
	return 3.1
end

-- curved blades: segments along an arc bending toward +X
local function curved(b, d, bm, em, segs, segLen, width, bend, edgeSide)
	local F = CFrame.new(0, 0, Z0)
	for i = 1, segs do
		local mid = F * CFrame.new(0, 0, segLen / 2)
		b.box(Vector3.new(width, 0.11, segLen + 0.04), mid, d.Blade, bm)
		if edgeSide then
			b.box(Vector3.new(0.06, 0.12, segLen + 0.04), mid * CFrame.new(width / 2, 0, 0), d.Edge, em)
		else
			b.box(Vector3.new(0.08, 0.125, segLen + 0.04), mid, d.Edge, em)
		end
		F = F * CFrame.new(0, 0, segLen) * CFrame.Angles(0, math.rad(bend), 0)
	end
	b.tip(F, 0, width, 0.55, 0.11, d.Blade, bm)
	if edgeSide then
		b.half(F, 0, 0.12, 0.5, 0.12, 1, width / 2 - 0.06, d.Edge, em)
	end
	return segs * segLen + 0.55
end

function Blades.Saber(b, d, bm, em)
	return curved(b, d, bm, em, 6, 0.42, 0.36, 3.2, false)
end

function Blades.Katana(b, d, bm, em)
	return curved(b, d, bm, em, 8, 0.36, 0.26, 1.7, true)
end

function Blades.Jagged(b, d, bm, em)
	local F = CFrame.new()
	b.box(Vector3.new(0.4, 0.12, 2.4), CFrame.new(0, 0, Z0 + 1.2), d.Blade, bm)
	fuller(b, F, 2.1, d.Edge, em, 0.07)
	for i = 0, 3 do
		local z = Z0 + 0.35 + i * 0.52
		b.half(F, z, 0.38, 0.42, 0.11, 1, 0.2, d.Edge, em)
		b.half(F, z, 0.38, 0.42, 0.11, -1, -0.2, d.Edge, em)
	end
	b.tip(F, Z0 + 2.4, 0.4, 0.75, 0.12, d.Blade, bm)
	return 3.15
end

function Blades.Twin(b, d, bm, em)
	b.box(Vector3.new(0.5, 0.12, 1.5), CFrame.new(0, 0, Z0 + 0.75), d.Blade, bm)
	fuller(b, CFrame.new(), 1.3, d.Edge, em)
	for _, side in ipairs({ 1, -1 }) do
		local F = CFrame.new(0.16 * side, 0, Z0 + 1.45) * CFrame.Angles(0, math.rad(5 * side), 0)
		b.box(Vector3.new(0.17, 0.11, 1.2), F * CFrame.new(0, 0, 0.6), d.Blade, bm)
		b.box(Vector3.new(0.05, 0.12, 1.1), F * CFrame.new(0, 0, 0.55), d.Edge, em)
		b.tip(F, 1.2, 0.17, 0.45, 0.11, d.Blade, bm)
	end
	return 3.1
end

function Blades.Crystal(b, d, bm, em)
	local F = CFrame.new()
	b.box(Vector3.new(0.1, 0.1, 2.5), CFrame.new(0, 0, Z0 + 1.25), d.Edge, em)
	local sizes = { 0.5, 0.56, 0.52, 0.47, 0.42, 0.36, 0.3 }
	for i, s in ipairs(sizes) do
		local z = Z0 + 0.25 + (i - 1) * 0.36
		b.box(Vector3.new(s, 0.14, s), CFrame.new(0, 0, z) * CFrame.Angles(0, math.rad(45), 0), d.Blade, bm, if bm == Enum.Material.Glass then 0.15 else 0)
	end
	b.tip(F, Z0 + 2.4, 0.26, 0.6, 0.13, d.Blade, bm)
	return 3.0
end

function Blades.Energy(b, d, bm, em)
	local F = CFrame.new()
	b.box(Vector3.new(0.14, 0.07, 2.6), CFrame.new(0, 0, Z0 + 1.3), d.Edge, Enum.Material.Neon)
	b.tip(F, Z0 + 2.6, 0.14, 0.4, 0.07, d.Edge, Enum.Material.Neon)
	local shell = if bm == Enum.Material.ForceField then 0 else 0.45
	b.box(Vector3.new(0.34, 0.16, 2.6), CFrame.new(0, 0, Z0 + 1.3), d.Blade, bm, shell)
	b.tip(F, Z0 + 2.6, 0.34, 0.55, 0.16, d.Blade, bm, shell)
	-- emitter ring at the base of the blade
	b.cyl(0.12, 0.42, CFrame.new(0, 0, Z0 + 0.02) * CFrame.Angles(0, math.rad(90), 0), d.Edge, Enum.Material.Neon)
	return 3.15
end

function Blades.Flame(b, d, bm, em)
	local F = CFrame.new(0, 0, Z0)
	for i = 1, 6 do
		local ang = if i % 2 == 0 then -9 else 9
		local seg = F * CFrame.Angles(0, math.rad(ang), 0)
		b.box(Vector3.new(0.4, 0.12, 0.46), seg * CFrame.new(0, 0, 0.23), d.Blade, bm)
		b.box(Vector3.new(0.08, 0.13, 0.46), seg * CFrame.new(0, 0, 0.23), d.Edge, em)
		F = F * CFrame.new(math.sin(math.rad(ang)) * 0.06, 0, 0.42)
	end
	b.tip(F, 0, 0.4, 0.62, 0.12, d.Blade, bm)
	return 3.15
end

-- godly-only shapes
function Blades.Greatblade(b, d, bm, em)
	local F = CFrame.new()
	b.box(Vector3.new(0.82, 0.15, 2.4), CFrame.new(0, 0, Z0 + 1.2), d.Blade, bm)
	b.box(Vector3.new(0.16, 0.17, 2.5), CFrame.new(0, 0, Z0 + 1.25), d.Edge, Enum.Material.Neon)
	for i = 0, 2 do
		local z = Z0 + 0.5 + i * 0.62
		b.half(F, z, 0.42, 0.5, 0.13, 1, 0.41, d.Edge, em)
		b.half(F, z, 0.42, 0.5, 0.13, -1, -0.41, d.Edge, em)
	end
	b.tip(F, Z0 + 2.4, 0.82, 0.8, 0.15, d.Blade, bm)
	b.tip(F, Z0 + 2.45, 0.16, 0.6, 0.17, d.Edge, Enum.Material.Neon)
	return 3.2
end

function Blades.Runeblade(b, d, bm, em)
	local F = CFrame.new()
	b.box(Vector3.new(0.5, 0.13, 2.5), CFrame.new(0, 0, Z0 + 1.25), d.Blade, bm)
	b.box(Vector3.new(0.12, 0.14, 2.6), CFrame.new(0, 0, Z0 + 1.3), d.Edge, Enum.Material.Neon)
	for i = 0, 3 do -- glowing rune notches down the blade
		b.box(Vector3.new(0.3, 0.145, 0.06), CFrame.new(0, 0, Z0 + 0.4 + i * 0.5), d.Edge, Enum.Material.Neon)
	end
	b.tip(F, Z0 + 2.5, 0.5, 0.7, 0.13, d.Blade, bm)
	-- floating crystal shards beside the blade
	for _, side in ipairs({ 1, -1 }) do
		for i = 0, 1 do
			b.box(Vector3.new(0.2, 0.1, 0.2), CFrame.new(0.5 * side, 0, Z0 + 0.9 + i * 0.9 + (if side > 0 then 0.3 else 0)) * CFrame.Angles(0, math.rad(45), 0), d.Edge, Enum.Material.Neon)
		end
	end
	return 3.2
end

-- extra pieces every godly gets: a glowing halo around the blade and two floating shards by the tip
local function godlyDecor(b, d, len)
	b.cyl(0.07, 0.95, CFrame.new(0, 0, Z0 + len * 0.42) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(20), 0, 0), d.Edge, Enum.Material.Neon, 0.1)
	for _, side in ipairs({ 1, -1 }) do
		b.box(Vector3.new(0.16, 0.08, 0.16), CFrame.new(0.42 * side, 0, Z0 + len * 0.78) * CFrame.Angles(0, math.rad(45), 0), d.Edge, Enum.Material.Neon)
	end
end

-- Hilts (guards) --------------------------------------------------------------------------------
local Hilts = {}
local GZ = -0.88

function Hilts.Cross(b, d)
	b.box(Vector3.new(1.2, 0.2, 0.22), CFrame.new(0, 0, GZ), d.Guard, Enum.Material.Metal)
	b.ball(0.26, CFrame.new(0.6, 0, GZ), d.Guard, Enum.Material.Metal)
	b.ball(0.26, CFrame.new(-0.6, 0, GZ), d.Guard, Enum.Material.Metal)
end

function Hilts.Curved(b, d)
	b.box(Vector3.new(0.36, 0.22, 0.24), CFrame.new(0, 0, GZ), d.Guard, Enum.Material.Metal)
	b.box(Vector3.new(0.62, 0.18, 0.18), CFrame.new(0.42, 0, GZ + 0.1) * CFrame.Angles(0, math.rad(-28), 0), d.Guard, Enum.Material.Metal)
	b.box(Vector3.new(0.62, 0.18, 0.18), CFrame.new(-0.42, 0, GZ + 0.1) * CFrame.Angles(0, math.rad(28), 0), d.Guard, Enum.Material.Metal)
end

function Hilts.Wings(b, d, em)
	-- two blades swept up towards the sword like wings
	for _, side in ipairs({ 1, -1 }) do
		local F = CFrame.new(0.14 * side, 0, GZ - 0.04) * CFrame.Angles(0, math.rad(58 * side), 0)
		b.tip(F, 0, 0.34, 0.8, 0.15, d.Guard, Enum.Material.Metal)
		b.half(F, 0.05, 0.12, 0.55, 0.16, 1, 0, d.Edge, em)
	end
	b.box(Vector3.new(0.42, 0.22, 0.3), CFrame.new(0, 0, GZ), d.Guard, Enum.Material.Metal)
	b.ball(0.22, CFrame.new(0, 0.08, GZ), d.Edge, em)
end

function Hilts.Spiked(b, d)
	b.box(Vector3.new(0.9, 0.2, 0.24), CFrame.new(0, 0, GZ), d.Guard, Enum.Material.Metal)
	for _, side in ipairs({ 1, -1 }) do
		b.tip(CFrame.new(0.45 * side, 0, GZ) * CFrame.Angles(0, math.rad(90 * side), 0), 0, 0.2, 0.36, 0.18, d.Guard, Enum.Material.Metal)
	end
	b.tip(CFrame.new(0, 0, GZ + 0.05), 0, 0.22, 0.32, 0.16, d.Guard, Enum.Material.Metal)
end

function Hilts.Disc(b, d, em)
	b.cyl(0.14, 0.9, CFrame.new(0, 0, GZ) * CFrame.Angles(0, math.rad(90), 0), d.Guard, Enum.Material.Metal)
	b.cyl(0.16, 0.5, CFrame.new(0, 0, GZ) * CFrame.Angles(0, math.rad(90), 0), d.Edge, em)
end

-- Pommels ---------------------------------------------------------------------------------------
local Pommels = {}
local PZ = -2.08

function Pommels.Ball(b, d)
	b.ball(0.32, CFrame.new(0, 0, PZ), d.Guard, Enum.Material.Metal)
end

function Pommels.Gem(b, d, em)
	b.box(Vector3.new(0.22, 0.22, 0.12), CFrame.new(0, 0, PZ + 0.08), d.Guard, Enum.Material.Metal)
	b.ball(0.28, CFrame.new(0, 0, PZ - 0.06), d.Edge, em)
end

function Pommels.Spike(b, d)
	b.box(Vector3.new(0.24, 0.24, 0.12), CFrame.new(0, 0, PZ + 0.08), d.Guard, Enum.Material.Metal)
	b.tip(CFrame.new(0, 0, PZ + 0.04) * CFrame.Angles(0, math.pi, 0), 0, 0.26, 0.34, 0.2, d.Guard, Enum.Material.Metal)
end

function Pommels.Ring(b, d, em)
	b.cyl(0.08, 0.42, CFrame.new(0, 0, PZ - 0.08) * CFrame.Angles(0, 0, math.rad(90)), d.Guard, Enum.Material.Metal)
	b.ball(0.18, CFrame.new(0, 0, PZ - 0.08), d.Edge, em)
end

-- Auras (particles along the blade) -----------------------------------------------------------
local function seq(a, b2)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b2) })
end

local AURAS = {
	Embers = function(d)
		return { Texture = TEX.sparks, Color = ColorSequence.new(d.Edge, d.Blade), Size = seq(0.18, 0), Speed = NumberRange.new(0.5, 1.5), Lifetime = NumberRange.new(0.6, 1), Acceleration = Vector3.new(0, 3, 0) }
	end,
	Electric = function(d)
		return { Texture = TEX.sparks, Color = ColorSequence.new(d.Edge), Size = seq(0.3, 0.05), Speed = NumberRange.new(2, 4), Lifetime = NumberRange.new(0.12, 0.25), RotSpeed = NumberRange.new(-400, 400) }
	end,
	Sparkles = function(d)
		return { Texture = TEX.sparkle, Color = ColorSequence.new(d.Blade, d.Edge), Size = seq(0.3, 0), Speed = NumberRange.new(0.2, 0.6), Lifetime = NumberRange.new(0.5, 0.9) }
	end,
	Void = function(d)
		return { Texture = TEX.smoke, Color = ColorSequence.new(Color3.new(0, 0, 0), d.Edge), Size = seq(0.45, 0.1), Speed = NumberRange.new(0.2, 0.5), Lifetime = NumberRange.new(0.6, 1.1), Acceleration = Vector3.new(0, 1, 0), Transparency = seq(0.3, 1), LightEmission = 0.4 }
	end,
	Leaves = function(d)
		return { Texture = TEX.sparkle, Color = ColorSequence.new(d.Edge, d.Blade), Size = seq(0.28, 0.1), Speed = NumberRange.new(0.3, 0.8), Lifetime = NumberRange.new(0.8, 1.4), Acceleration = Vector3.new(0, -1.5, 0), RotSpeed = NumberRange.new(-120, 120) }
	end,
	Toxic = function(d)
		return { Texture = TEX.smoke, Color = ColorSequence.new(d.Blade, d.Edge), Size = seq(0.35, 0.6), Speed = NumberRange.new(0.3, 0.6), Lifetime = NumberRange.new(0.6, 1), Acceleration = Vector3.new(0, 1.5, 0), Transparency = seq(0.4, 1), LightEmission = 0.6 }
	end,
	Bubbles = function(d)
		return { Texture = TEX.glow, Color = ColorSequence.new(d.Edge), Size = seq(0.18, 0.28), Speed = NumberRange.new(0.3, 0.8), Lifetime = NumberRange.new(0.7, 1.2), Acceleration = Vector3.new(0, 2, 0), Transparency = seq(0.3, 1) }
	end,
	Fire = function(d)
		return { Texture = TEX.fire, Color = ColorSequence.new(d.Edge, d.Blade), Size = seq(0.5, 0), Speed = NumberRange.new(0.8, 1.6), Lifetime = NumberRange.new(0.35, 0.6), Acceleration = Vector3.new(0, 4, 0), RotSpeed = NumberRange.new(-90, 90) }
	end,
	Snow = function(_d)
		return { Texture = TEX.sparkle, Color = ColorSequence.new(Color3.fromRGB(235, 248, 255)), Size = seq(0.22, 0.05), Speed = NumberRange.new(0.2, 0.5), Lifetime = NumberRange.new(1, 1.6), Acceleration = Vector3.new(0, -1, 0) }
	end,
	Smoke = function(d)
		return { Texture = TEX.smoke, Color = ColorSequence.new(Color3.fromRGB(30, 28, 36), d.Edge), Size = seq(0.4, 0.8), Speed = NumberRange.new(0.2, 0.4), Lifetime = NumberRange.new(0.8, 1.3), Transparency = seq(0.5, 1), LightEmission = 0.1 }
	end,
	Stars = function(d)
		return {
			Texture = TEX.sparkle,
			Color = ColorSequence.new(d.Edge, Color3.new(1, 1, 1)),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(1, 0) }),
			Speed = NumberRange.new(0.1, 0.3),
			Lifetime = NumberRange.new(0.8, 1.4),
		}
	end,
	Rainbow = function(_d)
		return {
			Texture = TEX.sparkle,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 70)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 120)),
				ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 90, 255)),
			}),
			Size = seq(0.35, 0),
			Speed = NumberRange.new(0.3, 0.8),
			Lifetime = NumberRange.new(0.7, 1.2),
		}
	end,
}

local function addAura(b, handle, d, order, len, scale)
	local make = AURAS[d.Aura or "None"]
	if not make or order < 2 then
		return
	end
	local zone = b.box(Vector3.new(0.4, 0.12, len - 0.4), CFrame.new(0, 0, Z0 + (len - 0.4) / 2 + 0.2), Color3.new(), nil, 1)
	zone.Name = "AuraZone"
	local props = make(d)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Aura"
	pe.LightEmission = props.LightEmission or 1
	pe.Rate = ({ 0, 5, 9, 15, 26 })[order]
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Transparency = props.Transparency or seq(0.1, 1)
	pe.LockedToPart = false
	for k, v in pairs(props) do
		if k ~= "Transparency" and k ~= "LightEmission" then
			if k == "Size" then
				local kps = {}
				for _, kp in ipairs(v.Keypoints) do
					table.insert(kps, NumberSequenceKeypoint.new(kp.Time, kp.Value * scale))
				end
				v = NumberSequence.new(kps)
			end
			(pe :: any)[k] = v
		end
	end
	pe.Parent = zone
	if order == 5 then
		-- godlies get a second, brighter layer of glints
		local glint = Instance.new("ParticleEmitter")
		glint.Name = "Glint"
		glint.Texture = TEX.sparkle
		glint.Color = ColorSequence.new(d.Edge, Color3.new(1, 1, 1))
		glint.LightEmission = 1
		glint.Rate = 10
		glint.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.5 * scale), NumberSequenceKeypoint.new(1, 0) })
		glint.Lifetime = NumberRange.new(0.4, 0.7)
		glint.Speed = NumberRange.new(0, 0.2)
		glint.Parent = zone
	end
	local _ = handle
end

function SwordModel.build(def, scale)
	scale = scale or 1
	local order = Config.Rarities[def.Rarity].Order
	local handle
	local len = 3.1
	if def.Shape == "Classic" or not def.Shape then
		handle = classicHandle()
		handle.Size *= scale
		local m = handle:FindFirstChildOfClass("SpecialMesh")
		if m then
			m.Scale = Vector3.new(scale, scale, scale)
		end
	else
		handle = Instance.new("Part")
		handle.Size = Vector3.new(1, 0.8, 4) * scale
		handle.Transparency = 1
		handle.CFrame = CFrame.new()
		local b = newBuilder(handle, scale)
		local bm = MATERIALS[def.Material] or Enum.Material.Metal
		local em = if order >= 2 then Enum.Material.Neon else Enum.Material.Metal
		local d = { Blade = def.Blade, Edge = def.Edge or def.Blade, Guard = def.Guard }
		len = (Blades[def.Shape] or Blades.Long)(b, d, bm, em)
		;(Hilts[def.Hilt] or Hilts.Cross)(b, d, em)
		;(Pommels[def.Pommel] or Pommels.Ball)(b, d, em)
		if order == 5 and def.Shape ~= "Runeblade" then
			godlyDecor(b, d, len)
		end
		-- grip: wrapped handle
		local wrap = def.Guard:Lerp(Color3.new(0, 0, 0), 0.55)
		b.cyl(1.05, 0.22, CFrame.new(0, 0, -1.48) * CFrame.Angles(0, math.rad(90), 0), wrap, Enum.Material.Fabric)
		for _, z in ipairs({ -1.15, -1.48, -1.81 }) do
			b.cyl(0.06, 0.25, CFrame.new(0, 0, z) * CFrame.Angles(0, math.rad(90), 0), def.Guard, Enum.Material.Metal)
		end
		addAura(b, handle, def, order, len, scale)
		if order >= 4 or def.Shape == "Energy" or bm == Enum.Material.Neon then
			local light = Instance.new("PointLight")
			light.Color = def.Edge or def.Blade
			light.Range = (if order == 5 then 10 else 6) * scale
			light.Brightness = if order == 5 then 1.6 else 0.9
			light.Parent = handle
		end
	end
	handle.Name = "Handle"
	handle.CanCollide = false
	handle.Massless = true
	handle.CastShadow = false

	-- swing trail along the blade (uncommon and up)
	if order >= 2 then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0, Z0 + 0.3) * scale
		a0.Parent = handle
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, 0, Z0 + len) * scale
		a1.Parent = handle
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.1 + order * 0.04
		trail.Color = ColorSequence.new(def.Edge or def.Blade, def.Blade)
		trail.Transparency = seq(if order >= 4 then 0.15 else 0.5, 1)
		trail.LightEmission = 1
		trail.FaceCamera = true
		trail.Parent = handle
	end
	return handle, SwordModel.CLASSIC_GRIP
end

-- moves a built sword (handle + welded pieces) to `cf` without needing physics (menus, displays)
function SwordModel.place(handle, cf)
	handle.CFrame = cf
	for _, p in ipairs(handle:GetChildren()) do
		if p:IsA("BasePart") then
			local w = p:FindFirstChildOfClass("Weld")
			if w then
				p.CFrame = cf * w.C0
			end
		end
	end
end

-- CFrame that shows a built sword blade-up at `center`, centred on its middle
function SwordModel.uprightCFrame(center, grip, tilt)
	local rot = grip - grip.Position
	return CFrame.new(center) * CFrame.Angles(0, 0, tilt or 0) * rot:Inverse() * CFrame.new(0, 0, -0.3)
end

return SwordModel
