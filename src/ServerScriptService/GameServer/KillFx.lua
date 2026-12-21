-- KillFx (ModuleScript under GameServer)
-- Tells every player to play the killer's sword effect on the victim. The effects themselves run
-- on each player's device (StarterPlayerScripts/ClientMain/KillFx) so they're smooth.
-- Each sword has def.Kill = { body, extra, extra... } (see the client module for the list).

local KillFx = {}

local R

function KillFx.init(remotes)
	R = remotes
end

function KillFx.play(def, character, killer)
	local root = character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso"))
	if not root or not R then
		return
	end
	R.KillFx:FireAllClients(def.Id, character, root.Position, killer and killer.UserId or 0)
end

return KillFx
