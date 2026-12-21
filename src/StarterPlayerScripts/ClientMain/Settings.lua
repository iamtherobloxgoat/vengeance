-- Settings (ModuleScript under ClientMain)
-- The gear button in the top bar: AFK, screen shake, kill effects, sword auras, damage numbers and
-- game volume. Saved with your profile (the server keeps them as Set_<name> attributes on you).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Ui = require(script.Parent:WaitForChild("Ui"))

local Settings = {}

local player = Players.LocalPlayer
local remote

-- defaults when a setting was never changed
local DEFAULTS = { AFK = false, Shake = true, KillFx = true, Auras = true, DmgNumbers = true, Volume = 100 }

function Settings.get(key)
	local v = player:GetAttribute("Set_" .. key)
	if v == nil then
		return DEFAULTS[key]
	end
	return v
end

local function set(key, value)
	player:SetAttribute("Set_" .. key, value) -- instant on this device
	if remote then
		remote:FireServer(key, value)
	end
end

-- game volume: every sound plays at its own volume times the setting ------------------------
local function applySound(s)
	if not s:IsA("Sound") then
		return
	end
	local base = s:GetAttribute("BaseVolume")
	if base == nil then
		base = s.Volume
		s:SetAttribute("BaseVolume", base)
	end
	s.Volume = base * (Settings.get("Volume") / 100)
end

local function applyAllSounds()
	for _, root in ipairs({ workspace, SoundService, player:FindFirstChild("PlayerGui") }) do
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				applySound(d)
			end
		end
	end
end

-- sword auras on/off (particles named Aura/Glint and the glow behind blades) ---------------------
local function applyAura(d)
	local on = Settings.get("Auras")
	if d:IsA("ParticleEmitter") and (d.Name == "Aura" or d.Name == "Glint") then
		d.Enabled = on
	elseif d:IsA("BillboardGui") and d.Name == "Glow" then
		d.Enabled = on
	end
end

local function applyAllAuras()
	for _, d in ipairs(workspace:GetDescendants()) do
		applyAura(d)
	end
end

-- window -----------------------------------------------------------------------------------
local function toggleRow(body, order, title, desc, key)
	local row = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = order, ZIndex = 11, Parent = body })
	Ui.corner(row, 10)
	Ui.text(row, title, { Size = UDim2.new(1, -90, 0, 22), Position = UDim2.new(0, 14, 0, 6), TextXAlignment = Enum.TextXAlignment.Left, Font = Ui.Fonts.Bold, TextSize = 17, TextColor3 = Ui.Colors.Text, ZIndex = 12 })
	Ui.text(row, desc, { Size = UDim2.new(1, -90, 0, 16), Position = UDim2.new(0, 14, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Font = Ui.Fonts.Medium, TextSize = 13, TextColor3 = Ui.Colors.Dim, ZIndex = 12 })
	local sw = Ui.button(row, "", Ui.Colors.Panel3, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.new(0, 54, 0, 28), ZIndex = 12 })
	local c = sw:FindFirstChildOfClass("UICorner")
	if c then
		c.CornerRadius = UDim.new(1, 0)
	end
	local knob = Ui.make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.new(0, 22, 0, 22), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 13, Parent = sw })
	Ui.corner(knob, 11)
	local function show()
		local on = Settings.get(key)
		TweenService:Create(knob, TweenInfo.new(0.12), { Position = UDim2.new(0, if on then 29 else 3, 0.5, 0) }):Play()
		TweenService:Create(sw, TweenInfo.new(0.12), { BackgroundColor3 = if on then Ui.Colors.Green else Ui.Colors.Panel3 }):Play()
	end
	sw.Activated:Connect(function()
		set(key, not Settings.get(key))
		show()
	end)
	player:GetAttributeChangedSignal("Set_" .. key):Connect(show)
	show()
end

local function volumeRow(body, order)
	local row = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, Size = UDim2.new(1, 0, 0, 62), LayoutOrder = order, ZIndex = 11, Parent = body })
	Ui.corner(row, 10)
	Ui.text(row, "Game Volume", { Size = UDim2.new(0.5, 0, 0, 22), Position = UDim2.new(0, 14, 0, 6), TextXAlignment = Enum.TextXAlignment.Left, Font = Ui.Fonts.Bold, TextSize = 17, TextColor3 = Ui.Colors.Text, ZIndex = 12 })
	local value = Ui.text(row, "", { AnchorPoint = Vector2.new(1, 0), Size = UDim2.new(0, 60, 0, 22), Position = UDim2.new(1, -14, 0, 6), TextXAlignment = Enum.TextXAlignment.Right, Font = Ui.Fonts.Bold, TextSize = 16, TextColor3 = Ui.Colors.Dim, ZIndex = 12 })
	local bar = Ui.button(row, "", Ui.Colors.Panel3, { Position = UDim2.new(0, 14, 0, 38), Size = UDim2.new(1, -28, 0, 12), ZIndex = 12 })
	local fill = Ui.make("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Ui.Colors.Accent, ZIndex = 13, Parent = bar })
	Ui.corner(fill, 6)
	local function show()
		local v = Settings.get("Volume")
		fill.Size = UDim2.new(v / 100, 0, 1, 0)
		value.Text = v .. "%"
	end
	local dragging = false
	local function setFrom(x)
		local t = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		local v = math.floor(t * 20 + 0.5) * 5
		if v ~= Settings.get("Volume") then
			player:SetAttribute("Set_Volume", v)
		end
	end
	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFrom(input.Position.X)
		end
	end)
	bar.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFrom(input.Position.X)
		end
	end)
	bar.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			if remote then
				remote:FireServer("Volume", Settings.get("Volume"))
			end
		end
	end)
	player:GetAttributeChangedSignal("Set_Volume"):Connect(function()
		show()
		applyAllSounds()
	end)
	show()
end

function Settings.build(gui, remotes, toast)
	remote = remotes.Settings
	local frame, body = Ui.window(gui, "SETTINGS", UDim2.new(0, 440, 0, 470))
	local list = Ui.make("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, BorderSizePixel = 0, ZIndex = 11, Parent = body })
	Ui.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	toggleRow(list, 1, "AFK", "Sit out of rounds until you turn it off", "AFK")
	toggleRow(list, 2, "Screen Shake", "Shake from big kills and opening crates", "Shake")
	toggleRow(list, 3, "Kill Effects", "Show sword kill effects", "KillFx")
	toggleRow(list, 4, "Sword Auras", "Particles and glow around swords", "Auras")
	toggleRow(list, 5, "Damage Numbers", "Show how much each hit did", "DmgNumbers")
	volumeRow(list, 6)

	player:GetAttributeChangedSignal("Set_AFK"):Connect(function()
		if toast then
			toast(if Settings.get("AFK") then "AFK on: you'll sit out the next rounds" else "AFK off: you'll join the next round", if Settings.get("AFK") then Ui.Colors.Orange else Ui.Colors.Green)
		end
	end)
	player:GetAttributeChangedSignal("Set_Auras"):Connect(applyAllAuras)
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Sound") then
			task.defer(applySound, d)
		elseif not Settings.get("Auras") then
			task.defer(applyAura, d)
		end
	end)
	SoundService.DescendantAdded:Connect(function(d)
		task.defer(applySound, d)
	end)
	task.defer(applyAllSounds)
	return frame
end

return Settings
