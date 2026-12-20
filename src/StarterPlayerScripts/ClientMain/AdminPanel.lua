-- AdminPanel (ModuleScript under ClientMain)
-- Only shown to admins. The server checks every command again.

local Players = game:GetService("Players")

local Ui = require(script.Parent:WaitForChild("Ui"))

local AdminPanel = {}

local COMMANDS = {
	{ "Coins", "🪙 Give coins" },
	{ "AllSwords", "⚔️ All swords" },
	{ "Heal", "💚 Heal" },
	{ "Kill", "💀 Kill" },
	{ "God", "🛡️ God mode" },
	{ "Speed", "💨 Set speed" },
	{ "Bring", "🧲 Bring" },
	{ "Goto", "🚀 Go to" },
	{ "Lobby", "🏠 To lobby" },
	{ "Kick", "👢 Kick" },
	{ "Announce", "📢 Announce" },
	{ "EndRound", "🏁 End team round" },
}

function AdminPanel.build(gui, remotes)
	local frame, body = Ui.window(gui, "ADMIN", UDim2.new(0, 640, 0, 400))

	local left = Ui.make("Frame", { BackgroundColor3 = Ui.Colors.Panel2, Size = UDim2.new(0, 170, 1, 0), Parent = body })
	Ui.corner(left, 10)
	Ui.text(left, "PLAYERS", { Size = UDim2.new(1, -12, 0, 18), Position = UDim2.new(0, 6, 0, 6), TextColor3 = Ui.Colors.Dim })
	local list = Ui.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 6, 0, 28),
		Size = UDim2.new(1, -12, 1, -34),
		ScrollBarThickness = 4,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = left,
	})
	Ui.make("UIListLayout", { Padding = UDim.new(0, 4), Parent = list })

	local right = Ui.make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 180, 0, 0), Size = UDim2.new(1, -180, 1, 0), Parent = body })
	local function box(y, placeholder)
		local b = Ui.make("TextBox", {
			Size = UDim2.new(1, 0, 0, 36),
			Position = UDim2.new(0, 0, 0, y),
			BackgroundColor3 = Color3.fromRGB(14, 14, 20),
			PlaceholderText = placeholder,
			PlaceholderColor3 = Ui.Colors.Dim,
			Text = "",
			TextScaled = false,
			TextSize = 16,
			ClearTextOnFocus = false,
			Parent = right,
		})
		Ui.corner(b, 8)
		Ui.stroke(b)
		return b
	end
	local target = box(0, "Player name (empty = you)")
	local value = box(44, "Amount / speed / message")

	local grid = Ui.make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 92), Size = UDim2.new(1, 0, 1, -92), Parent = right })
	Ui.make("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0, 52), CellPadding = UDim2.new(0, 8, 0, 8), Parent = grid })
	for _, c in ipairs(COMMANDS) do
		Ui.button(grid, c[2], if c[1] == "Kick" or c[1] == "Kill" then Ui.Colors.Red else Ui.Colors.Panel2, {
			TextScaled = false,
			TextSize = 14,
			TextWrapped = true,
		}, function()
			remotes.Admin:FireServer(c[1], target.Text, value.Text)
		end)
	end

	local function rebuild()
		for _, ch in ipairs(list:GetChildren()) do
			if ch:IsA("TextButton") then
				ch:Destroy()
			end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			Ui.button(list, p.Name, Ui.Colors.Panel, { Size = UDim2.new(1, 0, 0, 28), TextScaled = false, TextSize = 14 }, function()
				target.Text = p.Name
			end)
		end
	end
	Players.PlayerAdded:Connect(rebuild)
	Players.PlayerRemoving:Connect(function()
		task.defer(rebuild)
	end)
	rebuild()
	return frame
end

return AdminPanel
