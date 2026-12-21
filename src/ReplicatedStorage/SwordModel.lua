-- SwordModel (ModuleScript in ReplicatedStorage)
-- Builds every sword from the smooth classic Roblox sword mesh (built into Roblox, not a free model),
-- stretched to each sword type's proportions and coloured: metal-tinted for commons/uncommons,
-- glowing for rares and up, plus a glow outline (legendary+), halo and orbs (godly), trail and aura.
-- Used for the sword in your hand, the floating swords on the crates and the menu pictures.
--   Shape  : Long, Broad, Saber, Katana, Jagged, Twin, Crystal, Energy, Flame, Greatblade, Runeblade
--            (sets the sword's proportions; Classic = untouched classic sword)
--   Aura   : None, Embers, Electric, Sparkles, Void, Leaves, Toxic, Bubbles, Fire, Snow, Smoke, Stars, Rainbow
-- SwordModel.build returns (handle, grip). Handle space: the hand holds at z = -1.5, the blade points +Z.

local Config = require(script.Parent:WaitForChild("SwordConfig"))

local SwordModel = {}

SwordModel.MESH = "rbxasset://fonts/sword.mesh"
SwordModel.TEXTURE = "rbxasset://textures/SwordTexture.png"
SwordModel.CLASSIC_GRIP = CFrame.new(0, 0, -1.5, 0, 0, 1, 1, 0, 0, 0, 1, 0)
local CLASSIC_LUNGE = CFrame.new(0, 0, -1.5, 0, -1, 0, -1, 0, 0, 0, 0, -1)
SwordModel.LUNGE_TURN = SwordModel.CLASSIC_GRIP:Inverse() * CLASSIC_LUNGE


local TEX = {
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	sparks = "rbxasset://textures/particles/fire_sparks_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	glow = "rbxasset://textures/particles/forcefield_glow_main.dds",
}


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

-- proportions of the classic sword mesh for each sword type: (width, thickness, length)
local PROFILES = {
	Classic = Vector3.new(1, 1, 1),
	Long = Vector3.new(1, 1, 1.05),
	Broad = Vector3.new(1.35, 1.1, 1.05),
	Saber = Vector3.new(0.85, 1, 1.12),
	Katana = Vector3.new(0.65, 0.9, 1.28),
	Jagged = Vector3.new(1.15, 1, 1.08),
	Twin = Vector3.new(1.2, 1, 1.1),
	Crystal = Vector3.new(1.05, 1.1, 1.12),
	Energy = Vector3.new(0.8, 0.9, 1.18),
	Flame = Vector3.new(1.1, 1, 1.12),
	Greatblade = Vector3.new(1.55, 1.2, 1.22),
	Runeblade = Vector3.new(1.25, 1.1, 1.2),
}

-- one copy of the classic sword mesh, stretched to the sword's proportions with the hilt kept
-- in the hand (the mesh is centred, so longer swords are shifted forward)
local function swordMesh(part, prof, scale, textured, tint, grow)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.FileMesh
	m.MeshId = SwordModel.MESH
	m.TextureId = if textured then SwordModel.TEXTURE else ""
	if textured and tint then
		local mx = math.max(tint.R, tint.G, tint.B, 0.01)
		m.VertexColor = Vector3.new(tint.R / mx, tint.G / mx, tint.B / mx) * 1.1
	end
	m.Scale = prof * scale * (grow or 1)
	m.Offset = Vector3.new(0, 0, (prof.Z - 1) * 1.5 * scale)
	m.Parent = part
	return m
end

function SwordModel.build(def, scale)
	scale = scale or 1
	local order = Config.Rarities[def.Rarity].Order
	local prof = PROFILES[def.Shape or "Classic"] or PROFILES.Long
	local handle = Instance.new("Part")
	handle.Size = Vector3.new(1, 0.8, 4) * scale
	handle.CFrame = CFrame.new()
	local edge = def.Edge or def.Blade
	if def.Shape == "Classic" or not def.Shape then
		swordMesh(handle, prof, scale, true, nil)
	elseif order <= 2 then
		-- commons and uncommons: the metal sword, tinted in its colour
		swordMesh(handle, prof, scale, true, def.Blade)
	else
		-- rares and up glow in their colour
		swordMesh(handle, prof, scale, false)
		handle.Color = def.Blade
		handle.Material = if def.Material == "ForceField" then Enum.Material.ForceField elseif def.Material == "Glass" then Enum.Material.Glass else Enum.Material.Neon
		if handle.Material == Enum.Material.Glass then
			handle.Transparency = 0.15
		end
	end
	local b = newBuilder(handle, scale)
	local len = 3.1 * prof.Z
	if order >= 4 then
		-- shimmering glow outline
		local shell = b.box(Vector3.new(1, 0.8, 4), CFrame.new(), edge, Enum.Material.ForceField)
		shell.Name = "Glow"
		swordMesh(shell, prof, scale, false, nil, 1.08)
	end
	if order == 5 then
		-- smooth halo ring and two floating orbs
		local halo = b.cyl(0.08, 1.1, CFrame.new(0, 0, Z0 + len * 0.45) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(18), 0, 0), edge, Enum.Material.Neon, 0.15)
		halo.Name = "Halo"
		for _, side in ipairs({ 1, -1 }) do
			b.ball(0.32, CFrame.new(0.55 * side, 0, Z0 + len * 0.75), edge, Enum.Material.Neon)
		end
	end
	if def.Aura and def.Aura ~= "None" then
		addAura(b, handle, def, order, len, scale)
	end
	if order >= 3 then
		local light = Instance.new("PointLight")
		light.Color = edge
		light.Range = (if order == 5 then 10 else 6) * scale
		light.Brightness = if order == 5 then 1.6 else 0.9
		light.Parent = handle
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
		trail.Color = ColorSequence.new(edge, def.Blade)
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
