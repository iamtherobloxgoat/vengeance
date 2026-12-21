-- CrateModel (ModuleScript in ReplicatedStorage)
-- Builds the 3D crate for each crate type (lobby stations, the opening animation and the crate menu
-- icon all use the same one). A chest about 4.4 wide and 4 tall, centred on (0, 0, 0), facing -Z:
-- body with planks/stone, corner brackets, bands, a lid (in the "Lid" model so it can fly off),
-- and a lock on the front. Each crate has its own materials and colours (THEMES).

local CrateModel = {}

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local M = Enum.Material
-- body, trim (brackets and bands), accent (glowing lines, optional), lock
local THEMES = {
	Starter = { Body = C(168, 116, 70), BodyMat = M.WoodPlanks, Trim = C(88, 90, 100), TrimMat = M.Metal, Lock = C(240, 196, 80) },
	Forest = { Body = C(120, 84, 52), BodyMat = M.WoodPlanks, Trim = C(76, 160, 64), TrimMat = M.Grass, Lock = C(230, 200, 90), Moss = C(96, 180, 70) },
	Ocean = { Body = C(46, 118, 150), BodyMat = M.WoodPlanks, Trim = C(222, 186, 110), TrimMat = M.Metal, Accent = C(80, 220, 255), Lock = C(222, 186, 110) },
	Inferno = { Body = C(52, 42, 40), BodyMat = M.Basalt, Trim = C(36, 32, 32), TrimMat = M.Metal, Accent = C(255, 110, 30), Lock = C(255, 150, 50) },
	Frost = { Body = C(170, 222, 255), BodyMat = M.Ice, Trim = C(225, 236, 246), TrimMat = M.Metal, Accent = C(190, 245, 255), Lock = C(230, 245, 255) },
	Shadow = { Body = C(32, 26, 42), BodyMat = M.Slate, Trim = C(58, 48, 78), TrimMat = M.Metal, Accent = C(170, 80, 255), Lock = C(190, 120, 255) },
	Celestial = { Body = C(38, 48, 118), BodyMat = M.SmoothPlastic, Trim = C(240, 200, 92), TrimMat = M.Metal, Accent = C(110, 150, 255), Lock = C(255, 220, 110) },
	Divine = { Body = C(240, 238, 232), BodyMat = M.Marble, Trim = C(255, 206, 84), TrimMat = M.Metal, Accent = C(255, 230, 140), Lock = C(255, 214, 90) },
}

function CrateModel.theme(crate)
	return THEMES[crate.Id] or { Body = crate.Color, BodyMat = M.WoodPlanks, Trim = C(70, 70, 80), TrimMat = M.Metal, Lock = C(240, 196, 80) }
end

-- returns a Model; scale 1 = about 4.4 x 4 x 4.4 studs
function CrateModel.build(crate, scale)
	scale = scale or 1
	local t = CrateModel.theme(crate)
	local model = Instance.new("Model")
	model.Name = crate.Id .. "Crate"
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	lid.Parent = model

	local function part(name, size, cf, color, mat, parent)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = true
		p.Size = size * scale
		p.CFrame = CFrame.new(cf.Position * scale) * cf.Rotation
		p.Color = color
		p.Material = mat
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent or model
		return p
	end

	-- body
	local body = part("Body", Vector3.new(4, 2.6, 4), CFrame.new(), t.Body, t.BodyMat)
	model.PrimaryPart = body
	-- bottom band and a band where the lid closes
	part("Base", Vector3.new(4.2, 0.35, 4.2), CFrame.new(0, -1.18, 0), t.Trim, t.TrimMat)
	part("Band", Vector3.new(4.12, 0.22, 4.12), CFrame.new(0, 0.55, 0), t.Trim, t.TrimMat)
	-- corner posts
	for _, x in ipairs({ -1.98, 1.98 }) do
		for _, z in ipairs({ -1.98, 1.98 }) do
			part("Post", Vector3.new(0.34, 2.7, 0.34), CFrame.new(x, 0, z), t.Trim, t.TrimMat)
		end
	end
	-- glowing lines on the sides (lava cracks, magic seams...)
	if t.Accent then
		for _, z in ipairs({ -2.02, 2.02 }) do
			part("Glow", Vector3.new(3.2, 0.12, 0.05), CFrame.new(0, -0.35, z), t.Accent, M.Neon)
		end
		for _, x in ipairs({ -2.02, 2.02 }) do
			part("Glow", Vector3.new(0.05, 0.12, 3.2), CFrame.new(x, -0.35, 0), t.Accent, M.Neon)
		end
	end

	-- lid: slightly bigger, with its own rim, cross straps and moss/gem on top
	part("LidTop", Vector3.new(4.3, 0.75, 4.3), CFrame.new(0, 1.68, 0), t.Body, t.BodyMat, lid)
	part("LidRim", Vector3.new(4.42, 0.26, 4.42), CFrame.new(0, 1.4, 0), t.Trim, t.TrimMat, lid)
	part("Strap", Vector3.new(0.5, 0.82, 4.36), CFrame.new(-1.2, 1.7, 0), t.Trim, t.TrimMat, lid)
	part("Strap", Vector3.new(0.5, 0.82, 4.36), CFrame.new(1.2, 1.7, 0), t.Trim, t.TrimMat, lid)
	if t.Moss then
		part("Moss", Vector3.new(2.2, 0.16, 1.6), CFrame.new(0.3, 2.1, 0.5), t.Moss, M.Grass, lid)
		part("Moss", Vector3.new(1.2, 0.14, 1.1), CFrame.new(-1.6, 2.09, -1.2), t.Moss, M.Grass, lid)
	end
	if t.Accent then
		local gem = part("Gem", Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 2.2, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), t.Accent, M.Neon, lid)
		gem.Shape = Enum.PartType.Block
	end

	-- lock on the front (-Z)
	part("Lock", Vector3.new(0.8, 0.95, 0.24), CFrame.new(0, 0.95, -2.18), t.Lock, M.Metal)
	part("Keyhole", Vector3.new(0.16, 0.34, 0.05), CFrame.new(0, 0.9, -2.31), C(20, 18, 22), M.SmoothPlastic)

	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= body then
			p.CanCollide = false
			p.CanQuery = false
		end
	end
	return model
end

return CrateModel
