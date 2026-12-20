-- Ui (ModuleScript under ClientMain)
-- Small helpers so every screen looks the same: graphite panels, thin borders, one accent colour.

local TweenService = game:GetService("TweenService")

local Ui = {}

-- Graphite theme with one accent (crimson). Keep colours few and quiet.
Ui.Colors = {
	Panel = Color3.fromRGB(17, 18, 22),
	Panel2 = Color3.fromRGB(29, 31, 37),
	Panel3 = Color3.fromRGB(40, 43, 51),
	Stroke = Color3.fromRGB(255, 255, 255), -- always drawn at high transparency
	Gold = Color3.fromRGB(242, 192, 78),
	Text = Color3.fromRGB(238, 239, 242),
	Dim = Color3.fromRGB(141, 146, 158),
	Green = Color3.fromRGB(56, 196, 122),
	Red = Color3.fromRGB(226, 52, 74),
	Accent = Color3.fromRGB(226, 52, 74),
	Purple = Color3.fromRGB(150, 110, 245),
	Orange = Color3.fromRGB(240, 146, 60),
	Blue = Color3.fromRGB(92, 140, 255),
}
Ui.Fonts = {
	Heavy = Enum.Font.BuilderSansExtraBold,
	Bold = Enum.Font.BuilderSansBold,
	Medium = Enum.Font.BuilderSansMedium,
}

function Ui.make(class, props, children)
	local inst = Instance.new(class)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		inst.Font = Enum.Font.BuilderSansBold
		inst.TextColor3 = Ui.Colors.Text
		inst.TextScaled = true
	end
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function Ui.corner(parent, r)
	return Ui.make("UICorner", { CornerRadius = UDim.new(0, r or 10), Parent = parent })
end

function Ui.stroke(parent, color, thickness)
	return Ui.make("UIStroke", {
		Color = color or Ui.Colors.Stroke,
		Transparency = if color == nil or color == Ui.Colors.Stroke then 0.9 else 0,
		Thickness = math.min(thickness or 1, 1.5),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function Ui.pad(parent, px)
	return Ui.make("UIPadding", {
		PaddingTop = UDim.new(0, px),
		PaddingBottom = UDim.new(0, px),
		PaddingLeft = UDim.new(0, px),
		PaddingRight = UDim.new(0, px),
		Parent = parent,
	})
end

function Ui.text(parent, text, props)
	local p = {
		BackgroundTransparency = 1,
		Text = text,
		Parent = parent,
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return Ui.make("TextLabel", p)
end

-- a button that squishes when pressed
function Ui.button(parent, text, color, props, onClick)
	local p = {
		BackgroundColor3 = color or Ui.Colors.Panel2,
		Text = text,
		AutoButtonColor = false,
		Parent = parent,
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	local b = Ui.make("TextButton", p)
	Ui.corner(b, 8)
	local scale = Ui.make("UIScale", { Parent = b })
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.05), { Scale = 0.97 }):Play()
	end)
	local function up()
		TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

-- draws a thin X (used for close buttons)
function Ui.cross(parent, size, color)
	for _, rot in ipairs({ 45, -45 }) do
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, size, 0, 2),
			Rotation = rot,
			BackgroundColor3 = color or Ui.Colors.Dim,
			ZIndex = parent.ZIndex + 1,
			Parent = parent,
		})
	end
end

-- a centred window with a title and a close button. Returns frame, body.
function Ui.window(gui, title, size)
	local frame = Ui.make("Frame", {
		Name = title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = size,
		BackgroundColor3 = Ui.Colors.Panel,
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	})
	Ui.corner(frame, 12)
	Ui.stroke(frame)
	Ui.make("UIScale", { Name = "PopScale", Parent = frame })
	local name = string.upper(string.sub(title, 1, 1)) .. string.lower(string.sub(title, 2))
	Ui.text(frame, name, {
		Size = UDim2.new(1, -80, 0, 26),
		Position = UDim2.new(0, 18, 0, 14),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Ui.Fonts.Heavy,
		TextColor3 = Ui.Colors.Text,
		ZIndex = 11,
	})
	Ui.make("Frame", { -- divider under the header
		BackgroundColor3 = Ui.Colors.Stroke,
		BackgroundTransparency = 0.93,
		Position = UDim2.new(0, 0, 0, 52),
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 11,
		Parent = frame,
	})
	local close = Ui.button(frame, "", Ui.Colors.Panel2, {
		Size = UDim2.new(0, 32, 0, 32),
		Position = UDim2.new(1, -44, 0, 10),
		ZIndex = 12,
	})
	Ui.cross(close, 14, Ui.Colors.Dim)
	close.Activated:Connect(function()
		Ui.close(frame)
	end)
	local body = Ui.make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 14, 0, 64),
		Size = UDim2.new(1, -28, 1, -76),
		ZIndex = 11,
		Parent = frame,
	})
	return frame, body
end

local openWindow = nil

function Ui.open(frame)
	if openWindow and openWindow ~= frame then
		openWindow.Visible = false
	end
	openWindow = frame
	frame.Visible = true
	local s = frame:FindFirstChild("PopScale")
	if s then
		s.Scale = 0.96
		TweenService:Create(s, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
	end
end

function Ui.close(frame)
	frame.Visible = false
	if openWindow == frame then
		openWindow = nil
	end
end

function Ui.toggle(frame)
	if frame.Visible then
		Ui.close(frame)
	else
		Ui.open(frame)
	end
end

return Ui
