-- SwordModel (ModuleScript in ReplicatedStorage)
-- Builds the look of any sword, welded to a Handle part. Modern style:
-- a dark steel blade with a pointed tip, a coloured glowing edge and crossguard,
-- a wrapped grip and pommel. Higher rarities get trails, an aura and particles.
-- The blade points along the Handle's +Z axis; the grip is at the -Z end.

local Config = require(script.Parent:WaitForChild("SwordConfig"))

local SwordModel = {}

local STEEL = Color3.fromRGB(38, 40, 48)
local GRIP = Color3.fromRGB(22, 22, 26)

local function weld(handle, inst, offset)
	inst.CanCollide = false
	inst.CanQuery = false
	inst.CanTouch = false
	inst.Massless = true
	inst.CastShadow = false
	inst.CFrame = handle.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = inst
	w.Parent = inst
	inst.Parent = handle
	return inst
end

local function part(handle, offset, props, class)
	local p = Instance.new(class or "Part")
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	return weld(handle, p, offset)
end

function SwordModel.decorate(handle, def)
	local L = Config.Combat.Length
	local H = L + 1.2
	local order = Config.Rarities[def.Rarity].Order
	local accent = def.Blade
	local second = def.Guard
	local plain = def.Id == "Classic" or order == 1

	local bladeColor = if plain then Color3.fromRGB(175, 180, 190) else STEEL
	local bladeMat = if plain then Enum.Material.Metal else Enum.Material.SmoothPlastic
	local bladeLen = L - 0.5
	local bladeZ = -H / 2 + 1.25 + bladeLen / 2

	-- blade (thin and flat) with a darker fuller down the middle
	local blade = part(handle, CFrame.new(0, 0, bladeZ), { Name = "Blade", Size = Vector3.new(0.36, 0.07, bladeLen), Color = bladeColor, Material = bladeMat, Reflectance = if plain then 0.2 else 0.05 })
	part(handle, CFrame.new(0, 0, bladeZ - 0.1), { Name = "Fuller", Size = Vector3.new(0.1, 0.075, bladeLen * 0.8), Color = if plain then Color3.fromRGB(130, 135, 145) else Color3.fromRGB(20, 20, 26), Material = Enum.Material.SmoothPlastic })
	-- pointed tip: two diamonds (squares turned 45 degrees) taper the end to a point
	local tipZ = bladeZ + bladeLen / 2
	part(handle, CFrame.new(0, 0, tipZ) * CFrame.Angles(0, math.rad(45), 0), { Name = "TipA", Size = Vector3.new(0.255, 0.07, 0.255), Color = bladeColor, Material = bladeMat })
	part(handle, CFrame.new(0, 0, tipZ + 0.13) * CFrame.Angles(0, math.rad(45), 0), { Name = "TipB", Size = Vector3.new(0.17, 0.068, 0.17), Color = bladeColor, Material = bladeMat })
	-- glowing edge on one side of the blade (not on plain swords)
	if not plain then
		part(handle, CFrame.new(0.19, 0, bladeZ), { Name = "Edge", Size = Vector3.new(0.05, 0.05, bladeLen), Color = accent, Material = Enum.Material.Neon })
		if order >= 3 then
			part(handle, CFrame.new(-0.19, 0, bladeZ), { Name = "Edge2", Size = Vector3.new(0.04, 0.04, bladeLen), Color = second, Material = Enum.Material.Neon, Transparency = 0.2 })
		end
	end

	-- crossguard: a slim bar with rounded ends
	local guardZ = -H / 2 + 1.1
	local guardW = if order >= 4 then 1.5 else 1.15
	local guardColor = if plain then Color3.fromRGB(120, 90, 50) else accent
	local guardMat = if order >= 2 then Enum.Material.Neon else Enum.Material.Metal
	part(handle, CFrame.new(0, 0, guardZ), { Name = "Guard", Size = Vector3.new(guardW, 0.12, 0.16), Color = guardColor, Material = guardMat })
	for _, side in ipairs({ -1, 1 }) do
		part(handle, CFrame.new(side * guardW / 2, 0, guardZ), { Name = "GuardEnd", Shape = Enum.PartType.Ball, Size = Vector3.new(0.2, 0.2, 0.2), Color = guardColor, Material = guardMat })
	end
	part(handle, CFrame.new(0, 0, guardZ + 0.05), { Name = "Ricasso", Size = Vector3.new(0.42, 0.1, 0.12), Color = GRIP, Material = Enum.Material.Metal })

	-- wrapped grip and pommel
	part(handle, CFrame.new(0, 0, -H / 2 + 0.55) * CFrame.Angles(0, math.rad(90), 0), { Name = "Grip", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.85, 0.2, 0.2), Color = GRIP, Material = Enum.Material.Fabric })
	for i = 0, 2 do
		part(handle, CFrame.new(0, 0, -H / 2 + 0.25 + i * 0.3) * CFrame.Angles(0, math.rad(90), 0), { Name = "Wrap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 0.23, 0.23), Color = if plain then Color3.fromRGB(90, 70, 45) else second, Material = Enum.Material.SmoothPlastic })
	end
	part(handle, CFrame.new(0, 0, -H / 2 + 0.05), { Name = "Pommel", Shape = Enum.PartType.Ball, Size = Vector3.new(0.26, 0.26, 0.26), Color = guardColor, Material = guardMat })

	-- effects by rarity
	if order >= 2 then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0, -bladeLen / 2 + 0.2)
		a0.Parent = blade
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, 0, bladeLen / 2 + 0.2)
		a1.Parent = blade
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.08 + order * 0.04
		trail.Color = ColorSequence.new(accent, second)
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if order >= 4 then 0.15 else 0.55), NumberSequenceKeypoint.new(1, 1) })
		trail.LightEmission = 1
		trail.FaceCamera = true
		trail.Parent = blade
	end
	if order >= 4 then
		local light = Instance.new("PointLight")
		light.Color = accent
		light.Range = if order == 5 then 10 else 6
		light.Brightness = if order == 5 then 1.6 else 0.9
		light.Parent = blade
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(accent, second)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, if order == 5 then 0.3 else 0.18), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new(0.1, 1)
		pe.Lifetime = NumberRange.new(0.4, 0.8)
		pe.Rate = if order == 5 then 30 else 10
		pe.Speed = NumberRange.new(0.3, 1)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = blade
	end
	return blade
end

return SwordModel
