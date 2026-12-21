-- VotePanel (ModuleScript under ClientMain)
-- Pops up while the server is voting: pick a game mode and one of three maps.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local VotePanel = {}


function VotePanel.build(gui, remotes, GameState)
	local panel = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.56, 0),
		Size = UDim2.new(0, 560, 0, 214),
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = 0.08,
		Visible = false,
		Parent = gui,
	})
	Ui.corner(panel, 12)
	Ui.stroke(panel, Ui.Colors.Stroke, 1.5)
	Ui.text(panel, "VOTE MODE", { Size = UDim2.new(1, -20, 0, 16), Position = UDim2.new(0, 10, 0, 8), Font = Enum.Font.BuilderSansExtraBold, TextColor3 = Ui.Colors.Dim })
	local modeRow = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 88), Position = UDim2.new(0, 10, 0, 28), Parent = panel })
	Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = modeRow })
	Ui.text(panel, "VOTE MAP", { Size = UDim2.new(1, -20, 0, 14), Position = UDim2.new(0, 10, 0, 123), Font = Enum.Font.BuilderSansExtraBold, TextColor3 = Ui.Colors.Dim })
	local mapRow = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 56), Position = UDim2.new(0, 10, 0, 144), Parent = panel })
	Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = mapRow })

	local myVote = { Mode = nil, Map = nil }
	local cards = { Mode = {}, Map = {} }
	local optionsKey = ""
	local dismissed = false -- once you've voted for both, the panel gets out of the way

	-- small pill to bring the panel back and change your vote
	local reopen = Ui.button(gui, "VOTED  ·  CHANGE", Ui.Colors.Panel, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110), Size = UDim2.new(0, 170, 0, 34), TextScaled = false, TextSize = 14, Font = Enum.Font.BuilderSansExtraBold, TextColor3 = Ui.Colors.Green, BackgroundTransparency = 0.12, Visible = false })
	Ui.stroke(reopen, Ui.Colors.Green, 1.2)
	local update
	local function voted()
		if myVote.Mode and myVote.Map then
			task.delay(0.35, function()
				if myVote.Mode and myVote.Map then
					dismissed = true
					update()
				end
			end)
		end
	end
	reopen.Activated:Connect(function()
		dismissed = false
		update()
	end)

	local function rebuild()
		local ok, opts = pcall(function()
			return HttpService:JSONDecode(GameState:GetAttribute("VoteOptions") or "{}")
		end)
		if not ok or not opts.Modes then
			return
		end
		local key = GameState:GetAttribute("VoteOptions")
		if key == optionsKey then
			return
		end
		optionsKey = key
		myVote = { Mode = nil, Map = nil }
		dismissed = false
		for _, row in ipairs({ modeRow, mapRow }) do
			for _, c in ipairs(row:GetChildren()) do
				if c:IsA("GuiObject") then
					c:Destroy()
				end
			end
		end
		cards = { Mode = {}, Map = {} }
		for _, o in ipairs(opts.Modes) do
			local def
			for _, m in ipairs(Config.Modes) do
				if m.Id == o.Id then
					def = m
				end
			end
			local b = Ui.button(modeRow, "", Ui.Colors.Panel2, { Size = UDim2.new(0.25, -6, 1, 0), AutoButtonColor = false }, function()
				if o.Enabled then
					myVote.Mode = o.Id
					remotes.Vote:FireServer("Mode", o.Id)
					voted()
				end
			end)
			local accent = Ui.make("Frame", { Size = UDim2.new(1, -24, 0, 4), Position = UDim2.new(0, 12, 0, 12), BackgroundColor3 = def.Color, Parent = b })
			Ui.corner(accent, 2)
			Ui.text(b, string.upper(def.Name), { Size = UDim2.new(1, -12, 0, 18), Position = UDim2.new(0, 6, 0, 28), Font = Enum.Font.BuilderSansExtraBold, TextColor3 = Ui.Colors.Text })
			local sub = Ui.text(b, if o.Enabled then "0 votes" else ("Needs " .. def.MinPlayers .. " players"), { Size = UDim2.new(1, -8, 0, 13), Position = UDim2.new(0, 4, 0, 56), TextColor3 = Ui.Colors.Dim, Font = Enum.Font.BuilderSansMedium })
			local stroke = Ui.stroke(b, def.Color, 1.5)
			if not o.Enabled then
				b.BackgroundTransparency = 0.6
			end
			cards.Mode[o.Id] = { button = b, sub = sub, stroke = stroke, enabled = o.Enabled }
		end
		for _, name in ipairs(opts.Maps) do
			local b = Ui.button(mapRow, "", Ui.Colors.Panel2, { Size = UDim2.new(1 / 3, -6, 1, 0) }, function()
				myVote.Map = name
				remotes.Vote:FireServer("Map", name)
				voted()
			end)
			Ui.text(b, string.upper(name), { Size = UDim2.new(1, -10, 0, 22), Position = UDim2.new(0, 5, 0, 6), Font = Enum.Font.BuilderSansExtraBold })
			local sub = Ui.text(b, "0 votes", { Size = UDim2.new(1, -10, 0, 13), Position = UDim2.new(0, 5, 0, 32), TextColor3 = Ui.Colors.Dim, Font = Enum.Font.BuilderSansMedium })
			local stroke = Ui.stroke(b, Ui.Colors.Stroke, 1.5)
			cards.Map[name] = { button = b, sub = sub, stroke = stroke, enabled = true }
		end
	end

	local function counts()
		local ok, c = pcall(function()
			return HttpService:JSONDecode(GameState:GetAttribute("VoteCounts") or "{}")
		end)
		if not ok then
			return
		end
		for kind, list in pairs(cards) do
			local src = (kind == "Mode" and c.Modes) or c.Maps or {}
			for id, card in pairs(list) do
				local n = src[id] or 0
				if card.enabled then
					card.sub.Text = n .. (if n == 1 then " vote" else " votes")
				end
				local mine = myVote[kind] == id
				card.stroke.Thickness = if mine then 3 else 1.5
				card.button.BackgroundColor3 = if mine then Ui.Colors.Panel3 else Ui.Colors.Panel2
				if kind == "Map" then
					card.stroke.Color = if mine then Ui.Colors.Text else Ui.Colors.Stroke
				end
			end
		end
	end

	function update()
		local voting = GameState:GetAttribute("Phase") == "Voting"
		if voting then
			rebuild()
		end
		panel.Visible = voting and not dismissed
		reopen.Visible = voting and dismissed
		if voting then
			counts()
		else
			optionsKey = ""
		end
	end
	GameState.AttributeChanged:Connect(update)
	update()
	local _ = Players
	return panel
end

return VotePanel
