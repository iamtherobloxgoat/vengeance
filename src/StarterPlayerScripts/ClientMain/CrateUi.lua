-- CrateUi (ModuleScript under ClientMain)
-- Walk onto a crate's stage in the lobby and its card appears: the 5 swords inside with their
-- pictures and chances (Legendary and Godly show "???" until you own them), and two buttons:
-- Open 1 (coins, key E) and Open 3 (Robux, key Q). Opening shakes the screen and pops up your
-- sword(s); the card hides meanwhile and comes back after 2 seconds.
-- The crate button in the top bar opens the same card anywhere, with arrows to flip through crates.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Tex = require(game:GetService("ReplicatedStorage"):WaitForChild("FxTextures"))

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Icons = require(script.Parent:WaitForChild("Icons"))

local CrateUi = {}

local player = Players.LocalPlayer

local function commas(n)
	local s = tostring(n)
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function chance(r)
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

local function owned()
	local set = {}
	local ok, list = pcall(function()
		return HttpService:JSONDecode(player:GetAttribute("Inventory") or "[]")
	end)
	if ok then
		for _, it in ipairs(list) do
			set[it.s] = true
		end
	end
	return set
end

local CHUNKY = Enum.Font.LuckiestGuy
local ROUND = Enum.Font.FredokaOne
local OUTLINE = Color3.fromRGB(14, 14, 24)

-- chunky outlined text (the cartoon game look)
local function chunky(parent, text, props)
	local stroke = props.Stroke or 2.5
	local clean = {}
	for k, v in pairs(props) do
		if k ~= "Stroke" then
			clean[k] = v
		end
	end
	local t = Ui.text(parent, text, clean)
	t.Font = props.Font or CHUNKY
	t.TextStrokeTransparency = 1
	if stroke > 0 then
		Ui.make("UIStroke", { Color = OUTLINE, Thickness = stroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = t })
	end
	return t
end

-- big round button like the reference: coloured label above, darker key letter inside, price below
local function roundButton(parent, label, key, color, xOffset, onClick)
	local holder = Ui.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, xOffset, 0, 0), Size = UDim2.new(0, 104, 0, 124), Parent = parent })
	local b = Ui.button(holder, "", color, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.new(0, 76, 0, 76), ZIndex = 2 }, onClick)
	b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	Ui.make("UIStroke", { Color = Color3.fromRGB(24, 24, 32), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	chunky(b, key, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 42, 0, 42), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, TextColor3 = color:Lerp(Color3.new(0, 0, 0), 0.3), ZIndex = 5, Stroke = 2 })
	chunky(holder, label, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0, -10), TextColor3 = color, ZIndex = 6, Stroke = 2.5 })
	local price = chunky(holder, "", { Size = UDim2.new(1, 20, 0, 22), Position = UDim2.new(0, -10, 0, 100), TextColor3 = Color3.new(1, 1, 1), ZIndex = 6, Stroke = 2.5 })
	return holder, price
end

function CrateUi.build(gui, remotes, notify)
	local current = Config.Crates[1]
	local mode = nil -- nil, "near" or "browse"
	local busy = false
	local cardShown = true

	local root = Ui.make("Frame", { Name = "CrateStation", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 50, Parent = gui })

	-- comic-book crate menu: no box, just a tilted title, five sword cards and two chunky buttons ---
	local CARD_W, CARD_H = 520, 286
	local YELLOW = Color3.fromRGB(255, 212, 52)
	local card = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 84), Size = UDim2.new(0, CARD_W, 0, CARD_H), BackgroundTransparency = 1, Parent = root })
	-- shrink to fit short phone screens
	local fit = Ui.make("UIScale", { Scale = 1, Parent = card })
	local function refit()
		local cam = workspace.CurrentCamera
		if cam then
			local v = cam.ViewportSize
			fit.Scale = math.clamp(math.min((v.Y - 100) / CARD_H, (v.X - 16) / CARD_W), 0.5, 1.15)
		end
	end
	refit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
	end

	-- solid offset shadow behind any frame (the comic look)
	local function shadowed(parent, props, shadowOffset)
		local holder = Ui.make("Frame", { BackgroundTransparency = 1, Size = props.Size, Position = props.Position, AnchorPoint = props.AnchorPoint or Vector2.zero, Rotation = props.Rotation or 0, ZIndex = props.ZIndex or 1, Parent = parent })
		local sh = Ui.make("Frame", { Position = UDim2.new(0, shadowOffset or 5, 0, shadowOffset or 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = OUTLINE, ZIndex = holder.ZIndex, Parent = holder })
		local face = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = props.Color or Color3.new(1, 1, 1), ZIndex = holder.ZIndex + 1, Parent = holder })
		local r = props.Radius or 10
		Ui.corner(sh, r)
		Ui.corner(face, r)
		Ui.make("UIStroke", { Color = OUTLINE, Thickness = props.Stroke or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = face })
		return holder, face
	end

	-- title: the crate name, big and tilted, with a hard shadow
	local titleShadow = chunky(card, "", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 4, 0, 6), Size = UDim2.new(0, 400, 0, 46), Rotation = -3, TextColor3 = OUTLINE, Stroke = 4 })
	local browseName = chunky(card, "", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.new(0, 400, 0, 46), Rotation = -3, TextColor3 = Color3.new(1, 1, 1), ZIndex = 2, Stroke = 4 })

	-- browse controls (top bar crate button): big yellow arrows either side, X in the corner
	local browseBar = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = card })
	local function roundBtn(pos, text)
		local holder, face = shadowed(browseBar, { Size = UDim2.new(0, 40, 0, 40), Position = pos, Color = YELLOW, Radius = 20, ZIndex = 5 }, 4)
		local b = Ui.make("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 8, Parent = holder })
		if text then
			chunky(face, text, { Size = UDim2.fromScale(1, 1), TextColor3 = OUTLINE, ZIndex = 7, Stroke = 0 })
		end
		b.MouseButton1Down:Connect(function()
			face.Position = UDim2.new(0, 2, 0, 3)
		end)
		local function up()
			face.Position = UDim2.new()
		end
		b.MouseButton1Up:Connect(up)
		b.MouseLeave:Connect(up)
		return b, face
	end
	local prevB = roundBtn(UDim2.new(0, 0, 0, 112), "<")
	local nextB = roundBtn(UDim2.new(1, -44, 0, 112), ">")
	local closeB, closeFace = roundBtn(UDim2.new(1, -44, 0, 4))
	closeFace.BackgroundColor3 = Color3.fromRGB(240, 70, 70)
	Ui.cross(closeFace, 14, Color3.new(1, 1, 1))

	-- the five cards are placed by hand (tilted a little each, bobbing at their own pace)
	local grid = Ui.make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 44, 0, 58), Size = UDim2.new(0, 432, 0, 150), ZIndex = 2, Parent = card })
	local anim = {} -- { holder, base, phase, rays }

	-- chunky slanted buttons on a black base that squash when pressed
	local keyboard = UserInputService.KeyboardEnabled
	local function wideButton(label, key, color, textColor, x, tilt, onClick)
		local holder, face = shadowed(card, { Size = UDim2.new(0, 206, 0, 54), Position = UDim2.new(0, x, 0, 222), Rotation = tilt, Color = color, Radius = 12, Stroke = 3.5, ZIndex = 3 }, 6)
		local sc = Ui.make("UIScale", { Parent = face })
		local b = Ui.make("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 9, Parent = holder })
		b.Activated:Connect(onClick)
		b.MouseButton1Down:Connect(function()
			face.Position = UDim2.new(0, 3, 0, 4)
			sc.Scale = 0.97
		end)
		local function up()
			face.Position = UDim2.new()
			TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		b.MouseButton1Up:Connect(up)
		b.MouseLeave:Connect(up)
		local left = 12
		if keyboard then
			local k = Ui.make("Frame", { Position = UDim2.new(0, 9, 0.5, -14), Size = UDim2.new(0, 28, 0, 28), BackgroundColor3 = OUTLINE, ZIndex = 5, Parent = face })
			Ui.corner(k, 7)
			chunky(k, key, { Size = UDim2.fromScale(1, 1), TextColor3 = Color3.new(1, 1, 1), ZIndex = 6, Stroke = 0 })
			left = 44
		end
		chunky(face, label, { Position = UDim2.new(0, left, 0, 10), Size = UDim2.new(0, 90, 0, 32), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = textColor, ZIndex = 5, Stroke = if textColor == OUTLINE then 0 else 2.5 })
		local chip = Ui.make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0, 74, 0, 32), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 5, Parent = face })
		Ui.corner(chip, 8)
		Ui.make("UIStroke", { Color = OUTLINE, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = chip })
		local price = chunky(chip, "", { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.new(0, 4, 0, 4), TextColor3 = OUTLINE, ZIndex = 6, Stroke = 0 })
		return holder, price
	end
	local _, buy1Price = wideButton("OPEN 1", "E", YELLOW, OUTLINE, 44, -2, function()
		CrateUi.buy1()
	end)
	local _, buy3Price = wideButton("OPEN 3", "Q", Color3.fromRGB(56, 196, 92), Color3.new(1, 1, 1), CARD_W - 44 - 206, 2, function()
		CrateUi.buy3()
	end)

	-- bob the cards and spin the rays while the menu is open
	RunService.RenderStepped:Connect(function()
		if not root.Visible then
			return
		end
		local t = os.clock()
		for _, a in ipairs(anim) do
			if a.holder.Parent then
				a.holder.Position = a.base + UDim2.new(0, 0, 0, math.sin(t * 2.2 + a.phase) * 3)
				if a.rays then
					a.rays.Rotation = (t * 25 + a.phase * 40) % 360
				end
			end
		end
	end)

	function CrateUi.refreshToggle() end

	-- opening: the crate's name shakes in faster and faster pulses, then the sword card(s) appear --
	local hiding = false
	local NAVY = Color3.fromRGB(26, 32, 74)
	-- a 3D crate in the middle of the screen that shakes, hops and bursts open
	local crateView = Ui.make("ViewportFrame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.new(0, 340, 0, 340), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 150, 160), LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-0.6, -1, -0.4), ZIndex = 32, Visible = false, Parent = gui })
	local burst = Ui.make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(0, 10, 0, 10), BackgroundTransparency = 1, Image = Tex.get("glow"), ImageTransparency = 1, ZIndex = 31, Parent = gui })
	local overlay = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.new(0, 560, 0, 270), BackgroundTransparency = 1, Visible = false, ZIndex = 30, Parent = gui })
	local stage = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 31, Parent = overlay })
	Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 14), Parent = stage })
	local flashFrame = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 29, Visible = false, Parent = gui })

	local function lift(t, z)
		t.ZIndex = z
		for _, d in ipairs(t:GetDescendants()) do
			if d:IsA("GuiObject") then
				d.ZIndex = z + 1
			end
		end
	end

	-- render the card for the current crate ------------------------------------------------------
	local TILTS = { -3, 2, -2, 3, -1 }
	local function render()
		for _, c in ipairs(grid:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		table.clear(anim)
		local col = current.Color
		browseName.Text = string.upper(current.Name)
		titleShadow.Text = browseName.Text
		browseName.TextColor3 = col:Lerp(Color3.new(1, 1, 1), 0.15)
		local have = owned()
		for i, id in ipairs(current.Pool) do
			local def = Config.getSword(id)
			local rc = Config.Rarities[def.Rarity].Color
			local top = Config.Rarities[def.Rarity].Order >= 4 -- Legendary and up
			local hidden = (def.Rarity == "Godly" or def.Rarity == "Legendary") and not have[id]
			local base = UDim2.new(0, (i - 1) * 88, 0, 30)
			local holder, face = shadowed(grid, { Size = UDim2.new(0, 80, 0, 112), Position = base, Rotation = TILTS[i] or 0, Color = rc, Radius = 9, Stroke = 3, ZIndex = 2 }, 5)
			-- two-tone face: lighter top half, comic dots fading in at the bottom
			local light = Ui.make("Frame", { Position = UDim2.new(0, 3, 0, 3), Size = UDim2.new(1, -6, 0.42, 0), BackgroundColor3 = rc:Lerp(Color3.new(1, 1, 1), 0.28), BorderSizePixel = 0, ZIndex = 3, Parent = face })
			Ui.corner(light, 7)
			Ui.make("ImageLabel", { Position = UDim2.new(0, 3, 0.35, 0), Size = UDim2.new(1, -6, 0.65, -3), BackgroundTransparency = 1, Image = Tex.get("halftone"), ImageColor3 = rc:Lerp(Color3.new(0, 0, 0), 0.4), ImageTransparency = 0.1, ScaleType = Enum.ScaleType.Crop, ZIndex = 3, Parent = face })
			local rays = nil
			if top and not hidden then
				rays = Ui.make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 30), Size = UDim2.new(0, 150, 0, 150), BackgroundTransparency = 1, Image = Tex.get("rays"), ImageColor3 = Color3.new(1, 1, 1), ImageTransparency = 0.45, ZIndex = 1, Parent = holder })
			end
			-- the sword pokes out over the top of the card
			local tile = Icons.sword(holder, def, UDim2.new(0, 96, 0, 96), UDim2.new(0.5, -48, 0, -34), hidden)
			tile.BackgroundTransparency = 1
			tile.ZIndex = 4
			for _, c in ipairs(tile:GetChildren()) do
				if c:IsA("UIStroke") or (c:IsA("Frame") and not c:IsA("ViewportFrame")) then
					c:Destroy()
				elseif c:IsA("GuiObject") then
					c.ZIndex = 5
				end
			end
			if hidden then
				chunky(holder, "?", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 28), Size = UDim2.new(0, 40, 0, 40), TextColor3 = Color3.new(1, 1, 1), ZIndex = 6, Stroke = 3 })
			end
			-- rarity word and name tag
			chunky(face, string.upper(def.Rarity), { Position = UDim2.new(0, 4, 0, 62), Size = UDim2.new(1, -8, 0, 15), TextColor3 = Color3.new(1, 1, 1), ZIndex = 6, Stroke = 2 })
			local tag = Ui.make("Frame", { Position = UDim2.new(0, 5, 1, -29), Size = UDim2.new(1, -10, 0, 23), BackgroundColor3 = OUTLINE, ZIndex = 6, Parent = face })
			Ui.corner(tag, 6)
			chunky(tag, if hidden then "???" else def.Name, { Position = UDim2.new(0, 4, 0, 3), Size = UDim2.new(1, -8, 1, -6), Font = ROUND, TextColor3 = Color3.new(1, 1, 1), ZIndex = 7, Stroke = 0 })
			-- chance sticker in the corner
			local sticker = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.new(0, 46, 0, 22), Rotation = 12, BackgroundColor3 = YELLOW, ZIndex = 8, Parent = holder })
			Ui.corner(sticker, 6)
			Ui.make("UIStroke", { Color = OUTLINE, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = sticker })
			chunky(sticker, chance(def.Rarity), { Position = UDim2.new(0, 3, 0, 3), Size = UDim2.new(1, -6, 1, -6), TextColor3 = OUTLINE, ZIndex = 9, Stroke = 0 })
			table.insert(anim, { holder = holder, base = base, phase = i * 1.3, rays = rays })
		end
		buy1Price.Text = "$" .. commas(current.Price)
		buy3Price.Text = if current.ProductId ~= 0 then ("R$" .. current.Robux) else "SOON"
		browseBar.Visible = mode == "browse"
	end

	local function setMode(m, crate)
		mode = m
		if crate then
			current = crate
		end
		root.Visible = m ~= nil and not hiding
		if m then
			cardShown = true
			card.Visible = true
			CrateUi.refreshToggle()
			render()
		end
	end

	local function step(dir)
		for i, c in ipairs(Config.Crates) do
			if c == current then
				current = Config.Crates[(i - 1 + dir) % #Config.Crates + 1]
				break
			end
		end
		render()
	end
	prevB.Activated:Connect(function()
		step(-1)
	end)
	nextB.Activated:Connect(function()
		step(1)
	end)
	closeB.Activated:Connect(function()
		setMode(nil)
	end)

	-- opening ----------------------------------------------------------------------------------
	local function shakeScreen(power, dur)
		if player:GetAttribute("Set_Shake") == false then
			return
		end
		local cam = workspace.CurrentCamera
		local t0 = os.clock()
		local name = "CrateShake"
		pcall(function()
			RunService:UnbindFromRenderStep(name)
		end)
		RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
			local t = (os.clock() - t0) / dur
			if t >= 1 or not cam then
				RunService:UnbindFromRenderStep(name)
				return
			end
			local k = power * (1 - t)
			cam.CFrame = cam.CFrame * CFrame.Angles((math.random() - 0.5) * 0.04 * k, (math.random() - 0.5) * 0.04 * k, (math.random() - 0.5) * 0.03 * k)
		end)
	end

	-- one sword card, same look as the crate pop-up: navy, thick rarity border, sword, name, rarity tag
	local function resultCard(d, w)
		local rc = Config.Rarities[d.Rarity].Color
		local cardF = Ui.make("Frame", { BackgroundColor3 = NAVY, BackgroundTransparency = 0.15, Size = UDim2.new(0, w, 0, w + 74), ZIndex = 31, Parent = stage })
		Ui.corner(cardF, 18)
		Ui.make("UIStroke", { Color = rc, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = cardF })
		local t = Icons.sword(cardF, d, UDim2.new(1, -16, 0, w - 16), UDim2.new(0, 8, 0, 8))
		t.BackgroundTransparency = 1
		for _, c in ipairs(t:GetChildren()) do
			if c:IsA("UIStroke") or (c:IsA("Frame") and not c:IsA("ViewportFrame")) then
				c:Destroy()
			end
		end
		lift(t, 32)
		chunky(cardF, d.Name, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0, 8, 0, w - 4), ZIndex = 33, Stroke = 2 })
		local tag = Ui.make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, w + 30), Size = UDim2.new(0, 104, 0, 24), BackgroundColor3 = rc, Text = string.upper(d.Rarity), TextColor3 = Color3.new(1, 1, 1), Font = ROUND, TextScaled = true, ZIndex = 33, Parent = cardF })
		Ui.corner(tag, 12)
		Ui.make("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3), Parent = tag })
		Ui.make("UIStroke", { Color = Color3.fromRGB(10, 12, 30), Thickness = 1.5, Parent = tag })
		local sc = Ui.make("UIScale", { Scale = 0.85, Parent = cardF })
		TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		return cardF
	end

	local function reveal(crate, res)
		busy = true
		hiding = true
		root.Visible = false -- the crate pop-up goes away while it opens
		for _, c in ipairs(stage:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local best = Config.getSword(res.results[1].sword)
		for _, r in ipairs(res.results) do
			local d = Config.getSword(r.sword)
			if Config.Rarities[d.Rarity].Order > Config.Rarities[best.Rarity].Order then
				best = d
			end
		end
		local order = Config.Rarities[best.Rarity].Order
		local rc = Config.Rarities[best.Rarity].Color

		local okAnim, animErr = pcall(function()
			-- build-up: the crate wobbles and hops, harder and faster, then the lid blows off
			crateView:ClearAllChildren()
			local crateCam = Instance.new("Camera")
			crateCam.FieldOfView = 34
			crateCam.CFrame = CFrame.lookAt(Vector3.new(7.5, 6.5, 12), Vector3.new(0, 0.6, 0))
			crateCam.Parent = crateView
			crateView.CurrentCamera = crateCam
			local wood = crate.Color:Lerp(Color3.fromRGB(40, 30, 25), 0.35)
			local trim = Color3.fromRGB(46, 44, 52)
			local partsInCrate = {}
			local function piece(size, cf, color, mat, name)
				local p = Instance.new("Part")
				p.Name = name or "Piece"
				p.Anchored = true
				p.Size = size
				p.Color = color
				p.Material = mat or Enum.Material.SmoothPlastic
				p.TopSurface = Enum.SurfaceType.Smooth
				p.BottomSurface = Enum.SurfaceType.Smooth
				p.Parent = crateView
				table.insert(partsInCrate, { p = p, o = cf })
				return p
			end
			-- body with darker edge bands and a gold lock
			piece(Vector3.new(4, 2.6, 4), CFrame.new(0, 0, 0), wood, Enum.Material.WoodPlanks)
			for _, x in ipairs({ -1.95, 1.95 }) do
				for _, z in ipairs({ -1.95, 1.95 }) do
					piece(Vector3.new(0.3, 2.7, 0.3), CFrame.new(x, 0, z), trim, Enum.Material.Metal)
				end
			end
			piece(Vector3.new(4.12, 0.3, 4.12), CFrame.new(0, -1.2, 0), trim, Enum.Material.Metal)
			piece(Vector3.new(4.12, 0.22, 4.12), CFrame.new(0, 0.2, 0), crate.Color, Enum.Material.SmoothPlastic)
			piece(Vector3.new(0.7, 0.8, 0.2), CFrame.new(0, 0.85, 2.08), Color3.fromRGB(255, 200, 70), Enum.Material.Metal)
			-- lid (moves on its own at the end)
			local lid = {}
			local function lidPiece(size, cf, color, mat)
				local p = piece(size, cf, color, mat, "Lid")
				table.insert(lid, partsInCrate[#partsInCrate])
				return p
			end
			lidPiece(Vector3.new(4.3, 0.7, 4.3), CFrame.new(0, 1.65, 0), wood, Enum.Material.WoodPlanks)
			lidPiece(Vector3.new(4.4, 0.24, 4.4), CFrame.new(0, 1.35, 0), trim, Enum.Material.Metal)
			lidPiece(Vector3.new(4.4, 0.18, 0.6), CFrame.new(0, 2.05, 0), crate.Color, Enum.Material.SmoothPlastic)
			lidPiece(Vector3.new(0.6, 0.18, 4.4), CFrame.new(0, 2.05, 0), crate.Color, Enum.Material.SmoothPlastic)
			local lidOffset = CFrame.new()
			local function pose(rootCf)
				for _, e in ipairs(partsInCrate) do
					local isLid = table.find(lid, e) ~= nil
					e.p.CFrame = if isLid then rootCf * lidOffset * e.o else rootCf * e.o
				end
			end
			pose(CFrame.new())
			crateView.Visible = true
			local crateScale = Ui.make("UIScale", { Scale = 0.6, Parent = crateView })
			TweenService:Create(crateScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()

			local pulses = { 0.35, 0.85, 1.25, 1.57, 1.82, 2.02, 2.17, 2.28 }
			local t0 = os.clock()
			local hop = 0 -- current hop strength, decays every frame
			local hopDir = 1
			local nextPulse = 1
			local runName = "CrateWobble"
			local done = false
			RunService:BindToRenderStep(runName, Enum.RenderPriority.Last.Value, function(dt)
				local t = os.clock() - t0
				if nextPulse <= #pulses and t >= pulses[nextPulse] then
					local k = nextPulse / #pulses
					hop = 0.35 + k * 0.9
					hopDir = -hopDir
					shakeScreen(0.25 + k * 0.9, 0.16)
					nextPulse += 1
				end
				hop = math.max(0, hop - dt * 4.5)
				local grow = math.min(t / 2.3, 1)
				local jitter = grow * grow * 0.06
				local tilt = hopDir * hop * 0.35 + (math.random() - 0.5) * jitter
				local y = math.sin(math.min(hop, 1) * math.pi * 0.5) * hop * 0.9
				lidOffset = CFrame.new(0, hop * 0.18, 0)
				pose(CFrame.new((math.random() - 0.5) * jitter * 4, y, 0) * CFrame.Angles(0, math.sin(t * 2) * 0.12, tilt))
				if done then
					RunService:UnbindFromRenderStep(runName)
				end
			end)
			task.wait(2.42)
			done = true
			task.wait()
			-- the lid blows off and light bursts out
			burst.ImageColor3 = rc
			burst.Size = UDim2.new(0, 40, 0, 40)
			burst.ImageTransparency = 0
			TweenService:Create(burst, TweenInfo.new(0.55, Enum.EasingStyle.Quad), { Size = UDim2.new(0, 900, 0, 900), ImageTransparency = 1 }):Play()
			local lidStart = os.clock()
			RunService:BindToRenderStep(runName, Enum.RenderPriority.Last.Value, function()
				local t = os.clock() - lidStart
				lidOffset = CFrame.new(t * 4, t * 26 - t * t * 30, t * 2) * CFrame.Angles(t * 7, t * 3, t * 9)
				pose(CFrame.new())
				if t > 0.5 then
					RunService:UnbindFromRenderStep(runName)
				end
			end)
			TweenService:Create(crateScale, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.01 }):Play()
			task.delay(0.36, function()
				crateView.Visible = false
				crateScale:Destroy()
			end)
			task.wait(0.12)
		end)
		if not okAnim then
			warn("Crate animation failed: " .. tostring(animErr))
			pcall(function()
				RunService:UnbindFromRenderStep("CrateWobble")
			end)
			crateView.Visible = false
		end

		-- the hit: flash in the rarity colour and a big shake, then the card(s)
		shakeScreen(1.2 + order * 0.35, 0.5 + order * 0.08)
		flashFrame.BackgroundColor3 = rc:Lerp(Color3.new(1, 1, 1), 0.35)
		flashFrame.BackgroundTransparency = if order >= 4 then 0.1 else 0.4
		flashFrame.Visible = true
		TweenService:Create(flashFrame, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
		overlay.Visible = true
		local w = if #res.results == 1 then 190 else 150
		for _, r in ipairs(res.results) do
			resultCard(Config.getSword(r.sword), w)
			if #res.results > 1 then
				task.wait(0.18)
			end
		end
		-- auto-claim after 2 seconds, then the crate pop-up comes back
		task.wait(2)
		overlay.Visible = false
		flashFrame.Visible = false
		hiding = false
		root.Visible = mode ~= nil
		if mode then
			render()
		end
		busy = false
	end

	function CrateUi.buy1()
		if busy or not mode then
			return
		end
		busy = true
		local crate = current
		local ok, res = pcall(function()
			return remotes.OpenCrate:InvokeServer(crate.Id)
		end)
		busy = false
		if not ok or not res or not res.ok then
			notify(res and res.msg or "Couldn't open the crate", Ui.Colors.Red)
			return
		end
		reveal(crate, res)
	end

	function CrateUi.buy3()
		if busy or not mode then
			return
		end
		if current.ProductId ~= 0 then
			MarketplaceService:PromptProductPurchase(player, current.ProductId)
		else
			notify("BUY 3 with Robux is coming soon", Ui.Colors.Dim)
		end
	end

	function CrateUi.browse()
		if mode == "browse" then
			setMode(nil)
		else
			setMode("browse", current)
		end
	end

	-- BUY 3 bought with Robux: the server sends the 3 swords
	remotes.CrateResult.OnClientEvent:Connect(function(crateId, results)
		local crate = Config.getCrate(crateId)
		if crate then
			task.spawn(reveal, crate, { ok = true, results = results })
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not root.Visible then
			return
		end
		if input.KeyCode == Enum.KeyCode.Q then
			CrateUi.buy3()
		elseif input.KeyCode == Enum.KeyCode.E then
			CrateUi.buy1()
		end
	end)

	player.AttributeChanged:Connect(function(name)
		if root.Visible and (name == "Inventory" or name == "Pass_Lucky") then
			render()
		end
	end)

	-- show the card while standing on a crate's stage
	task.spawn(function()
		while true do
			task.wait(0.15)
			if mode ~= "browse" then
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local found = nil
				if hrp then
					for _, s in ipairs(CollectionService:GetTagged("CrateStation")) do
						local off = hrp.Position - s.Position
						if Vector2.new(off.X, off.Z).Magnitude < 8.5 and math.abs(off.Y) < 7 then
							found = Config.getCrate(s:GetAttribute("CrateId"))
							break
						end
					end
				end
				if found and (mode ~= "near" or found ~= current) then
					setMode("near", found)
				elseif not found and mode == "near" then
					setMode(nil)
				end
			end
		end
	end)

	return root
end

return CrateUi
