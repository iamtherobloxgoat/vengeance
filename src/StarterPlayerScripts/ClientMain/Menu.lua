-- Menu (ModuleScript under ClientMain)
-- The PLAY window: pick Duels, Free For All or Teams.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(script.Parent:WaitForChild("Ui"))

local Menu = {}

local player = Players.LocalPlayer

local MODES = {
	{ Id = "Duel", Title = "DUELS", Icon = "⚔️", Color = Ui.Colors.Purple, Desc = "1v1 against one opponent. Best of 3 rounds. Win for 40 coins." },
	{ Id = "FFA", Title = "FREE FOR ALL", Icon = "🔥", Color = Ui.Colors.Orange, Desc = "Everyone vs everyone. Kill streaks pay bonus coins." },
	{ Id = "Team", Title = "TEAMS", Icon = "🛡️", Color = Ui.Colors.Blue, Desc = "Red vs Blue. First team to 25 kills wins the round." },
}

function Menu.build(gui, remotes)
	local frame, body = Ui.window(gui, "CHOOSE A MODE", UDim2.new(0, 640, 0, 330))
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 12),
		Parent = body,
	})
	local counts = {}
	local buttons = {}
	for _, m in ipairs(MODES) do
		local card = Ui.make("Frame", {
			Size = UDim2.new(1 / 3, -8, 1, 0),
			BackgroundColor3 = Ui.Colors.Panel2,
			Parent = body,
		})
		Ui.corner(card, 12)
		Ui.stroke(card, m.Color, 2)
		Ui.text(card, m.Icon, { Size = UDim2.new(1, 0, 0, 50), Position = UDim2.new(0, 0, 0, 8) })
		Ui.text(card, m.Title, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0, 8, 0, 60), Font = Enum.Font.GothamBlack, TextColor3 = m.Color })
		Ui.text(card, m.Desc, {
			Size = UDim2.new(1, -20, 0, 74),
			Position = UDim2.new(0, 10, 0, 90),
			TextScaled = false,
			TextSize = 14,
			TextWrapped = true,
			Font = Enum.Font.Gotham,
			TextColor3 = Ui.Colors.Dim,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		counts[m.Id] = Ui.text(card, "", { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 8, 1, -78), TextColor3 = Ui.Colors.Dim, Font = Enum.Font.Gotham })
		buttons[m.Id] = Ui.button(card, "PLAY", m.Color, {
			Size = UDim2.new(1, -20, 0, 44),
			Position = UDim2.new(0, 10, 1, -54),
			Font = Enum.Font.GothamBlack,
		}, function()
			remotes.ChooseMode:FireServer(m.Id)
			if m.Id ~= "Duel" or not player:GetAttribute("Queued") then
				Ui.close(frame)
			end
		end)
	end

	local function refresh()
		local n = { Duel = 0, FFA = 0, Team = 0 }
		for _, p in ipairs(Players:GetPlayers()) do
			local z = p:GetAttribute("Zone")
			if n[z] then
				n[z] += 1
			end
		end
		local state = ReplicatedStorage:FindFirstChild("GameState")
		local q = state and state:GetAttribute("QueueCount") or 0
		counts.Duel.Text = n.Duel .. " dueling · " .. q .. " in queue"
		counts.FFA.Text = n.FFA .. " fighting"
		counts.Team.Text = n.Team .. " fighting"
		local zone = player:GetAttribute("Zone")
		buttons.Duel.Text = if player:GetAttribute("Queued") then "LEAVE QUEUE" elseif zone == "Duel" then "IN A DUEL" else "FIND DUEL"
		buttons.FFA.Text = if zone == "FFA" then "YOU'RE HERE" else "PLAY"
		buttons.Team.Text = if zone == "Team" then "YOU'RE HERE" else "PLAY"
	end
	task.spawn(function()
		while true do
			if frame.Visible then
				refresh()
			end
			task.wait(0.5)
		end
	end)
	frame:GetPropertyChangedSignal("Visible"):Connect(refresh)
	return frame
end

return Menu
