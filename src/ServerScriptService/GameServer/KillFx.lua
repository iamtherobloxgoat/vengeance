-- KillFx (ModuleScript under GameServer)
-- Kill effects for owners of the Kill Effects pass: Lightning, Confetti, Vaporize.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local KillFx = {}

local function fxPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Neon
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	p.Parent = workspace
	return p
end

local function lightning(pos)
	local top = pos + Vector3.new(math.random(-4, 4), 60, math.random(-4, 4))
	local last = top
	for i = 1, 8 do
		local nextPos = top:Lerp(pos, i / 8) + (if i < 8 then Vector3.new(math.random(-3, 3), 0, math.random(-3, 3)) else Vector3.zero)
		local len = (nextPos - last).Magnitude
		local seg = fxPart({
			Size = Vector3.new(0.5, 0.5, len),
			CFrame = CFrame.lookAt((last + nextPos) / 2, nextPos),
			Color = Color3.fromRGB(180, 220, 255),
		})
		TweenService:Create(seg, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		Debris:AddItem(seg, 0.6)
		last = nextPos
	end
	local flash = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = pos, Color = Color3.fromRGB(200, 230, 255), Transparency = 0.2 })
	TweenService:Create(flash, TweenInfo.new(0.4), { Size = Vector3.new(14, 14, 14), Transparency = 1 }):Play()
	Debris:AddItem(flash, 0.5)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = 1
	s.Parent = flash
	s:Play()
end

local function confetti(pos)
	local colors = { Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 220, 60), Color3.fromRGB(80, 200, 255), Color3.fromRGB(140, 255, 120), Color3.fromRGB(255, 120, 230) }
	for _ = 1, 26 do
		local p = fxPart({
			Size = Vector3.new(0.5, 0.1, 0.5),
			Position = pos,
			Color = colors[math.random(#colors)],
			Material = Enum.Material.SmoothPlastic,
		})
		local target = pos + Vector3.new(math.random(-10, 10), math.random(4, 12), math.random(-10, 10))
		TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = target,
			Orientation = Vector3.new(math.random(0, 360), math.random(0, 360), 0),
			Transparency = 1,
		}):Play()
		Debris:AddItem(p, 1)
	end
end

local function vaporize(character)
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 1 then
			local ghost = fxPart({ Size = d.Size, CFrame = d.CFrame, Color = Color3.fromRGB(120, 240, 255), Transparency = 0.3 })
			TweenService:Create(ghost, TweenInfo.new(1.1), { CFrame = d.CFrame + Vector3.new(0, 7, 0), Transparency = 1, Size = d.Size * 0.3 }):Play()
			Debris:AddItem(ghost, 1.2)
			d.Transparency = 1
		end
	end
end

function KillFx.play(kind, character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if kind == "Lightning" then
		lightning(root.Position)
	elseif kind == "Confetti" then
		confetti(root.Position)
	elseif kind == "Vaporize" then
		vaporize(character)
	end
end

return KillFx
