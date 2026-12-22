-- FxTextures (ModuleScript in ReplicatedStorage)
-- Particle textures for kill effects and sword auras. The custom ones (store/fx, drawn by
-- tools/fxgen.py) are uploaded by the publish workflow and turned into image IDs by the server
-- (ReplicatedStorage.FxTextures attributes). Until they're ready, Roblox's built-in ones are used.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local P = "rbxasset://textures/particles/"
local FALLBACK = {
	glow = P .. "forcefield_glow_main.dds",
	orb = P .. "forcefield_glow_main.dds",
	shock = P .. "explosion01_shockwave_main.dds",
	ringthin = P .. "explosion01_shockwave_main.dds",
	star = P .. "sparkles_main.dds",
	spark4 = P .. "sparkles_main.dds",
	flare = P .. "sparkles_main.dds",
	slash = P .. "sparkles_main.dds",
	shard = P .. "fire_sparks_main.dds",
	streak = P .. "fire_sparks_main.dds",
	petal = P .. "sparkles_main.dds",
	leaf = P .. "sparkles_main.dds",
	snowflake = P .. "sparkles_main.dds",
	bolt = P .. "fire_sparks_main.dds",
	flame = P .. "fire_main.dds",
	smoke = P .. "smoke_main.dds",
	bubble = P .. "forcefield_glow_main.dds",
	rune = P .. "forcefield_vortex_main.dds",
	vortex = P .. "forcefield_vortex_main.dds",
	butterfly = P .. "sparkles_main.dds",
	crescent = P .. "sparkles_main.dds",
	halftone = "", -- UI only: nothing until the custom one is uploaded
	rays = "",
	sigil = P .. "forcefield_vortex_main.dds",
	fire = P .. "fire_main.dds",
	embers = P .. "fire_sparks_main.dds",
	boom = P .. "explosion01_core_main.dds",
	boomsmoke = P .. "explosion01_smoke_main.dds",
	implode = P .. "explosion01_implosion_main.dds",
}

local Tex = {}

function Tex.get(name)
	local f = ReplicatedStorage:FindFirstChild("FxTextures")
	local v = f and f:GetAttribute(name)
	if type(v) == "string" and v ~= "" then
		return v
	end
	return FALLBACK[name] or FALLBACK.glow
end

-- true once the custom textures exist (some effects look different with the built-in ones)
function Tex.custom(name)
	local f = ReplicatedStorage:FindFirstChild("FxTextures")
	return f ~= nil and f:GetAttribute(name) ~= nil
end

return Tex
