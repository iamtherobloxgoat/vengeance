-- LoadingScreen (LocalScript in ReplicatedFirst)
-- Covers the screen while the game loads and until your own avatar has spawned,
-- so you never see the default body or a half-built lobby.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Parent = player:WaitForChild("PlayerGui")

local bg = Instance.new("Frame")
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = Color3.fromRGB(12, 13, 16)
bg.BorderSizePixel = 0
bg.Parent = gui
local grad = Instance.new("UIGradient")
grad.Color = ColorSequence.new(Color3.fromRGB(26, 27, 33), Color3.fromRGB(10, 10, 13))
grad.Rotation = 90
grad.Parent = bg

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.42)
title.Size = UDim2.fromScale(0.6, 0.14)
title.BackgroundTransparency = 1
title.Text = "VENGEANCE"
title.Font = Enum.Font.BuilderSansExtraBold
title.TextScaled = true
title.TextColor3 = Color3.new(1, 1, 1)
title.Parent = bg

local sub = Instance.new("TextLabel")
sub.AnchorPoint = Vector2.new(0.5, 0.5)
sub.Position = UDim2.fromScale(0.5, 0.53)
sub.Size = UDim2.fromScale(0.5, 0.04)
sub.BackgroundTransparency = 1
sub.Text = "Loading the game..."
sub.Font = Enum.Font.BuilderSansMedium
sub.TextScaled = true
sub.TextColor3 = Color3.fromRGB(141, 146, 158)
sub.Parent = bg

-- spinner: a ring with a gap that turns
local spinner = Instance.new("Frame")
spinner.AnchorPoint = Vector2.new(0.5, 0.5)
spinner.Position = UDim2.fromScale(0.5, 0.66)
spinner.Size = UDim2.fromOffset(44, 44)
spinner.BackgroundTransparency = 1
spinner.Parent = bg
local ring = Instance.new("UIStroke")
ring.Thickness = 4
ring.Color = Color3.new(1, 1, 1)
ring.Parent = spinner
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = spinner
local ringGrad = Instance.new("UIGradient")
ringGrad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
ringGrad.Parent = ring

local spin = RunService.RenderStepped:Connect(function(dt)
	ringGrad.Rotation = (ringGrad.Rotation + dt * 360) % 360
end)

-- wait for the game, then for your own avatar
if not game:IsLoaded() then
	game.Loaded:Wait()
end
sub.Text = "Loading your avatar..."
local t0 = os.clock()
while os.clock() - t0 < 15 do
	local char = player.Character
	if char and char:GetAttribute("FromAvatar") and char:FindFirstChild("HumanoidRootPart") then
		break
	end
	task.wait(0.1)
end
task.wait(0.4)

-- fade out
for _, inst in ipairs({ bg, title, sub }) do
	local goal = if inst == bg then { BackgroundTransparency = 1 } else { TextTransparency = 1 }
	TweenService:Create(inst, TweenInfo.new(0.5), goal):Play()
end
TweenService:Create(ring, TweenInfo.new(0.5), { Transparency = 1 }):Play()
task.wait(0.55)
spin:Disconnect()
gui:Destroy()
