-- ClientMain (LocalScript in StarterPlayer > StarterPlayerScripts)
-- The HUD: coins, PLAY / SHOP / LOBBY / ADMIN buttons, mode status, kill feed,
-- big announcements, damage numbers, the mobile LUNGE button and VIP / ADMIN chat tags.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script:WaitForChild("Ui"))
local Menu = require(script:WaitForChild("Menu"))
local Shop = require(script:WaitForChild("Shop"))
local AdminPanel = require(script:WaitForChild("AdminPanel"))

local player = Players.LocalPlayer
local remotes = {}
local folder = ReplicatedStorage:WaitForChild("Remotes")
for _, name in ipairs({ "ChooseMode", "Lobby", "Buy", "Equip", "SetKillFx", "Lunge", "Admin", "Notify", "Big", "Feed", "Hit", "Coins" }) do
	remotes[name] = folder:WaitForChild(name)
end
local GameState = ReplicatedStorage:WaitForChild("GameState")

local gui = Ui.make("ScreenGui", {
	Name = "BladeClashHud",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- scale everything to the screen (phones get a smaller UI)
local uiScale = Ui.make("UIScale", { Parent = gui })
local function rescale()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local v = cam.ViewportSize
	uiScale.Scale = math.clamp(math.min(v.X / 1000, v.Y / 560), 0.55, 1.25)
end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

-- the root frame is sized in "design pixels" so UIScale can shrink it to fit
local root = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
local function fitRoot()
	root.Size = UDim2.fromScale(1 / uiScale.Scale, 1 / uiScale.Scale)
end
fitRoot()
uiScale:GetPropertyChangedSignal("Scale"):Connect(fitRoot)

-- Windows -----------------------------------------------------------------------
local menu = Menu.build(root, remotes)
local shop = Shop.build(root, remotes)
local admin

-- Coins ---------------------------------------------------------------------------
local coinPill = Ui.make("Frame", {
	Position = UDim2.new(0, 14, 0, 62),
	Size = UDim2.new(0, 150, 0, 40),
	BackgroundColor3 = Ui.Colors.Panel,
	BackgroundTransparency = 0.15,
	Parent = root,
})
Ui.corner(coinPill, 20)
Ui.stroke(coinPill, Ui.Colors.Gold, 2)
Ui.text(coinPill, "🪙", { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(0, 6, 0, 5) })
local coinText = Ui.text(coinPill, "0", { Size = UDim2.new(1, -46, 0, 26), Position = UDim2.new(0, 40, 0, 7), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextColor3 = Ui.Colors.Gold })
local function updateCoins()
	coinText.Text = tostring(player:GetAttribute("Coins") or 0)
end
updateCoins()
player:GetAttributeChangedSignal("Coins"):Connect(updateCoins)

-- Dock ------------------------------------------------------------------------------
local dock = Ui.make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 14, 0, 112), Size = UDim2.new(0, 76, 0, 340), Parent = root })
Ui.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = dock })
local function dockButton(order, icon, label, color, onClick)
	local b = Ui.button(dock, "", Ui.Colors.Panel, { Size = UDim2.new(0, 76, 0, 70), LayoutOrder = order, BackgroundTransparency = 0.1 }, onClick)
	Ui.stroke(b, color, 2)
	Ui.text(b, icon, { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0, 6) })
	Ui.text(b, label, { Size = UDim2.new(1, -6, 0, 18), Position = UDim2.new(0, 3, 0, 44), Font = Enum.Font.GothamBlack, TextColor3 = color })
	return b
end
dockButton(1, "⚔️", "PLAY", Ui.Colors.Gold, function()
	Ui.toggle(menu)
end)
dockButton(2, "🛒", "SHOP", Ui.Colors.Green, function()
	Ui.toggle(shop)
end)
local lobbyButton = dockButton(3, "🏠", "LOBBY", Ui.Colors.Blue, function()
	remotes.Lobby:FireServer()
end)
local adminButton
local function setupAdmin()
	if player:GetAttribute("IsAdmin") and not admin then
		admin = AdminPanel.build(root, remotes)
		adminButton = dockButton(4, "🛠️", "ADMIN", Ui.Colors.Red, function()
			Ui.toggle(admin)
		end)
	end
end
setupAdmin()
player:GetAttributeChangedSignal("IsAdmin"):Connect(setupAdmin)

-- Status bar (top centre) ------------------------------------------------------------
local status = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 58),
	Size = UDim2.new(0, 360, 0, 46),
	BackgroundColor3 = Ui.Colors.Panel,
	BackgroundTransparency = 0.15,
	Parent = root,
})
Ui.corner(status, 14)
local statusStroke = Ui.stroke(status, Ui.Colors.Gold, 2)
local statusText = Ui.text(status, "", { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0, 10, 0, 4), Font = Enum.Font.GothamBlack, RichText = true })
local statusSub = Ui.text(status, "", { Size = UDim2.new(1, -20, 0, 14), Position = UDim2.new(0, 10, 0, 28), Font = Enum.Font.Gotham, TextColor3 = Ui.Colors.Dim })

local function fmtTime(s)
	s = math.max(0, s)
	return string.format("%d:%02d", s // 60, s % 60)
end

local function updateStatus()
	local zone = player:GetAttribute("Zone") or "Lobby"
	lobbyButton.Visible = zone ~= "Lobby" or player:GetAttribute("Queued") == true
	if zone == "Lobby" then
		if player:GetAttribute("Queued") then
			statusStroke.Color = Ui.Colors.Purple
			statusText.Text = "LOOKING FOR A DUEL..."
			statusSub.Text = (GameState:GetAttribute("QueueCount") or 1) .. " in queue · press PLAY to cancel"
		else
			statusStroke.Color = Ui.Colors.Gold
			statusText.Text = "LOBBY"
			statusSub.Text = "Press PLAY or walk into a portal"
		end
	elseif zone == "FFA" then
		statusStroke.Color = Ui.Colors.Orange
		statusText.Text = "FREE FOR ALL"
		statusSub.Text = "Streak: " .. (player:GetAttribute("Streak") or 0) .. " · click to slash, double-click to lunge"
	elseif zone == "Team" then
		local red, blue = GameState:GetAttribute("RedScore") or 0, GameState:GetAttribute("BlueScore") or 0
		local mine = player.Team and player.Team.Name or ""
		statusStroke.Color = if mine == "Red" then Ui.Colors.Red else Ui.Colors.Blue
		statusText.Text = string.format('<font color="#ff5555">RED %d</font>   %s   <font color="#5599ff">%d BLUE</font>', red, fmtTime(GameState:GetAttribute("TeamTime") or 0), blue)
		statusSub.Text = if GameState:GetAttribute("TeamIntermission") then "Next round starting..." else ("You're on " .. string.upper(mine) .. " · first to " .. (GameState:GetAttribute("TeamTarget") or 25))
	elseif zone == "Duel" then
		statusStroke.Color = Ui.Colors.Purple
		statusText.Text = "YOU  " .. (player:GetAttribute("DuelScore") or "0 - 0") .. "  " .. string.upper(player:GetAttribute("DuelOpp") or "?")
		statusSub.Text = "Duel · best of 3"
	end
end
player.AttributeChanged:Connect(updateStatus)
GameState.AttributeChanged:Connect(updateStatus)
player:GetPropertyChangedSignal("Team"):Connect(updateStatus)
updateStatus()

-- Kill feed (right side) ------------------------------------------------------------------
local feed = Ui.make("Frame", { AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1, Position = UDim2.new(1, -14, 0.3, 0), Size = UDim2.new(0, 300, 0, 200), Parent = root })
Ui.make("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Parent = feed })
local feedOrder = 0
remotes.Feed.OnClientEvent:Connect(function(killer, victim, how, _zone)
	feedOrder += 1
	local mine = killer == player.Name or victim == player.Name
	local row = Ui.make("Frame", {
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundColor3 = if mine then Color3.fromRGB(70, 55, 15) else Ui.Colors.Panel,
		BackgroundTransparency = 0.25,
		LayoutOrder = feedOrder,
		Parent = feed,
	})
	Ui.corner(row, 8)
	Ui.text(row, string.format('<b>%s</b>  <font color="#aaaacc">⚔ %s</font>  <b>%s</b>', killer, how, victim), {
		RichText = true,
		Size = UDim2.new(1, -12, 1, -6),
		Position = UDim2.new(0, 6, 0, 3),
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = Enum.Font.Gotham,
	})
	local rows = {}
	for _, c in ipairs(feed:GetChildren()) do
		if c:IsA("Frame") then
			table.insert(rows, c)
		end
	end
	if #rows > 6 then
		table.sort(rows, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		rows[1]:Destroy()
	end
	task.delay(7, function()
		if row.Parent then
			row:Destroy()
		end
	end)
end)

-- Big centre text ------------------------------------------------------------------------
local bigText = Ui.text(root, "", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.36),
	Size = UDim2.new(0, 700, 0, 70),
	Font = Enum.Font.GothamBlack,
	TextStrokeTransparency = 0.3,
	Visible = false,
})
local bigSub = Ui.text(root, "", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.36, 50),
	Size = UDim2.new(0, 600, 0, 28),
	Font = Enum.Font.GothamBold,
	TextStrokeTransparency = 0.4,
	Visible = false,
})
local bigScale = Ui.make("UIScale", { Parent = bigText })
local bigId = 0
remotes.Big.OnClientEvent:Connect(function(text, color, sub)
	bigId += 1
	local id = bigId
	bigText.Text = text
	bigText.TextColor3 = color or Color3.new(1, 1, 1)
	bigText.Visible = true
	bigSub.Text = sub or ""
	bigSub.Visible = sub ~= nil
	bigScale.Scale = 1.4
	TweenService:Create(bigScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(2.2, function()
		if bigId == id then
			bigText.Visible = false
			bigSub.Visible = false
		end
	end)
end)

-- Toasts (bottom centre) -----------------------------------------------------------------
local toasts = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 1, -110), Size = UDim2.new(0, 420, 0, 120), Parent = root })
Ui.make("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), Parent = toasts })
local function toast(text, color)
	local t = Ui.make("TextLabel", {
		Size = UDim2.new(0, 0, 0, 34),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = 0.1,
		Text = "  " .. text .. "  ",
		TextScaled = false,
		TextSize = 18,
		TextColor3 = color or Ui.Colors.Text,
		Parent = toasts,
	})
	Ui.corner(t, 10)
	Ui.stroke(t, color or Ui.Colors.Stroke, 1.5)
	task.delay(2.8, function()
		t:Destroy()
	end)
end
remotes.Notify.OnClientEvent:Connect(toast)
remotes.Coins.OnClientEvent:Connect(function(amount, reason)
	toast("+" .. amount .. " 🪙  " .. (reason or ""), Ui.Colors.Gold)
end)

-- Damage numbers ---------------------------------------------------------------------------
remotes.Hit.OnClientEvent:Connect(function(damage, position)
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
	bb.Size = UDim2.new(0, 80, 0, 40)
	bb.AlwaysOnTop = true
	bb.Adornee = anchor
	bb.Parent = anchor
	local t = Ui.text(bb, tostring(math.floor(damage)), {
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.GothamBlack,
		TextColor3 = if damage >= 25 then Color3.fromRGB(255, 80, 60) else Color3.fromRGB(255, 230, 120),
		TextStrokeTransparency = 0.2,
	})
	TweenService:Create(bb, TweenInfo.new(0.7), { StudsOffset = Vector3.new(0, 2.5, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.8)
end)

-- Mobile LUNGE button --------------------------------------------------------------------------
if UserInputService.TouchEnabled then
	local lunge = Ui.button(root, "LUNGE", Ui.Colors.Red, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -150, 1, -40),
		Size = UDim2.new(0, 86, 0, 86),
		Font = Enum.Font.GothamBlack,
		BackgroundTransparency = 0.2,
		Visible = false,
	}, function()
		remotes.Lunge:FireServer()
	end)
	Ui.corner(lunge, 43)
	Ui.stroke(lunge, Color3.new(1, 1, 1), 2)
	local function watch(character)
		local function refresh()
			lunge.Visible = character:FindFirstChildOfClass("Tool") ~= nil
		end
		character.ChildAdded:Connect(refresh)
		character.ChildRemoved:Connect(refresh)
		refresh()
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
end

-- VIP / ADMIN chat tags -------------------------------------------------------------------------
TextChatService.OnIncomingMessage = function(message)
	local props = Instance.new("TextChatMessageProperties")
	local source = message.TextSource
	if source then
		local p = Players:GetPlayerByUserId(source.UserId)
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
	end
	return props
end

-- First-time hint ---------------------------------------------------------------------------------
task.delay(2, function()
	toast("Welcome to " .. Config.GameName .. "! Press PLAY to fight.", Ui.Colors.Gold)
end)
