-- DonateBoard (ModuleScript under ClientMain)
-- The lobby's DONATE board: a grid of Robux amounts you can tap to donate. The board part is built by
-- the server (Lobby); the buttons live here so they can be pressed (a SurfaceGui in PlayerGui).

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))

local DonateBoard = {}

local PINK = Color3.fromRGB(255, 120, 200)
local TEXT = Color3.fromRGB(238, 239, 242)
local DIM = Color3.fromRGB(141, 146, 158)

local function commas(n)
	local s = tostring(n)
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function findBoard()
	for _ = 1, 120 do
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") and d.Name == "DonateBoard" then
				return d
			end
		end
		task.wait(0.5)
	end
	return nil
end

function DonateBoard.build()
	local player = Players.LocalPlayer
	local boardPart = findBoard()
	if not boardPart then
		return
	end
	local sg = Instance.new("SurfaceGui")
	sg.Name = "DonateBoard"
	sg.Adornee = boardPart
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(390, 540)
	sg.LightInfluence = 0
	sg.ResetOnSpawn = false
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = player:WaitForChild("PlayerGui")

	local function label(parent, text, props)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextScaled = true
		l.Font = Enum.Font.BuilderSansBold
		l.TextColor3 = TEXT
		for k, v in pairs(props) do
			(l :: any)[k] = v
		end
		l.Parent = parent
		return l
	end
	label(sg, "Donate", { Size = UDim2.new(1, -40, 0, 44), Position = UDim2.new(0, 20, 0, 18), Font = Enum.Font.BuilderSansExtraBold, TextXAlignment = Enum.TextXAlignment.Left })
	label(sg, "Tap an amount to support the game", { Size = UDim2.new(1, -40, 0, 20), Position = UDim2.new(0, 20, 0, 62), Font = Enum.Font.BuilderSansMedium, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left })

	local grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.new(0, 16, 0, 98)
	grid.Size = UDim2.new(1, -32, 1, -114)
	grid.Parent = sg
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.5, -6, 0, 78)
	layout.CellPadding = UDim2.new(0, 12, 0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid

	for i, don in ipairs(Config.Donations) do
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = false
		b.LayoutOrder = i
		b.BackgroundColor3 = Color3.new(1, 1, 1)
		b.BackgroundTransparency = 0.94
		b.Parent = grid
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 10)
		c.Parent = b
		local st = Instance.new("UIStroke")
		st.Color = PINK
		st.Transparency = 0.55
		st.Thickness = 1.5
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = b
		label(b, "R$ " .. commas(don.Robux), { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.new(0, 8, 0, 12), Font = Enum.Font.BuilderSansExtraBold, TextColor3 = if don.ProductId ~= 0 then TEXT else DIM })
		label(b, if don.ProductId ~= 0 then "Donate" else "Coming soon", { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 8, 0, 48), Font = Enum.Font.BuilderSansMedium, TextColor3 = if don.ProductId ~= 0 then PINK else DIM })
		local sc = Instance.new("UIScale")
		sc.Parent = b
		b.MouseButton1Down:Connect(function()
			TweenService:Create(sc, TweenInfo.new(0.05), { Scale = 0.95 }):Play()
		end)
		b.MouseButton1Up:Connect(function()
			TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1 }):Play()
		end)
		b.MouseLeave:Connect(function()
			TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1 }):Play()
		end)
		b.Activated:Connect(function()
			if don.ProductId ~= 0 then
				MarketplaceService:PromptProductPurchase(player, don.ProductId)
			end
		end)
	end
end

return DonateBoard
