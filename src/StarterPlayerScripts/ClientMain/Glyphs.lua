-- Glyphs (ModuleScript under ClientMain)
-- Simple white icons drawn with frames, so the buttons look clean on every device (no emojis).
-- Each function draws into a square container and returns it.

local Glyphs = {}

local WHITE = Color3.new(1, 1, 1)

local function box(parent, size)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.new(0, size, 0, size)
	f.Parent = parent
	return f
end

local function bar(parent, x, y, w, h, rot, color, radius)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.Rotation = rot or 0
	f.BackgroundColor3 = color or WHITE
	f.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(radius or 0.5, 0)
	c.Parent = f
	return f
end

local function ring(parent, x, y, w, h, thickness, color, radius)
	local f = bar(parent, x, y, w, h, 0, color, radius)
	f.BackgroundTransparency = 1
	local s = Instance.new("UIStroke")
	s.Color = color or WHITE
	s.Thickness = thickness
	s.Parent = f
	return f
end

-- crossed swords
function Glyphs.swords(parent, size, color)
	local g = box(parent, size)
	for _, r in ipairs({ 45, -45 }) do
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.Size = UDim2.fromScale(1, 1)
		holder.Rotation = r
		holder.Parent = g
		bar(holder, 0.5, 0.38, 0.11, 0.62, 0, color, 0.5) -- blade
		bar(holder, 0.5, 0.72, 0.38, 0.09, 0, color, 0.5) -- guard
		bar(holder, 0.5, 0.86, 0.1, 0.2, 0, color, 0.5) -- grip
	end
	return g
end

-- crate: box with a lid line and a latch
function Glyphs.crate(parent, size, color)
	local g = box(parent, size)
	ring(g, 0.5, 0.56, 0.78, 0.66, 2.5, color, 0.15)
	bar(g, 0.5, 0.42, 0.78, 0.09, 0, color, 0.3)
	bar(g, 0.5, 0.55, 0.16, 0.16, 0, color, 0.2)
	return g
end

-- shopping bag
function Glyphs.bag(parent, size, color)
	local g = box(parent, size)
	ring(g, 0.5, 0.3, 0.38, 0.34, 2.5, color, 0.5)
	bar(g, 0.5, 0.62, 0.78, 0.6, 0, color, 0.18)
	return g
end

-- gear (admin)
function Glyphs.gear(parent, size, color, bg)
	local g = box(parent, size)
	for _, r in ipairs({ 0, 45, 90, 135 }) do
		bar(g, 0.5, 0.5, 0.2, 0.92, r, color, 0.25)
	end
	bar(g, 0.5, 0.5, 0.66, 0.66, 0, color, 0.5)
	bar(g, 0.5, 0.5, 0.3, 0.3, 0, bg, 0.5)
	return g
end

-- mouse pointer with click lines (autoclicker)
function Glyphs.cursor(parent, size, color)
	local g = box(parent, size)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.56, 0.6)
	holder.Size = UDim2.fromScale(0.8, 0.8)
	holder.Rotation = -25
	holder.Parent = g
	-- arrow head made of a rotated square cut by the stem
	bar(holder, 0.5, 0.32, 0.46, 0.46, 45, color, 0.12)
	bar(holder, 0.5, 0.68, 0.18, 0.42, 0, color, 0.3)
	-- click lines
	bar(g, 0.14, 0.18, 0.06, 0.22, -45, color, 0.5)
	bar(g, 0.3, 0.06, 0.06, 0.18, 0, color, 0.5)
	bar(g, 0.06, 0.36, 0.18, 0.06, 0, color, 0.5)
	return g
end

-- eye (spectate)
function Glyphs.eye(parent, size, color)
	local g = box(parent, size)
	ring(g, 0.5, 0.5, 0.9, 0.52, 2.5, color, 0.5)
	bar(g, 0.5, 0.5, 0.32, 0.32, 0, color, 0.5)
	return g
end

-- crown
function Glyphs.crown(parent, size, color)
	local g = box(parent, size)
	bar(g, 0.5, 0.74, 0.8, 0.16, 0, color, 0.2)
	for _, x in ipairs({ 0.18, 0.5, 0.82 }) do
		bar(g, x, 0.48, 0.24, 0.24, 45, color, 0.1)
	end
	bar(g, 0.5, 0.62, 0.8, 0.2, 0, color, 0)
	return g
end

return Glyphs
