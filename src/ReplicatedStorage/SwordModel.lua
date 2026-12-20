-- SwordModel (ModuleScript in ReplicatedStorage)
-- Builds the 3D look of any sword as a "Handle" part, used for the sword in your hand, the
-- floating swords on the crates and the 3D pictures in the menus.
--   * Swords with a Model use a real Roblox gear sword (templates in ReplicatedStorage.SwordModels,
--     loaded by GearLoader). Style "Real" keeps its textures; "Neon"/"Plastic" paint it the sword's colour.
--   * Everything else (and any model that didn't load) is the classic Roblox sword, tinted.
-- SwordModel.build returns (handle, grip) where grip is the Tool.Grip that holds it correctly.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent:WaitForChild("SwordConfig"))

local SwordModel = {}

SwordModel.MESH = "rbxasset://fonts/sword.mesh"
SwordModel.TEXTURE = "rbxasset://textures/SwordTexture.png"
SwordModel.CLASSIC_GRIP = CFrame.new(0, 0, -1.5, 0, 0, 1, 1, 0, 0, 0, 1, 0)
local CLASSIC_LUNGE = CFrame.new(0, 0, -1.5, 0, -1, 0, -1, 0, 0, 0, 0, -1)
-- the extra turn the classic lunge applies to the grip (works for any sword)
SwordModel.LUNGE_TURN = SwordModel.CLASSIC_GRIP:Inverse() * CLASSIC_LUNGE

local function tint(def)
	if def.Id == "Classic" then
		return Vector3.new(1, 1, 1)
	end
	local c = def.Blade
	local m = math.max(c.R, c.G, c.B, 0.01)
	return Vector3.new(c.R / m, c.G / m, c.B / m) * 1.15
end

local function classicHandle(def)
	local handle = Instance.new("Part")
	handle.Size = Vector3.new(1, 0.8, 4)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = SwordModel.MESH
	mesh.TextureId = SwordModel.TEXTURE
	mesh.VertexColor = tint(def)
	mesh.Parent = handle
	return handle, SwordModel.CLASSIC_GRIP
end

local function template(def)
	if not def.Model then
		return nil
	end
	local folder = ReplicatedStorage:FindFirstChild("SwordModels")
	return folder and folder:FindFirstChild(def.Model)
end

local function paint(handle, def, neon)
	for _, d in ipairs(handle:GetDescendants()) do
		if d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("Texture") then
			d:Destroy()
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
			d.VertexColor = Vector3.new(1, 1, 1)
		end
	end
	if handle:IsA("MeshPart") then
		handle.TextureID = ""
	end
	handle.Color = def.Blade
	handle.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	handle.Reflectance = 0
end

local function longestAxis(size)
	if size.X >= size.Y and size.X >= size.Z then
		return Vector3.new(1, 0, 0), size.X
	elseif size.Y >= size.Z then
		return Vector3.new(0, 1, 0), size.Y
	end
	return Vector3.new(0, 0, 1), size.Z
end

function SwordModel.build(def, scale)
	scale = scale or 1
	local handle, grip
	local tpl = template(def)
	if tpl then
		handle = tpl:Clone()
		local gv = handle:FindFirstChild("Grip")
		grip = if gv then gv.Value else SwordModel.CLASSIC_GRIP
		if gv then
			gv:Destroy()
		end
		if def.Style ~= "Real" then
			paint(handle, def, def.Style == "Neon")
		end
	else
		handle, grip = classicHandle(def)
	end
	handle.Name = "Handle"
	handle.CanCollide = false
	handle.Massless = true
	handle.CastShadow = false
	if scale ~= 1 then
		handle.Size *= scale
		for _, d in ipairs(handle:GetDescendants()) do
			if d:IsA("SpecialMesh") then
				d.Scale *= scale
			end
		end
	end

	-- effects by rarity
	local order = Config.Rarities[def.Rarity].Order
	local axis, len = longestAxis(handle.Size)
	if order >= 2 then
		local a0 = Instance.new("Attachment")
		a0.Position = axis * (len * 0.1)
		a0.Parent = handle
		local a1 = Instance.new("Attachment")
		a1.Position = axis * (len * 0.48)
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
	return handle, grip
end

-- CFrame that shows a built sword blade-up at `center` (the way it's held, turned upright)
function SwordModel.uprightCFrame(center, grip, tilt)
	local rot = grip - grip.Position
	return CFrame.new(center) * CFrame.Angles(0, 0, tilt or 0) * rot:Inverse()
end

return SwordModel
