-- PlayerList (ModuleScript under ClientMain)
-- Top-right list of everyone in the server with kills and wins.
-- Tap a name to see their stats and inventory, and to send them a trade.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Icons = require(script.Parent:WaitForChild("Icons"))

local PlayerList = {}

local me = Players.LocalPlayer

local function fmtTime(s)
	s = s or 0
	local h = s // 3600
	local m = (s % 3600) // 60
	return if h > 0 then string.format("%dh %dm", h, m) else string.format("%dm", m)
end

function PlayerList.build(gui, remotes)
	-- the list --------------------------------------------------------------------------
	local box = Ui.make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 62),
		Size = UDim2.new(0, 230, 0, 30),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = 0.2,
		Parent = gui,
	})
	Ui.corner(box, 12)
	Ui.make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })
	Ui.pad(box, 6)
	local header = Ui.button(box, "", Ui.Colors.Panel2, { Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 0 })
	local headerText = Ui.text(header, "", { Size = UDim2.new(1, -10, 1, -4), Position = UDim2.new(0, 5, 0, 2), Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, RichText = true })
	local open = true
	local rows = {}

	-- profile window ---------------------------------------------------------------------
	local frame, body = Ui.window(gui, "PLAYER", UDim2.new(0, 640, 0, 400))
	local function showProfile(target)
		for _, c in ipairs(body:GetChildren()) do
			c:Destroy()
		end
		Ui.open(frame)
		Ui.text(body, "Loading...", { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0.4, 0), TextColor3 = Ui.Colors.Dim })
		local ok, prof = pcall(function()
			return remotes.GetProfile:InvokeServer(target)
		end)
		for _, c in ipairs(body:GetChildren()) do
			c:Destroy()
		end
		if not ok or not prof then
			Ui.text(body, "Couldn't load this player", { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0.4, 0), TextColor3 = Ui.Colors.Dim })
			return
		end
		local left = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, Size = UDim2.new(0, 190, 1, 0), Parent = body })
		Ui.corner(left, 12)
		local ok2, thumb = pcall(function()
			return Players:GetUserThumbnailAsync(target.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		local img = Ui.make("ImageLabel", { Size = UDim2.new(0, 90, 0, 90), Position = UDim2.new(0.5, -45, 0, 10), BackgroundColor3 = Ui.Colors.Panel, Image = if ok2 then thumb else "", Parent = left })
		Ui.corner(img, 45)
		Ui.text(left, prof.Name, { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.new(0, 8, 0, 106), Font = Enum.Font.GothamBlack })
		local stats = { { "Kills", prof.Kills, Color3.fromRGB(255, 90, 90) }, { "Wins", prof.Wins, Color3.fromRGB(255, 210, 60) }, { "Time", fmtTime(prof.Time), Color3.fromRGB(90, 150, 255) }, { "Swords", #prof.Items, Ui.Colors.Text } }
		for i, s in ipairs(stats) do
			Ui.text(left, s[1], { Size = UDim2.new(0.5, -10, 0, 18), Position = UDim2.new(0, 10, 0, 134 + i * 24), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.Colors.Dim, Font = Enum.Font.Gotham })
			Ui.text(left, tostring(s[2]), { Size = UDim2.new(0.5, -10, 0, 18), Position = UDim2.new(0.5, 0, 0, 134 + i * 24), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = s[3] })
		end
		if target ~= me then
			Ui.button(left, "TRADE", Ui.Colors.Green, { Size = UDim2.new(1, -20, 0, 40), Position = UDim2.new(0, 10, 1, -50), Font = Enum.Font.GothamBlack }, function()
				remotes.TradeRequest:FireServer(target)
				Ui.close(frame)
			end)
		end
		Ui.text(body, "INVENTORY", { Size = UDim2.new(0, 200, 0, 18), Position = UDim2.new(0, 200, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextColor3 = Ui.Colors.Gold })
		local grid = Ui.make("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.new(0, 200, 0, 24), Size = UDim2.new(1, -200, 1, -24), ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = body })
		Ui.make("UIGridLayout", { CellSize = UDim2.new(0, 92, 0, 104), CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
		for i, item in ipairs(Icons.sortItems(prof.Items)) do
			local card = Icons.card(grid, Config.getSword(item.s), item.x, i)
			if item.u == prof.Equipped then
				Ui.stroke(card, Ui.Colors.Green, 2.5)
			end
		end
	end
	PlayerList.showProfile = showProfile

	-- rows ----------------------------------------------------------------------------------
	local function makeRow(p)
		local row = Ui.button(box, "", Ui.Colors.Panel2, { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 0.4 }, function()
			showProfile(p)
		end)
		local name = Ui.text(row, p.Name, { Size = UDim2.new(1, -90, 1, -6), Position = UDim2.new(0, 6, 0, 3), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBold })
		local stat = Ui.text(row, "", { Size = UDim2.new(0, 84, 1, -6), Position = UDim2.new(1, -88, 0, 3), TextXAlignment = Enum.TextXAlignment.Right, RichText = true, Font = Enum.Font.GothamBold })
		rows[p] = { row = row, name = name, stat = stat }
	end

	local function refresh()
		local list = Players:GetPlayers()
		table.sort(list, function(a, b)
			return (a:GetAttribute("Wins") or 0) > (b:GetAttribute("Wins") or 0)
		end)
		headerText.Text = (if open then "▼ " else "▶ ") .. "PLAYERS <font color=\"#9999bb\">(" .. #list .. ")</font>   <font color=\"#ff6666\">K</font>  <font color=\"#ffd23c\">W</font>"
		for i, p in ipairs(list) do
			if not rows[p] then
				makeRow(p)
			end
			local r = rows[p]
			r.row.LayoutOrder = i
			r.row.Visible = open
			r.stat.Text = string.format('<font color="#ff6666">%d</font>   <font color="#ffd23c">%d</font>', p:GetAttribute("Kills") or 0, p:GetAttribute("Wins") or 0)
			local alive = p:GetAttribute("Alive")
			r.name.TextColor3 = if p == me then Ui.Colors.Gold elseif alive then Color3.fromRGB(140, 255, 140) else Ui.Colors.Text
			r.name.Text = (if alive then "⚔ " else "") .. p.Name
		end
	end

	header.Activated:Connect(function()
		open = not open
		refresh()
	end)
	Players.PlayerRemoving:Connect(function(p)
		if rows[p] then
			rows[p].row:Destroy()
			rows[p] = nil
		end
		task.defer(refresh)
	end)
	task.spawn(function()
		while true do
			refresh()
			task.wait(1)
		end
	end)
	return box
end

return PlayerList
