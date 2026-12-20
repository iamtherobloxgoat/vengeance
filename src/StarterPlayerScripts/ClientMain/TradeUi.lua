-- TradeUi (ModuleScript under ClientMain)
-- Incoming trade requests and the trade window: tap your swords to offer them,
-- tap an offered sword to take it back, both press READY, and after 3 seconds they swap.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Inventory = require(script.Parent:WaitForChild("Inventory"))

local TradeUi = {}

local me = Players.LocalPlayer

function TradeUi.build(gui, remotes, notify)
	-- incoming request popup ----------------------------------------------------------------
	local popup = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 150),
		Size = UDim2.new(0, 340, 0, 110),
		BackgroundColor3 = Ui.Colors.Panel,
		Visible = false,
		ZIndex = 30,
		Parent = gui,
	})
	Ui.corner(popup, 10)
	Ui.stroke(popup)
	local popupText = Ui.text(popup, "", { Size = UDim2.new(1, -20, 0, 40), Position = UDim2.new(0, 10, 0, 8), Font = Enum.Font.BuilderSansBold, TextWrapped = true, ZIndex = 31 })
	local pending = nil
	local accept = Ui.button(popup, "ACCEPT", Ui.Colors.Green, { Size = UDim2.new(0.5, -15, 0, 40), Position = UDim2.new(0, 10, 1, -50), Font = Enum.Font.BuilderSansExtraBold, ZIndex = 31 })
	local decline = Ui.button(popup, "DECLINE", Ui.Colors.Red, { Size = UDim2.new(0.5, -15, 0, 40), Position = UDim2.new(0.5, 5, 1, -50), Font = Enum.Font.BuilderSansExtraBold, ZIndex = 31 })
	accept.Activated:Connect(function()
		if pending then
			remotes.TradeRespond:FireServer(pending, true)
		end
		popup.Visible = false
	end)
	decline.Activated:Connect(function()
		if pending then
			remotes.TradeRespond:FireServer(pending, false)
		end
		popup.Visible = false
	end)
	remotes.TradeIncoming.OnClientEvent:Connect(function(from)
		pending = from
		popupText.Text = from.Name .. " wants to trade with you!"
		popup.Visible = true
		task.delay(20, function()
			if pending == from then
				popup.Visible = false
			end
		end)
	end)

	-- trade window ----------------------------------------------------------------------------------
	local frame, body = Ui.window(gui, "TRADE", UDim2.new(0, 720, 0, 430))
	-- the X button cancels the trade
	for _, c in ipairs(frame:GetChildren()) do
		if c:IsA("TextButton") and c.Text == "X" then
			c.Activated:Connect(function()
				remotes.TradeAction:FireServer("cancel")
			end)
		end
	end

	local function side(x, title)
		local f = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, Position = UDim2.new(x, if x == 0 then 0 else 5, 0, 0), Size = UDim2.new(0.5, -5, 0, 190), Parent = body })
		Ui.corner(f, 12)
		local t = Ui.text(f, title, { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.new(0, 10, 0, 6), Font = Enum.Font.BuilderSansExtraBold, TextXAlignment = Enum.TextXAlignment.Left })
		local grid = Ui.make("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 30), Size = UDim2.new(1, -16, 1, -38), ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = f })
		Ui.make("UIGridLayout", { CellSize = UDim2.new(0, 70, 0, 70), CellPadding = UDim2.new(0, 6, 0, 6), Parent = grid })
		local ready = Ui.text(f, "", { Size = UDim2.new(0, 120, 0, 18), Position = UDim2.new(1, -128, 0, 7), Font = Enum.Font.BuilderSansExtraBold, TextXAlignment = Enum.TextXAlignment.Right })
		return grid, t, ready, f
	end
	local myGrid, _myTitle, myReadyText, myBox = side(0, "YOUR OFFER")
	local theirGrid, theirTitle, theirReadyText, theirBox = side(0.5, "THEIR OFFER")

	Ui.text(body, "YOUR SWORDS (tap to offer)", { Size = UDim2.new(0, 300, 0, 16), Position = UDim2.new(0, 0, 0, 198), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.Colors.Dim, Font = Enum.Font.BuilderSansBold })
	local strip = Ui.make("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 218), Size = UDim2.new(1, -170, 0, 92), ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), Parent = body })
	Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = strip })
	local readyButton = Ui.button(body, "READY", Ui.Colors.Green, { Size = UDim2.new(0, 160, 0, 50), Position = UDim2.new(1, -160, 0, 222), Font = Enum.Font.BuilderSansExtraBold }, function()
		remotes.TradeAction:FireServer("ready")
	end)
	local statusText = Ui.text(body, "", { Size = UDim2.new(0, 160, 0, 30), Position = UDim2.new(1, -160, 0, 278), Font = Enum.Font.BuilderSansBold, TextColor3 = Ui.Colors.Gold })

	local state = nil

	local function tile(parent, item, onTap, order)
		local def = Config.getSword(item.s)
		local t = Icons.sword(parent, def, UDim2.new(0, 70, 0, 70))
		t.LayoutOrder = order or 0
		Ui.text(t, "Lv " .. Config.levelFromXp(item.x), { Size = UDim2.new(1, -6, 0, 12), Position = UDim2.new(0, 3, 1, -14), TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.BuilderSansExtraBold })
		if onTap then
			local b = Ui.make("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = t })
			b.Activated:Connect(onTap)
		end
		return t
	end

	local function render()
		if not state then
			return
		end
		for _, g in ipairs({ myGrid, theirGrid, strip }) do
			for _, c in ipairs(g:GetChildren()) do
				if c:IsA("Frame") then
					c:Destroy()
				end
			end
		end
		theirTitle.Text = string.upper(state.partner) .. "'S OFFER"
		local offered = {}
		for _, item in ipairs(state.mine) do
			offered[item.u] = true
			tile(myGrid, item, function()
				remotes.TradeAction:FireServer("remove", item.u)
			end)
		end
		for _, item in ipairs(state.theirs) do
			tile(theirGrid, item, nil)
		end
		for i, item in ipairs(Icons.sortItems(Inventory.items())) do
			if not offered[item.u] and not item.l then
				tile(strip, item, function()
					remotes.TradeAction:FireServer("add", item.u)
				end, i)
			end
		end
		myReadyText.Text = if state.myReady then "READY" else ""
		myReadyText.TextColor3 = Ui.Colors.Green
		theirReadyText.Text = if state.theirReady then "READY" else "not ready"
		theirReadyText.TextColor3 = if state.theirReady then Ui.Colors.Green else Ui.Colors.Dim
		myBox.BackgroundColor3 = if state.myReady then Color3.fromRGB(30, 60, 40) else Ui.Colors.Panel2
		theirBox.BackgroundColor3 = if state.theirReady then Color3.fromRGB(30, 60, 40) else Ui.Colors.Panel2
		readyButton.Text = if state.myReady then "UNREADY" else "READY"
		readyButton.BackgroundColor3 = if state.myReady then Ui.Colors.Red else Ui.Colors.Green
		statusText.Text = if state.countdown then ("Trading in " .. state.countdown .. "...") else ""
	end

	remotes.TradeUpdate.OnClientEvent:Connect(function(s, reason)
		state = s
		if s then
			render()
			if not frame.Visible then
				Ui.open(frame)
			end
		else
			Ui.close(frame)
			if reason then
				notify(reason, if reason == "Trade complete!" then Ui.Colors.Green else Ui.Colors.Red)
			end
		end
	end)
	me.AttributeChanged:Connect(function(name)
		if name == "Inventory" and frame.Visible then
			render()
		end
	end)
	return frame
end

return TradeUi
