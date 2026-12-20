-- CrateUi (ModuleScript under ClientMain)
-- The CRATES window (also opened from the pedestals in the lobby) and the spinning reel when you open one.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Icons = require(script.Parent:WaitForChild("Icons"))

local CrateUi = {}

local player = Players.LocalPlayer

local function chanceText(r)
	local c = Config.Rarities[r].Chance
	if player:GetAttribute("Pass_Lucky") then
		c = if r == "Godly" then c * 2 elseif r == "Legendary" then c * 1.5 else c
	end
	return (if c < 10 then string.format("%.1f", c) else tostring(math.floor(c + 0.5))) .. "%"
end

local function randomRarity()
	local total = 0
	for _, r in ipairs(Config.RarityOrder) do
		total += Config.Rarities[r].Chance
	end
	local roll = math.random() * total
	for _, r in ipairs(Config.RarityOrder) do
		roll -= Config.Rarities[r].Chance
		if roll <= 0 then
			return r
		end
	end
	return "Common"
end

function CrateUi.build(gui, remotes, notify)
	local frame, body = Ui.window(gui, "CRATES", UDim2.new(0, 720, 0, 420))
	local list = Ui.make("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.new(0, 200, 1, 0), ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = body })
	Ui.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local right = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, Position = UDim2.new(0, 210, 0, 0), Size = UDim2.new(1, -210, 1, 0), Parent = body })
	Ui.corner(right, 12)

	local current = Config.Crates[1]
	local crateButtons = {}
	local spinning = false

	-- reel overlay
	local reelBox = Ui.make("Frame", { Visible = false, BackgroundColor3 = Color3.fromRGB(10, 10, 16), Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = right })
	Ui.corner(reelBox, 12)
	local reelClip = Ui.make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -20, 0, 110), Position = UDim2.new(0, 10, 0, 60), ZIndex = 21, Parent = reelBox })
	local reel = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), ZIndex = 21, Parent = reelClip })
	Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52), Size = UDim2.new(0, 4, 0, 126), BackgroundColor3 = Ui.Colors.Gold, ZIndex = 25, Parent = reelBox })
	local resultTitle = Ui.text(reelBox, "", { Size = UDim2.new(1, -20, 0, 36), Position = UDim2.new(0, 10, 0, 190), Font = Enum.Font.GothamBlack, ZIndex = 22 })
	local resultSub = Ui.text(reelBox, "", { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.new(0, 10, 0, 228), ZIndex = 22 })
	local again, equip, back
	local lastUid

	local function render()
		for _, c in ipairs(right:GetChildren()) do
			if c ~= reelBox and not c:IsA("UICorner") then
				c:Destroy()
			end
		end
		for id, b in pairs(crateButtons) do
			b.BackgroundColor3 = if id == current.Id then current.Color:Lerp(Color3.new(0, 0, 0), 0.4) else Ui.Colors.Panel2
		end
		Ui.text(right, current.Name, { Size = UDim2.new(1, -20, 0, 30), Position = UDim2.new(0, 10, 0, 8), Font = Enum.Font.GothamBlack, TextColor3 = current.Color })
		local row = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 150), Position = UDim2.new(0, 10, 0, 50), Parent = right })
		Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), Parent = row })
		for i, id in ipairs(current.Pool) do
			local def = Config.getSword(id)
			local cell = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 86, 1, 0), LayoutOrder = i, Parent = row })
			Icons.sword(cell, def, UDim2.new(0, 80, 0, 80), UDim2.new(0, 3, 0, 0))
			Ui.text(cell, def.Name, { Size = UDim2.new(1, 0, 0, 28), Position = UDim2.new(0, 0, 0, 84), TextScaled = true, TextWrapped = true, Font = Enum.Font.GothamBold })
			Ui.text(cell, def.Rarity, { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 114), TextColor3 = Config.Rarities[def.Rarity].Color })
			Ui.text(cell, chanceText(def.Rarity), { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 130), TextColor3 = Ui.Colors.Dim, Font = Enum.Font.Gotham })
		end
		Ui.text(right, "Every sword levels up as you get kills with it: higher level = more coins per kill.", {
			Size = UDim2.new(1, -30, 0, 30),
			Position = UDim2.new(0, 15, 0, 210),
			TextScaled = false,
			TextSize = 13,
			TextWrapped = true,
			Font = Enum.Font.Gotham,
			TextColor3 = Ui.Colors.Dim,
		})
		Ui.button(right, "OPEN  $" .. current.Price, Ui.Colors.Green, {
			Size = UDim2.new(0, 240, 0, 50),
			Position = UDim2.new(0.5, -120, 1, -66),
			Font = Enum.Font.GothamBlack,
		}, function()
			CrateUi.open(current)
		end)
	end

	function CrateUi.show(crateId)
		current = Config.getCrate(crateId) or current
		reelBox.Visible = false
		render()
		Ui.open(frame)
	end

	function CrateUi.open(crate)
		if spinning then
			return
		end
		local res = remotes.OpenCrate:InvokeServer(crate.Id)
		if not res or not res.ok then
			notify(res and res.msg or "Couldn't open the crate", Ui.Colors.Red)
			return
		end
		spinning = true
		lastUid = res.uid
		local result = Config.getSword(res.sword)
		for _, c in ipairs(reel:GetChildren()) do
			c:Destroy()
		end
		resultTitle.Text = ""
		resultSub.Text = ""
		for _, b in ipairs({ again, equip, back }) do
			if b then
				b.Visible = false
			end
		end
		reelBox.Visible = true
		local CELL = 96
		local COUNT = 40
		local WIN = 34
		for i = 1, COUNT do
			local def = if i == WIN then result else Config.getSword(crate.Id .. "_" .. randomRarity())
			local t = Icons.sword(reel, def, UDim2.new(0, CELL - 8, 0, CELL - 8), UDim2.new(0, (i - 1) * CELL + 4, 0, 10))
			t.ZIndex = 22
			for _, d in ipairs(t:GetDescendants()) do
				if d:IsA("GuiObject") then
					d.ZIndex = 23
				end
			end
		end
		reel.Size = UDim2.new(0, COUNT * CELL, 1, 0)
		reel.Position = UDim2.new(0, 0, 0, 0)
		local clipDesign = 720 - 28 - 210 - 20 -- clip width in design pixels
		local target = -((WIN - 1) * CELL + CELL / 2 - clipDesign / 2) + math.random(-30, 30)
		local tw = TweenService:Create(reel, TweenInfo.new(4.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0, target, 0, 0) })
		tw:Play()
		tw.Completed:Wait()
		local rc = Config.Rarities[result.Rarity].Color
		resultTitle.Text = "You got " .. result.Name .. "!"
		resultTitle.TextColor3 = rc
		resultSub.Text = result.Rarity
		resultSub.TextColor3 = rc
		spinning = false
		if not again then
			again = Ui.button(reelBox, "OPEN AGAIN", Ui.Colors.Green, { Size = UDim2.new(0, 150, 0, 42), Position = UDim2.new(0.5, -235, 1, -60), Font = Enum.Font.GothamBlack, ZIndex = 24 }, function()
				CrateUi.open(current)
			end)
			equip = Ui.button(reelBox, "EQUIP", Ui.Colors.Blue, { Size = UDim2.new(0, 150, 0, 42), Position = UDim2.new(0.5, -75, 1, -60), Font = Enum.Font.GothamBlack, ZIndex = 24 }, function()
				if lastUid then
					remotes.Equip:FireServer(lastUid)
				end
			end)
			back = Ui.button(reelBox, "BACK", Ui.Colors.Panel2, { Size = UDim2.new(0, 150, 0, 42), Position = UDim2.new(0.5, 85, 1, -60), Font = Enum.Font.GothamBlack, ZIndex = 24 }, function()
				reelBox.Visible = false
			end)
		end
		again.Text = "AGAIN  $" .. current.Price
		for _, b in ipairs({ again, equip, back }) do
			b.Visible = true
		end
	end

	for i, crate in ipairs(Config.Crates) do
		local b = Ui.button(list, "", Ui.Colors.Panel2, { Size = UDim2.new(1, -6, 0, 44), LayoutOrder = i }, function()
			if not spinning then
				current = crate
				reelBox.Visible = false
				render()
			end
		end)
		Ui.stroke(b, crate.Color, 1.5)
		Ui.text(b, crate.Name, { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.new(0, 8, 0, 4), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextColor3 = crate.Color })
		Ui.text(b, "$" .. crate.Price, { Size = UDim2.new(1, -16, 0, 14), Position = UDim2.new(0, 8, 0, 25), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(120, 255, 120), Font = Enum.Font.Gotham })
		crateButtons[crate.Id] = b
	end
	render()

	-- pedestals in the lobby
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local id = prompt:GetAttribute("CrateId")
		if id then
			CrateUi.show(id)
		end
	end)
	return frame
end

return CrateUi
