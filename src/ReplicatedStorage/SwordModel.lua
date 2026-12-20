-- SwordModel (ModuleScript in ReplicatedStorage)
-- Every sword is the classic Roblox sword (Roblox's own built-in sword mesh and texture),
-- tinted in the sword's colour. Higher rarities add a swing trail, a glow and sparkles.
-- The handle is 1 x 0.8 x 4 like the original; the blade points along +Z.

local Config = require(script.Parent:WaitForChild("SwordConfig"))

local SwordModel = {}

SwordModel.MESH = "rbxasset://fonts/sword.mesh"
SwordModel.TEXTURE = "rbxasset://textures/SwordTexture.png"
SwordModel.HANDLE_SIZE = Vector3.new(1, 0.8, 4)

-- colour multiplier for the texture (1,1,1 = the normal grey classic sword)
function SwordModel.tint(def)
	if def.Id == "Classic" then
		return Vector3.new(1, 1, 1)
	end
	local c = def.Blade
	local m = math.max(c.R, c.G, c.B, 0.01)
	return Vector3.new(c.R / m, c.G / m, c.B / m) * 1.15
end

-- handle: the part to dress. scale: 1 for the sword in your hand, bigger for displays.
function SwordModel.decorate(handle, def, scale)
	scale = scale or 1
	local order = Config.Rarities[def.Rarity].Order
	handle.Size = SwordModel.HANDLE_SIZE * scale
	handle.Transparency = 0
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = SwordModel.MESH
	mesh.TextureId = SwordModel.TEXTURE
	mesh.Scale = Vector3.new(1, 1, 1) * scale
	mesh.VertexColor = SwordModel.tint(def)
	mesh.Parent = handle

	if order >= 2 then
		local a0 = Instance.new("Attachment")
		a0.Name = "TrailBottom"
		a0.Position = Vector3.new(0, 0, -0.6) * scale
		a0.Parent = handle
		local a1 = Instance.new("Attachment")
		a1.Name = "TrailTop"
		a1.Position = Vector3.new(0, 0, 2) * scale
		a1.Parent = handle
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.08 + order * 0.04
		trail.Color = ColorSequence.new(def.Blade, def.Guard)
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if order >= 4 then 0.2 else 0.55), NumberSequenceKeypoint.new(1, 1) })
		trail.LightEmission = 1
		trail.FaceCamera = true
		trail.Parent = handle
	end
	if order >= 4 then
		local light = Instance.new("PointLight")
		light.Color = def.Blade
		light.Range = (if order == 5 then 10 else 6) * scale
		light.Brightness = if order == 5 then 1.5 else 0.8
		light.Parent = handle
		local s = Instance.new("Sparkles")
		s.SparkleColor = def.Blade
		s.Parent = handle
	end
	if order == 5 then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(def.Blade, def.Guard)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3 * scale), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new(0.1, 1)
		pe.Lifetime = NumberRange.new(0.4, 0.8)
		pe.Rate = 25
		pe.Speed = NumberRange.new(0.3, 1)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = handle
	end
	return handle
end

return SwordModel
