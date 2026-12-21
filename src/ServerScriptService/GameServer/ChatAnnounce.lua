-- ChatAnnounce (ModuleScript under GameServer)
-- Puts a system message in everyone's chat: donations, Robux purchases and Godly unboxes.

local ChatAnnounce = {}

local remote

function ChatAnnounce.init(R)
	remote = R.ChatAnnounce
end

local function hex(c)
	return string.format("#%02x%02x%02x", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end

-- text can use the player's name etc.; color tints the whole line
function ChatAnnounce.say(text, color)
	if remote then
		remote:FireAllClients(text, hex(color or Color3.fromRGB(255, 255, 255)))
	end
end

function ChatAnnounce.commas(n)
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

return ChatAnnounce
