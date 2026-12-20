-- VotePanel (ModuleScript under ClientMain)
-- Pops up while the server is voting: pick a game mode and one of three maps.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local VotePanel = {}

local MODE_ICON = { FTF = "🌪️", Teams = "🛡️", FFA = "⚔️", Duos = "👥" }
local MAP_ICON = { Beach = "🏖️", Castle = "🏰", Volcano = "🌋", ["Snowy Peaks"] = "❄️", ["Neon City"] = "🌃", ["Jungle Temple"] = "🗿" }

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
	Ui.corner(panel, 16)
	Ui.stroke(panel, Ui.Colors.Gold, 2)
	Ui.text(panel, "VOTE FOR A MODE", { Size = UDim2.new(1, -20, 0, 18), Position = UDim2.new(0, 10, 0, 6), Font = Enum.Font.GothamBlack, TextColor3 = Ui.Colors.Gold })
	local modeRow = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 88), Position = UDim2.new(0, 10, 0, 28), Parent = panel })
	Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = modeRow })
	Ui.text(panel, "VOTE FOR A MAP", { Size = UDim2.new(1, -20, 0, 16), Position = UDim2.new(0, 10, 0, 122), Font = Enum.Font.GothamBlack, TextColor3 = Ui.Colors.Gold })
	local mapRow = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 56), Position = UDim2.new(0, 10, 0, 144), Parent = panel })
	Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = mapRow })

	local myVote = { Mode = nil, Map = nil }
	local cards = { Mode = {}, Map = {} }
	local optionsKey = ""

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
				end
			end)
			Ui.text(b, MODE_ICON[o.Id] or "⚔️", { Size = UDim2.new(1, 0, 0, 28), Position = UDim2.new(0, 0, 0, 4) })
			Ui.text(b, def.Name, { Size = UDim2.new(1, -8, 0, 18), Position = UDim2.new(0, 4, 0, 34), Font = Enum.Font.GothamBlack, TextColor3 = def.Color })
			local sub = Ui.text(b, if o.Enabled then "0 votes" else ("Needs " .. def.MinPlayers .. " players"), { Size = UDim2.new(1, -8, 0, 13), Position = UDim2.new(0, 4, 0, 56), TextColor3 = Ui.Colors.Dim, Font = Enum.Font.Gotham })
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
			end)
			Ui.text(b, (MAP_ICON[name] or "🗺️") .. " " .. name, { Size = UDim2.new(1, -10, 0, 22), Position = UDim2.new(0, 5, 0, 6), Font = Enum.Font.GothamBlack })
			local sub = Ui.text(b, "0 votes", { Size = UDim2.new(1, -10, 0, 13), Position = UDim2.new(0, 5, 0, 32), TextColor3 = Ui.Colors.Dim, Font = Enum.Font.Gotham })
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
				card.button.BackgroundColor3 = if mine then Color3.fromRGB(60, 55, 30) else Ui.Colors.Panel2
				if kind == "Map" then
					card.stroke.Color = if mine then Ui.Colors.Gold else Ui.Colors.Stroke
				end
			end
		end
	end

	local function update()
		local voting = GameState:GetAttribute("Phase") == "Voting"
		panel.Visible = voting
		if voting then
			rebuild()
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
