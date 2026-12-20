-- Shop (ModuleScript under ClientMain)
-- Robux game passes.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Glyphs = require(script.Parent:WaitForChild("Glyphs"))

local Shop = {}

local player = Players.LocalPlayer

function Shop.build(gui)
	local frame, body = Ui.window(gui, "SHOP", UDim2.new(0, 600, 0, 300))
	Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = body })
	local buttons = {}
	for i, key in ipairs(Config.PassOrder) do
		local pass = Config.Passes[key]
		local card = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, Size = UDim2.new(1 / 3, -7, 1, 0), LayoutOrder = i, Parent = body })
		Ui.corner(card, 12)
		Ui.stroke(card, Ui.Colors.Stroke, 1.5)
		local iconBox = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), Position = UDim2.new(0, 0, 0, 8), Parent = card })
		if key == "VIP" then
			Glyphs.crown(iconBox, 40, Ui.Colors.Gold)
		elseif key == "Lucky" then
			Glyphs.crate(iconBox, 40, Ui.Colors.Green)
		else
			Ui.text(iconBox, "2X", { Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.Montserrat, TextColor3 = Color3.fromRGB(130, 255, 140) })
		end
		Ui.text(card, pass.Name, { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.new(0, 8, 0, 64), Font = Enum.Font.Montserrat, TextColor3 = Ui.Colors.Text })
		Ui.text(card, pass.Desc, { Size = UDim2.new(1, -20, 0, 60), Position = UDim2.new(0, 10, 0, 94), TextScaled = false, TextSize = 14, TextWrapped = true, Font = Enum.Font.Gotham, TextColor3 = Ui.Colors.Dim, TextYAlignment = Enum.TextYAlignment.Top })
		buttons[key] = Ui.button(card, "", Ui.Colors.Gold, { Size = UDim2.new(1, -20, 0, 40), Position = UDim2.new(0, 10, 1, -50), Font = Enum.Font.GothamBlack }, function()
			if pass.Id ~= 0 and not player:GetAttribute("Pass_" .. key) then
				MarketplaceService:PromptGamePassPurchase(player, pass.Id)
			end
		end)
	end
	local function refresh()
		for key, b in pairs(buttons) do
			local pass = Config.Passes[key]
			if player:GetAttribute("Pass_" .. key) then
				b.Text, b.BackgroundColor3, b.TextColor3 = "OWNED", Ui.Colors.Green, Ui.Colors.Text
			elseif pass.Id == 0 then
				b.Text, b.BackgroundColor3, b.TextColor3 = "COMING SOON", Ui.Colors.Panel, Ui.Colors.Dim
			else
				b.Text, b.BackgroundColor3, b.TextColor3 = "R$ " .. pass.Price, Ui.Colors.Gold, Color3.fromRGB(30, 20, 0)
			end
		end
	end
	frame:GetPropertyChangedSignal("Visible"):Connect(refresh)
	player.AttributeChanged:Connect(refresh)
	refresh()
	return frame
end

return Shop
