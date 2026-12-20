-- SwordConfig (ModuleScript in ReplicatedStorage)
-- Every number and name that shapes the game lives here. Tweak freely.

local Config = {}

Config.GameName = "BLADE CLASH"

-- Player ------------------------------------------------------------------
Config.PlayerHealth = 100
Config.WalkSpeed = 16
Config.RespawnTime = 3
Config.SpawnShield = 2 -- seconds of ForceField after spawning in an arena

-- Classic sword combat ------------------------------------------------------
-- Click = slash. Click twice fast (or tap LUNGE on mobile) = lunge.
Config.Combat = {
	LungeWindow = 0.25, -- second click within this many seconds = lunge
	SlashTime = 0.3, -- how long a slash can hit
	LungeTime = 0.55, -- how long a lunge can hit
	LungeCooldown = 1.0,
	LungeHop = 14, -- small hop forward when lunging (classic feel)
}

-- Coins ---------------------------------------------------------------------
Config.Coins = {
	Start = 50,
	Kill = 10,
	Streak = { [3] = 15, [5] = 30, [10] = 75 }, -- bonus for kill streaks
	DuelWin = 40,
	TeamWin = 50,
}

-- Teams mode ------------------------------------------------------------------
Config.Teams = {
	KillTarget = 25, -- first team to this many kills wins the round
	RoundTime = 300, -- or the team ahead when time runs out
	Intermission = 6,
}

-- Duels -----------------------------------------------------------------------
Config.Duels = {
	RoundsToWin = 2, -- best of 3
	Countdown = 3,
	BetweenRounds = 2.5,
	Arenas = 4, -- duels that can run at the same time
}

-- Swords ----------------------------------------------------------------------
-- Slash / Lunge = damage. Cooldown = time between slashes. Length = blade length (reach).
-- Effect: "Frost" slows, "Venom" poisons, "Burn" sets on fire, "Drain" heals you, nil = none.
-- Price = coins. Pass = only for owners of that game pass.
Config.Swords = {
	{ Id = "Classic", Name = "Classic Sword", Price = 0, Slash = 10, Lunge = 30, Cooldown = 0.3, Length = 3,
		Blade = Color3.fromRGB(200, 205, 215), Guard = Color3.fromRGB(120, 85, 40), Material = Enum.Material.Metal },
	{ Id = "Iron", Name = "Iron Blade", Price = 150, Slash = 11, Lunge = 30, Cooldown = 0.3, Length = 3.2,
		Blade = Color3.fromRGB(150, 155, 165), Guard = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Metal },
	{ Id = "Crimson", Name = "Crimson Saber", Price = 400, Slash = 11, Lunge = 31, Cooldown = 0.27, Length = 3.2,
		Blade = Color3.fromRGB(230, 40, 50), Guard = Color3.fromRGB(40, 20, 20), Material = Enum.Material.Neon },
	{ Id = "Frost", Name = "Frost Edge", Price = 750, Slash = 10, Lunge = 30, Cooldown = 0.3, Length = 3.4,
		Blade = Color3.fromRGB(140, 220, 255), Guard = Color3.fromRGB(230, 245, 255), Material = Enum.Material.Ice, Effect = "Frost" },
	{ Id = "Venom", Name = "Venom Fang", Price = 1200, Slash = 10, Lunge = 30, Cooldown = 0.28, Length = 3.2,
		Blade = Color3.fromRGB(90, 230, 70), Guard = Color3.fromRGB(30, 60, 30), Material = Enum.Material.Neon, Effect = "Venom" },
	{ Id = "Thunder", Name = "Thunder Katana", Price = 2000, Slash = 11, Lunge = 31, Cooldown = 0.26, Length = 3.8,
		Blade = Color3.fromRGB(255, 230, 60), Guard = Color3.fromRGB(30, 30, 40), Material = Enum.Material.Neon, Sparkles = true },
	{ Id = "Reaper", Name = "Shadow Reaper", Price = 3500, Slash = 11, Lunge = 32, Cooldown = 0.3, Length = 3.6,
		Blade = Color3.fromRGB(130, 50, 220), Guard = Color3.fromRGB(15, 10, 25), Material = Enum.Material.Neon, Effect = "Drain" },
	{ Id = "Inferno", Name = "Inferno Greatsword", Price = 5000, Slash = 12, Lunge = 33, Cooldown = 0.34, Length = 4.2,
		Blade = Color3.fromRGB(255, 110, 20), Guard = Color3.fromRGB(50, 20, 10), Material = Enum.Material.Neon, Effect = "Burn", Fire = true },
	{ Id = "Golden", Name = "Golden Blade", Pass = "VIP", Slash = 11, Lunge = 31, Cooldown = 0.28, Length = 3.5,
		Blade = Color3.fromRGB(255, 200, 50), Guard = Color3.fromRGB(255, 240, 180), Material = Enum.Material.Neon, Sparkles = true },
	{ Id = "Galaxy", Name = "Galaxy Blade", Pass = "Galaxy", Slash = 11, Lunge = 32, Cooldown = 0.27, Length = 3.7,
		Blade = Color3.fromRGB(80, 120, 255), Guard = Color3.fromRGB(255, 80, 220), Material = Enum.Material.Neon, Sparkles = true, Trail = true },
}

Config.Effects = {
	Frost = { Slow = 9, Time = 1.2 }, -- walk speed while frozen
	Venom = { Tick = 3, Ticks = 3 },
	Burn = { Tick = 3, Ticks = 2 },
	Drain = { Percent = 0.3 }, -- heal 30% of damage dealt
}

-- Game passes ---------------------------------------------------------------
-- Make these on the Creator Hub (your game > Monetization > Passes), then paste each ID.
-- While an ID is 0 the pass just shows as "coming soon".
Config.Passes = {
	VIP = { Id = 0, Name = "VIP", Desc = "VIP tag, +25% coins and the Golden Blade", Price = 199 },
	DoubleCoins = { Id = 0, Name = "2x Coins", Desc = "Double coins from everything", Price = 149 },
	KillEffects = { Id = 0, Name = "Kill Effects", Desc = "Lightning, Confetti and Vaporize on your kills", Price = 99 },
	Galaxy = { Id = 0, Name = "Galaxy Blade", Desc = "The exclusive Galaxy Blade with a star trail", Price = 249 },
}
Config.PassOrder = { "VIP", "DoubleCoins", "KillEffects", "Galaxy" }
Config.TestPassesInStudio = false -- true = everyone owns every pass when testing in Studio

Config.KillEffects = {
	{ Id = "None", Name = "None" },
	{ Id = "Lightning", Name = "Lightning" },
	{ Id = "Confetti", Name = "Confetti" },
	{ Id = "Vaporize", Name = "Vaporize" },
}

-- Admins ------------------------------------------------------------------------
-- The game's owner is always an admin. Admins get every pass, every sword and the ADMIN panel.
Config.Admins = {
	Usernames = { "abitenvy" },
	UserIds = {},
	GroupRank = 255,
}

-- Saving --------------------------------------------------------------------------
Config.DataStoreName = "BladeClash_v1"

function Config.getSword(id)
	for _, s in ipairs(Config.Swords) do
		if s.Id == id then
			return s
		end
	end
	return Config.Swords[1]
end

return Config
