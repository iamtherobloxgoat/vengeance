-- SwordModel (ModuleScript in ReplicatedStorage)
-- Builds the look of any sword out of parts, welded to a Handle part.
-- Used for the swords you hold and the floating swords on the crate pedestals.
-- The blade points along the Handle's +Z axis; the grip is at the -Z end.

local Config = require(script.Parent:WaitForChild("SwordConfig"))

local SwordModel = {}

local function weldPart(handle, offset, props)
	local p = Instance.new("Part")
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	p.CFrame = handle.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = p
	w.Parent = p
	p.Parent = handle
	return p
end

-- handle: an existing Part (its CFrame is where the sword is built). Returns the blade part.
function SwordModel.decorate(handle, def)
	local L = Config.Combat.Length
	local H = L + 1.2
	local order = Config.Rarities[def.Rarity].Order
	local glowing = order >= 3
	local bladeMat = if order >= 4 then Enum.Material.Neon elseif order == 3 then Enum.Material.Glass else Enum.Material.Metal

	local blade = weldPart(handle, CFrame.new(0, 0, 0.6), {
		Name = "Blade",
		Size = Vector3.new(0.55, 0.14, L),
		Color = def.Blade,
		Material = bladeMat,
		Reflectance = if bladeMat == Enum.Material.Metal then 0.25 else 0,
	})
	weldPart(handle, CFrame.new(0, 0, 0.6 + L / 2 + 0.17), { Name = "Tip", Size = Vector3.new(0.3, 0.12, 0.35), Color = def.Blade, Material = bladeMat })
	if glowing then
		-- neon edge strip down the blade
		weldPart(handle, CFrame.new(0, 0, 0.6), { Name = "Edge", Size = Vector3.new(0.12, 0.16, L * 0.9), Color = def.Guard, Material = Enum.Material.Neon })
	end
	weldPart(handle, CFrame.new(0, 0, -H / 2 + 1.1), {
		Name = "Guard",
		Size = Vector3.new(if order >= 4 then 2.1 else 1.7, 0.3, 0.32),
		Color = def.Guard,
		Material = if order >= 4 then Enum.Material.Neon else Enum.Material.Metal,
	})
	weldPart(handle, CFrame.new(0, 0, -H / 2 + 0.5), { Name = "Grip", Size = Vector3.new(0.32, 0.32, 1), Color = Color3.fromRGB(55, 38, 25), Material = Enum.Material.Fabric })
	weldPart(handle, CFrame.new(0, 0, -H / 2 - 0.05), { Name = "Pommel", Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), Color = def.Guard, Material = Enum.Material.Metal })

	if order >= 2 then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0, -L / 2 + 0.3)
		a0.Parent = blade
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, 0, L / 2)
		a1.Parent = blade
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.1 + order * 0.05
		trail.Color = ColorSequence.new(def.Blade, def.Guard)
		trail.Transparency = NumberSequence.new(if order >= 4 then 0.1 else 0.5, 1)
		trail.LightEmission = 0.7
		trail.Parent = blade
	end
	if order >= 4 then
		local s = Instance.new("Sparkles")
		s.SparkleColor = def.Blade
		s.Parent = blade
		local light = Instance.new("PointLight")
		light.Color = def.Blade
		light.Range = if order == 5 then 12 else 8
		light.Brightness = if order == 5 then 2 else 1.2
		light.Parent = blade
	end
	if order == 5 then
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(def.Blade, def.Guard)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new(0.35, 0)
		pe.Transparency = NumberSequence.new(0.1, 1)
		pe.Lifetime = NumberRange.new(0.5, 0.9)
		pe.Rate = 25
		pe.Speed = NumberRange.new(0.5, 1.5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Parent = blade
	end
	return blade
end

return SwordModel
