-- Ui (ModuleScript under ClientMain)
-- Small helpers so every screen looks the same: dark glass panels, rounded corners, gold accent.

local TweenService = game:GetService("TweenService")

local Ui = {}

Ui.Colors = {
	Panel = Color3.fromRGB(24, 30, 64),
	Panel2 = Color3.fromRGB(36, 44, 92),
	Stroke = Color3.fromRGB(58, 70, 130),
	Gold = Color3.fromRGB(255, 200, 60),
	Text = Color3.fromRGB(240, 242, 255),
	Dim = Color3.fromRGB(150, 160, 205),
	Green = Color3.fromRGB(60, 200, 110),
	Red = Color3.fromRGB(235, 70, 80),
	Purple = Color3.fromRGB(150, 90, 255),
	Orange = Color3.fromRGB(255, 150, 40),
	Blue = Color3.fromRGB(70, 130, 255),
}

function Ui.make(class, props, children)
	local inst = Instance.new(class)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		inst.Font = Enum.Font.GothamBold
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
	return Ui.make("UIStroke", { Color = color or Ui.Colors.Stroke, Thickness = thickness or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent })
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
	Ui.corner(b, 10)
	local scale = Ui.make("UIScale", { Parent = b })
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.94 }):Play()
	end)
	local function up()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

-- a centred window with a title and a close button. Returns frame, body.
function Ui.window(gui, title, size)
	local frame = Ui.make("Frame", {
		Name = title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = size,
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = 0.05,
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	})
	Ui.corner(frame, 18)
	Ui.stroke(frame, Ui.Colors.Stroke, 1.5)
	Ui.make("UIScale", { Name = "PopScale", Parent = frame })
	Ui.text(frame, title, {
		Size = UDim2.new(1, -80, 0, 34),
		Position = UDim2.new(0, 18, 0, 10),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.Montserrat,
		TextColor3 = Ui.Colors.Text,
		ZIndex = 11,
	})
	local close = Ui.button(frame, "X", Ui.Colors.Panel2, {
		Size = UDim2.new(0, 36, 0, 36),
		Position = UDim2.new(1, -46, 0, 9),
		Font = Enum.Font.GothamBold,
		TextColor3 = Ui.Colors.Dim,
		ZIndex = 12,
	})
	close.Activated:Connect(function()
		Ui.close(frame)
	end)
	local body = Ui.make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 14, 0, 54),
		Size = UDim2.new(1, -28, 1, -66),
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
		s.Scale = 0.85
		TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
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
