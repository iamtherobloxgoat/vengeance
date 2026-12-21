-- ClientMain (LocalScript in StarterPlayer > StarterPlayerScripts)
-- HUD: round status, INVENTORY / CRATES / SHOP buttons, money, player list, kill feed,
-- voting, announcements, damage numbers, spectating, the mobile LUNGE button,
-- spinning crate swords and coins, teammate outlines and VIP / ADMIN chat tags.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script:WaitForChild("Ui"))
local Glyphs = require(script:WaitForChild("Glyphs"))
local Inventory = require(script:WaitForChild("Inventory"))
local CrateUi = require(script:WaitForChild("CrateUi"))
local VotePanel = require(script:WaitForChild("VotePanel"))
local Settings = require(script:WaitForChild("Settings"))
local PlayerList = require(script:WaitForChild("PlayerList"))
local TradeUi = require(script:WaitForChild("TradeUi"))
local Shop = require(script:WaitForChild("Shop"))
local AdminPanel = require(script:WaitForChild("AdminPanel"))

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("Remotes")
local remotes = {}
for _, name in ipairs({ "Vote", "Equip", "Lunge", "Admin", "TradeRequest", "TradeRespond", "TradeAction", "Notify", "Big", "Feed", "Hit", "Coins", "CoinPickup", "Announce", "TradeIncoming", "TradeUpdate", "OpenCrate", "GetProfile", "CrateResult", "CoinsBought", "Settings", "ChatAnnounce" }) do
	remotes[name] = folder:WaitForChild(name)
end
local GameState = ReplicatedStorage:WaitForChild("GameState")

-- the lobby donation board's buttons
task.spawn(function()
	local ok, err = pcall(function()
		require(script:WaitForChild("DonateBoard")).build()
	end)
	if not ok then
		warn("[DonateBoard] " .. tostring(err))
	end
end)

-- sword kill effects play on this device
task.spawn(function()
	local ok, err = pcall(function()
		local KillFx = require(script:WaitForChild("KillFx"))
		KillFx.init(folder:WaitForChild("KillFx"))
		folder:WaitForChild("Victory").OnClientEvent:Connect(function(ids, duration)
			KillFx.victory(ids, duration)
		end)
	end)
	if not ok then
		warn("[KillFx] " .. tostring(err))
	end
end)

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) -- we have our own list
end)

local gui = Ui.make("ScreenGui", { Name = "VengeanceHud", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") })
-- root is sized in "design pixels" and scaled around the screen centre, so it always fits exactly
local root = Ui.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = gui })
local uiScale = Ui.make("UIScale", { Parent = root })
local function rescale()
	local v = workspace.CurrentCamera.ViewportSize
	uiScale.Scale = math.clamp(math.min(v.X / 1000, v.Y / 560), 0.55, 1.25)
	root.Size = UDim2.fromScale(1 / uiScale.Scale, 1 / uiScale.Scale)
end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

-- Toasts ----------------------------------------------------------------------------------
local toasts = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 1, -240), Size = UDim2.new(0, 460, 0, 120), Parent = root })
Ui.make("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), Parent = toasts })
local function toast(text, color)
	local t = Ui.make("TextLabel", {
		Size = UDim2.new(0, 0, 0, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = 0.1,
		Text = "  " .. text .. "  ",
		TextScaled = false,
		TextSize = 17,
		TextColor3 = color or Ui.Colors.Text,
		Parent = toasts,
	})
	Ui.corner(t, 8)
	Ui.stroke(t)
	task.delay(3, function()
		t:Destroy()
	end)
end
remotes.Notify.OnClientEvent:Connect(toast)
remotes.CoinsBought.OnClientEvent:Connect(function(amount)
	toast("+" .. tostring(amount) .. " coins. Thanks for the support!", Ui.Colors.Gold)
end)
remotes.Coins.OnClientEvent:Connect(function(amount, reason)
	toast("+$" .. amount .. "  " .. (reason or ""), Color3.fromRGB(120, 255, 120))
end)

-- Windows ---------------------------------------------------------------------------------------
local inventory = Inventory.build(root, remotes)
do
	local ok, err = pcall(CrateUi.build, root, remotes, toast)
	if not ok then
		warn("[HUD] crate panel failed: " .. tostring(err))
	end
end
local shop = Shop.build(root)
VotePanel.build(root, remotes, GameState)
PlayerList.build(root, remotes)
TradeUi.build(root, remotes, toast)

-- Top bar: square icon buttons ---------------------------------------------------------------------
local NAVY = Ui.Colors.Panel
local topBar = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.new(0, 400, 0, 50), Parent = root })
Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = topBar })
local function iconButton(parent, order, draw, onClick)
	local b = Ui.button(parent, "", NAVY, { Size = UDim2.new(0, 46, 0, 46), LayoutOrder = order }, onClick)
	b.BackgroundTransparency = 0.12
	local c = b:FindFirstChildOfClass("UICorner")
	if c then
		c.CornerRadius = UDim.new(0, 10)
	end
	Ui.stroke(b)
	draw(b)
	return b
end
iconButton(topBar, 1, function(b)
	Glyphs.swords(b, 22, Ui.Colors.Text)
end, function()
	Ui.toggle(inventory)
end)
iconButton(topBar, 2, function(b)
	Glyphs.crate(b, 22, Ui.Colors.Text)
end, function()
	CrateUi.browse()
end)
iconButton(topBar, 3, function(b)
	Glyphs.bag(b, 22, Ui.Colors.Text)
end, function()
	Ui.toggle(shop)
end)
local settingsWindow = Settings.build(root, remotes, toast)
iconButton(topBar, 4, function(b)
	Glyphs.gear(b, 22, Ui.Colors.Text, NAVY)
end, function()
	Ui.toggle(settingsWindow)
end)
local admin
local function setupAdmin()
	if player:GetAttribute("IsAdmin") and not admin then
		admin = AdminPanel.build(root, remotes)
		local b = Ui.button(root, "Admin", Ui.Colors.Panel, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 12, 1, -290),
			Size = UDim2.new(0, 76, 0, 34),
			BackgroundTransparency = 0.12,
			TextScaled = false,
			TextSize = 16,
			Font = Enum.Font.BuilderSansBold,
			TextColor3 = Ui.Colors.Accent,
		}, function()
			Ui.toggle(admin)
		end)
		Ui.stroke(b)
	end
end
setupAdmin()
player:GetAttributeChangedSignal("IsAdmin"):Connect(setupAdmin)

-- Autoclicker (top right, next to the money) --------------------------------------------------------
local autoOn = false
local autoButton = iconButton(root, 0, function(b)
	Glyphs.cursor(b, 22, Ui.Colors.Text)
end, nil)
autoButton.AnchorPoint = Vector2.new(1, 0)
autoButton.Position = UDim2.new(1, -140, 0, 10)
local autoStroke = Ui.stroke(autoButton, Ui.Colors.Green, 1.5)
autoStroke.Enabled = false
autoButton.Activated:Connect(function()
	autoOn = not autoOn
	autoStroke.Enabled = autoOn
	autoButton.BackgroundColor3 = if autoOn then Color3.fromRGB(22, 54, 38) else NAVY
	toast(if autoOn then "Autoclicker ON" else "Autoclicker OFF", if autoOn then Ui.Colors.Green else Ui.Colors.Dim)
end)
task.spawn(function()
	while true do
		task.wait(0.12)
		if autoOn then
			local char = player.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if tool then
				tool:Activate()
			end
		end
	end
end)

-- Money (top right) ---------------------------------------------------------------------------------
local money = Ui.make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.new(0, 118, 0, 46), BackgroundColor3 = NAVY, BackgroundTransparency = 0.12, Parent = root })
Ui.corner(money, 10)
Ui.stroke(money)
local coinDot = Ui.make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.new(0, 16, 0, 16), BackgroundColor3 = Ui.Colors.Gold, Parent = money })
Ui.corner(coinDot, 8)
Ui.make("UIStroke", { Color = Color3.fromRGB(170, 120, 30), Thickness = 2, Parent = coinDot })
local moneyText = Ui.text(money, "0", { Size = UDim2.new(1, -46, 0, 24), Position = UDim2.new(0, 36, 0.5, -12), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.BuilderSansExtraBold, TextColor3 = Ui.Colors.Text })
local function updateMoney()
	local n = tostring(player:GetAttribute("Coins") or 0)
	moneyText.Text = n:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end
updateMoney()
player:GetAttributeChangedSignal("Coins"):Connect(updateMoney)

-- Round status (top centre, under the buttons) ----------------------------------------------------------
local title = Ui.text(root, "", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 72), Size = UDim2.new(0, 600, 0, 42), Font = Enum.Font.BuilderSansExtraBold, TextStrokeTransparency = 0.7 })
local sub = Ui.text(root, "", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 114), Size = UDim2.new(0, 400, 0, 20), Font = Enum.Font.BuilderSansExtraBold, TextColor3 = Color3.fromRGB(255, 150, 50) })
local function updateStatus()
	title.Text = GameState:GetAttribute("Title") or ""
	local s = GameState:GetAttribute("Sub") or ""
	local endsAt = GameState:GetAttribute("EndsAt") or 0
	if s ~= "" then
		sub.Text = s
		sub.TextColor3 = if GameState:GetAttribute("SubRed") then Color3.fromRGB(230, 50, 50) else Color3.fromRGB(255, 150, 50)
	elseif endsAt > 0 then
		local left = math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
		sub.Text = string.format("%02d:%02d", left // 60, left % 60)
		sub.TextColor3 = Color3.fromRGB(255, 150, 50)
	else
		sub.Text = ""
	end
end
task.spawn(function()
	while true do
		updateStatus()
		task.wait(0.25)
	end
end)

-- Announcement (bottom) ------------------------------------------------------------------------------------
local announce = Ui.text(root, "", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -170), Size = UDim2.new(0, 760, 0, 40), Font = Enum.Font.BuilderSansExtraBold, TextStrokeTransparency = 0.6, Visible = false })
local announceId = 0
remotes.Announce.OnClientEvent:Connect(function(text)
	announceId += 1
	local id = announceId
	announce.Text = text
	announce.Visible = true
	task.delay(5, function()
		if announceId == id then
			announce.Visible = false
		end
	end)
end)

-- Big centre text ---------------------------------------------------------------------------------------------
local bigText = Ui.text(root, "", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.new(0, 760, 0, 64), Font = Enum.Font.BuilderSansExtraBold, TextStrokeTransparency = 0.3, Visible = false })
local bigSub = Ui.text(root, "", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.4, 46), Size = UDim2.new(0, 600, 0, 24), Font = Enum.Font.BuilderSansBold, TextStrokeTransparency = 0.4, Visible = false })
local bigScale = Ui.make("UIScale", { Parent = bigText })
local bigId = 0
remotes.Big.OnClientEvent:Connect(function(text, color, s)
	bigId += 1
	local id = bigId
	bigText.Text = text
	bigText.TextColor3 = color or Color3.new(1, 1, 1)
	bigText.Visible = true
	bigSub.Text = s or ""
	bigSub.Visible = s ~= nil
	bigScale.Scale = 1.4
	TweenService:Create(bigScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(2.5, function()
		if bigId == id then
			bigText.Visible = false
			bigSub.Visible = false
		end
	end)
end)

-- Kill feed (left) ----------------------------------------------------------------------------------------------
local feed = Ui.make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 150), Size = UDim2.new(0, 300, 0, 200), Parent = root })
Ui.make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = feed })
local feedN = 0
remotes.Feed.OnClientEvent:Connect(function(killer, victim, sword, rarity)
	feedN += 1
	local color = Config.Rarities[rarity] and Config.Rarities[rarity].Color or Color3.new(1, 1, 1)
	local hex = string.format("#%02x%02x%02x", color.R * 255, color.G * 255, color.B * 255)
	local text = if killer == "" then string.format("<b>%s</b> %s", victim, sword) else string.format('<b>%s</b> <font color="%s">[%s]</font> <b>%s</b>', killer, hex, sword, victim)
	local row = Ui.make("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = if killer == player.Name or victim == player.Name then Color3.fromRGB(70, 55, 15) else Ui.Colors.Panel, BackgroundTransparency = 0.3, LayoutOrder = feedN, Parent = feed })
	Ui.corner(row, 8)
	Ui.text(row, text, { RichText = true, Size = UDim2.new(1, -12, 1, -6), Position = UDim2.new(0, 6, 0, 3), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.BuilderSansMedium })
	local list = {}
	for _, c in ipairs(feed:GetChildren()) do
		if c:IsA("Frame") then
			table.insert(list, c)
		end
	end
	if #list > 6 then
		table.sort(list, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		list[1]:Destroy()
	end
	task.delay(7, function()
		if row.Parent then
			row:Destroy()
		end
	end)
end)

-- Floating numbers (damage, coins) ---------------------------------------------------------------------------------
local function floatText(position, text, color)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = position + Vector3.new(math.random(-10, 10) / 10, 2.5, math.random(-10, 10) / 10)
	anchor.Parent = workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 90, 0, 40)
	bb.AlwaysOnTop = true
	bb.Adornee = anchor
	bb.Parent = anchor
	local t = Ui.text(bb, text, { Size = UDim2.fromScale(1, 1), Font = Enum.Font.BuilderSansExtraBold, TextColor3 = color, TextStrokeTransparency = 0.2 })
	TweenService:Create(bb, TweenInfo.new(0.8), { StudsOffset = Vector3.new(0, 2.5, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.9)
end
remotes.Hit.OnClientEvent:Connect(function(damage, position)
	if player:GetAttribute("Set_DmgNumbers") == false then
		return
	end
	floatText(position, tostring(math.floor(damage)), if damage >= 25 then Color3.fromRGB(255, 80, 60) else Color3.fromRGB(255, 230, 120))
end)
remotes.CoinPickup.OnClientEvent:Connect(function(amount, position)
	floatText(position, "+$" .. amount, Color3.fromRGB(120, 255, 120))
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = 0.4
	s.PlaybackSpeed = 1.6
	s.Parent = gui
	s:Play()
	Debris:AddItem(s, 2)
end)

-- Spectate (left, under the feed area) -------------------------------------------------------------------------
local spectating = nil
local specBar = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -100), Size = UDim2.new(0, 360, 0, 50), BackgroundColor3 = Ui.Colors.Panel, BackgroundTransparency = 0.1, Visible = false, Parent = root })
Ui.corner(specBar, 12)
local specName = Ui.text(specBar, "", { Size = UDim2.new(1, -120, 1, -16), Position = UDim2.new(0, 60, 0, 8), Font = Enum.Font.BuilderSansExtraBold })
local function aliveList()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p:GetAttribute("Alive") and p.Character and p.Character:FindFirstChildOfClass("Humanoid") then
			table.insert(list, p)
		end
	end
	return list
end
local function setSpectate(p)
	spectating = p
	local cam = workspace.CurrentCamera
	if p and p.Character then
		cam.CameraSubject = p.Character:FindFirstChildOfClass("Humanoid")
		specName.Text = "SPECTATING  " .. string.upper(p.Name)
		specBar.Visible = true
	else
		spectating = nil
		specBar.Visible = false
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			cam.CameraSubject = hum
		end
	end
end
local function cycle(dir)
	local list = aliveList()
	if #list == 0 then
		setSpectate(nil)
		toast("Nobody to spectate right now", Ui.Colors.Dim)
		return
	end
	local i = table.find(list, spectating) or 0
	i = (i - 1 + dir) % #list + 1
	setSpectate(list[i])
end
Ui.button(specBar, "◀", Ui.Colors.Panel2, { Size = UDim2.new(0, 44, 0, 38), Position = UDim2.new(0, 6, 0, 6) }, function()
	cycle(-1)
end)
Ui.button(specBar, "▶", Ui.Colors.Panel2, { Size = UDim2.new(0, 44, 0, 38), Position = UDim2.new(1, -50, 0, 6) }, function()
	cycle(1)
end)
local eye = Ui.button(root, "", NAVY, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -230), Size = UDim2.new(0, 50, 0, 50) }, function()
	if spectating then
		setSpectate(nil)
	elseif player:GetAttribute("Alive") then
		toast("You can spectate after you die", Ui.Colors.Dim)
	else
		cycle(1)
	end
end)
Glyphs.eye(eye, 28, Color3.new(1, 1, 1))
RunService.Heartbeat:Connect(function()
	if spectating and (not spectating.Parent or not spectating:GetAttribute("Alive") or player:GetAttribute("Alive")) then
		local list = aliveList()
		if #list > 0 and not player:GetAttribute("Alive") then
			setSpectate(list[1])
		else
			setSpectate(nil)
		end
	end
end)
player.CharacterAdded:Connect(function()
	if spectating then
		task.wait()
		setSpectate(spectating)
	end
end)

-- Shift lock button (phones; PC already has Shift) -----------------------------------------------------------------
-- Locks your character to face where the camera looks, with the camera over your shoulder.
if UserInputService.TouchEnabled then
	local shiftOn = false
	local lockButton = Ui.button(root, "", NAVY, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -170, 1, -50), Size = UDim2.new(0, 70, 0, 70) }, nil)
	Ui.corner(lockButton, 35)
	local lockStroke = Ui.stroke(lockButton, Color3.new(1, 1, 1), 2)
	lockStroke.Transparency = 0.6
	-- crosshair icon
	local ringIcon = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 30, 0, 30), BackgroundTransparency = 1, Parent = lockButton })
	Ui.corner(ringIcon, 15)
	Ui.stroke(ringIcon, Color3.new(1, 1, 1), 2.5)
	local dot = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 8, 0, 8), BackgroundColor3 = Color3.new(1, 1, 1), Parent = lockButton })
	Ui.corner(dot, 4)
	local function apply()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.AutoRotate = not shiftOn
			hum.CameraOffset = if shiftOn then Vector3.new(1.75, 0, 0) else Vector3.zero
		end
		lockButton.BackgroundColor3 = if shiftOn then Color3.fromRGB(40, 90, 200) else NAVY
		lockStroke.Transparency = if shiftOn then 0 else 0.6
	end
	lockButton.Activated:Connect(function()
		shiftOn = not shiftOn
		apply()
	end)
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("Humanoid", 5)
		apply()
	end)
	RunService:BindToRenderStep("VengeanceShiftLock", Enum.RenderPriority.Camera.Value + 1, function()
		if not shiftOn then
			return
		end
		local char = player.Character
		local rootPart = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if rootPart and hum and hum.Health > 0 and not rootPart.Anchored then
			local look = workspace.CurrentCamera.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			if flat.Magnitude > 0.01 then
				rootPart.CFrame = CFrame.lookAt(rootPart.Position, rootPart.Position + flat)
			end
		end
	end)
end

-- Camera safety: always follow your current body
local function followCamera(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum and not spectating then
		workspace.CurrentCamera.CameraSubject = hum
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
end
player.CharacterAdded:Connect(followCamera)
if player.Character then
	task.spawn(followCamera, player.Character)
end

-- Spinning crate swords and coins (done here so it's smooth) ---------------------------------------------------------
local spinners = {}
local function track(m)
	if m:IsA("Model") and m:GetAttribute("Spin") and not spinners[m] then
		spinners[m] = { base = m:GetPivot(), angle = math.random() * 6, speed = m:GetAttribute("Spin"), bob = m:GetAttribute("Bob") }
	end
end
for _, d in ipairs(workspace:GetDescendants()) do
	track(d)
end
workspace.DescendantAdded:Connect(function(d)
	task.defer(track, d)
end)
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	for m, s in pairs(spinners) do
		if not m.Parent then
			spinners[m] = nil
		else
			s.angle += s.speed * dt
			local pos = s.base.Position
			local rot = CFrame.new(pos) * CFrame.Angles(0, s.angle, 0) * (CFrame.new(pos):Inverse() * s.base)
			if s.bob then
				rot += Vector3.new(0, math.sin(t * 2 + s.angle) * 0.5, 0)
			end
			m:PivotTo(rot)
		end
	end
end)

-- Teammate outlines ---------------------------------------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(1)
		local mySquad = player:GetAttribute("Squad")
		for _, p in ipairs(Players:GetPlayers()) do
			local char = p.Character
			if char and p ~= player then
				local h = char:FindFirstChild("TeamOutline")
				local mate = mySquad ~= nil and p:GetAttribute("Squad") == mySquad and p:GetAttribute("Alive") and player:GetAttribute("Alive")
				if mate and not h then
					h = Instance.new("Highlight")
					h.Name = "TeamOutline"
					h.FillTransparency = 1
					h.OutlineColor = Color3.fromRGB(80, 255, 120)
					h.Parent = char
				elseif not mate and h then
					h:Destroy()
				end
			end
		end
	end
end)

-- server announcements in chat (donations, purchases, Godly unboxes) ---------------------------------------------
remotes.ChatAnnounce.OnClientEvent:Connect(function(text, color)
	local line = '<font color="' .. (color or "#ffffff") .. '"><b>' .. text .. "</b></font>"
	local ok = pcall(function()
		local channels = TextChatService:WaitForChild("TextChannels", 5)
		local general = channels and channels:WaitForChild("RBXGeneral", 5)
		general:DisplaySystemMessage(line)
	end)
	if not ok then
		pcall(function()
			game:GetService("StarterGui"):SetCore("ChatMakeSystemMessage", { Text = text, Color = Color3.fromHex(color or "#ffffff"), Font = Enum.Font.BuilderSansBold })
		end)
	end
end)

-- VIP / ADMIN chat tags -------------------------------------------------------------------------------------------------
TextChatService.OnIncomingMessage = function(message)
	local props = Instance.new("TextChatMessageProperties")
	local source = message.TextSource
	local p = source and Players:GetPlayerByUserId(source.UserId)
	if p then
		local prefix = ""
		if p:GetAttribute("IsAdmin") then
			prefix ..= '<font color="#ff5a5a">[ADMIN]</font> '
		end
		if p:GetAttribute("Pass_VIP") then
			prefix ..= '<font color="#ffc832">[VIP]</font> '
		end
		props.PrefixText = prefix .. message.PrefixText
	end
	return props
end

task.delay(2, function()
	toast("Welcome to " .. Config.GameName .. "! Open crates with coins and win rounds.", Ui.Colors.Gold)
end)
