-- SwordConfig (ModuleScript in ReplicatedStorage)
-- Every number and name that shapes the game lives here. Tweak freely.

local Config = {}

Config.GameName = "VENGEANCE"

-- Player ---------------------------------------------------------------------
Config.PlayerHealth = 100
Config.WalkSpeed = 16
Config.RespawnTime = 3

-- Classic sword combat (every sword fights the same, like a normal sword fight game) --
Config.Combat = {
	Slash = 10, -- classic LinkedSword numbers
	Lunge = 30,
	Idle = 5, -- touching someone with the blade while not swinging (classic)
	SlashCooldown = 0.3,
	LungeWindow = 0.25, -- click again within this time = lunge
	LungeCooldown = 1.0,
	SlashTime = 0.3,
	LungeTime = 0.55,
	LungeHop = 14,
	Length = 3.2, -- blade length (same for every sword)
}

-- Rounds ------------------------------------------------------------------------
Config.Round = {
	MinPlayers = 2,
	Intermission = 8, -- after a round, before voting
	VoteTime = 20,
	Announce = 4, -- "Mode selected X on map Y"
	Grace = 6, -- no damage for the first 6 seconds
	EndDelay = 7, -- seconds on the map after someone wins, before everyone goes back to the lobby
	GraceSpeed = 30, -- everyone runs fast during the grace period
	RoundTime = 240,
	MapCoins = 45, -- coins scattered on the map each round
	MapCoinValue = 5,
	-- what can lie on the map: coins are common, stacks and money bags are rarer and worth more
	Pickups = {
		{ Kind = "Coin", Value = 5, Weight = 70 },
		{ Kind = "Stack", Value = 15, Weight = 22 },
		{ Kind = "Bag", Value = 40, Weight = 8 },
	},
}

Config.Modes = {
	{ Id = "FTF", Name = "Forced To Fight", Desc = "Free for all. The storm closes in and 1-taps you.", Color = Color3.fromRGB(190, 80, 255), MinPlayers = 2 },
	{ Id = "Teams", Name = "Teams", Desc = "Red vs Blue. Last team standing wins.", Color = Color3.fromRGB(70, 140, 255), MinPlayers = 2 },
	{ Id = "FFA", Name = "FFA", Desc = "Everyone for themselves. Last one standing wins.", Color = Color3.fromRGB(255, 150, 40), MinPlayers = 2 },
	{ Id = "Duos", Name = "Duos", Desc = "Teams of 2. Last duo standing wins.", Color = Color3.fromRGB(80, 220, 120), MinPlayers = 3 },
}

Config.Storm = {
	StartRadius = 155, -- just inside the map edge, so nobody starts in it
	EndRadius = 18,
	CloseTime = 100, -- seconds to shrink after the grace period
}

Config.Maps = { "Beach", "Castle", "Volcano", "Snowy Peaks", "Sky City", "Jungle Temple", "Wild West", "Candy Land", "Haunted Manor" }

-- Coins ------------------------------------------------------------------------------
Config.Coins = {
	Start = 100,
	KillBase = 10, -- coins per kill with a level 1 sword
	KillPerLevel = 3, -- + this much per sword level above 1
	Win = 50,
}

-- Sword levels: total kills with that sword needed for each level ------------------------
Config.Levels = { 0, 3, 8, 15, 25, 40, 60, 85, 115, 150 } -- level 1..10

function Config.levelFromXp(xp)
	local lvl = 1
	for i, need in ipairs(Config.Levels) do
		if xp >= need then
			lvl = i
		end
	end
	return lvl
end

function Config.killCoins(level)
	return Config.Coins.KillBase + (level - 1) * Config.Coins.KillPerLevel
end

-- Rarities -------------------------------------------------------------------------------------
Config.Rarities = {
	Common = { Order = 1, Color = Color3.fromRGB(190, 190, 200), Chance = 50 },
	Uncommon = { Order = 2, Color = Color3.fromRGB(80, 210, 90), Chance = 28 },
	Rare = { Order = 3, Color = Color3.fromRGB(60, 140, 255), Chance = 14.5 },
	Legendary = { Order = 4, Color = Color3.fromRGB(255, 170, 30), Chance = 6 },
	Godly = { Order = 5, Color = Color3.fromRGB(255, 60, 200), Chance = 1.5 },
	-- one-of-a-kind swords: never in crates, only given out by the owner (admin panel > Give sword)
	Exclusive = { Order = 6, Color = Color3.fromRGB(176, 92, 255), Chance = 0 },
}
Config.RarityOrder = { "Common", "Uncommon", "Rare", "Legendary", "Godly" }

-- Crates: 4 on each side of the lobby. Each crate has one sword of every rarity. ------------------
-- BUY 1 costs coins (Price). BUY 3 costs Robux; its product is created automatically (see below).
-- Every sword is built from parts (SwordModel): Shape/Hilt/Pommel/Material/colours make its look,
-- Aura its particles, and Kill = { body effect, extra effects... } its unique kill effect (client KillFx).
local C = Color3.fromRGB
Config.Crates = {
	{ Id = "Starter", ProductId = 0, Robux = 25, Name = "Starter Crate", Price = 100, Side = "Left", Color = C(200, 200, 210),
		Swords = {
			{ Name = "Iron Blade", Trail = false, Shape = "Long", Hilt = "Cross", Pommel = "Ball", Blade = C(170, 175, 185), Edge = C(225, 228, 235), Guard = C(70, 70, 78), Material = "Metal", Aura = "None", Kill = { "BlockBreak" }, KillName = "Block Break" },
			{ Name = "Ember Edge", Trail = false, Shape = "Saber", Hilt = "Curved", Pommel = "Gem", Blade = C(120, 120, 128), Edge = C(255, 140, 50), Guard = C(60, 50, 45), Material = "Metal", Aura = "Embers", Kill = { "EmberFade" }, KillName = "Ember Fade" },
			{ Name = "Storm Fang", Trail = false, Shape = "Jagged", Hilt = "Wings", Pommel = "Spike", Blade = C(110, 190, 255), Edge = C(230, 245, 255), Guard = C(40, 50, 70), Material = "Neon", Aura = "Electric", Kill = { "ThunderShatter" }, KillName = "Thunder Shatter" },
			{ Name = "Royal Guard", Trail = false, Shape = "Saber", Hilt = "Spiked", Pommel = "Gem", Blade = C(240, 245, 255), Edge = C(255, 205, 60), Guard = C(220, 170, 40), Material = "Metal", Aura = "Sparkles", Kill = { "GoldenBeam" }, KillName = "Golden Beam" },
			{ Name = "Eclipse", Trail = false, Shape = "Katana", Hilt = "Wings", Pommel = "Gem", Blade = C(20, 20, 26), Edge = C(255, 255, 255), Guard = C(30, 30, 36), Material = "ForceField", Aura = "Void", Kill = { "TitanSword" }, KillName = "Titan's Blade" },
		} },
	{ Id = "Forest", ProductId = 0, Robux = 35, Name = "Forest Crate", Price = 200, Side = "Left", Color = C(80, 210, 90),
		Swords = {
			{ Name = "Thorn Cutter", Trail = false, Shape = "Long", Hilt = "Curved", Pommel = "Ball", Blade = C(90, 140, 70), Edge = C(150, 200, 110), Guard = C(80, 55, 35), Material = "Metal", Aura = "None", Kill = { "Wilt" }, KillName = "Wilt" },
			{ Name = "Leaf Saber", Trail = false, Shape = "Jagged", Hilt = "Wings", Pommel = "Ring", Blade = C(120, 255, 90), Edge = C(220, 255, 180), Guard = C(60, 90, 40), Material = "Neon", Aura = "Leaves", Kill = { "LeafStorm" }, KillName = "Leaf Storm" },
			{ Name = "Venom Fang", Trail = false, Shape = "Flame", Hilt = "Spiked", Pommel = "Spike", Blade = C(90, 255, 70), Edge = C(170, 60, 220), Guard = C(40, 30, 50), Material = "Neon", Aura = "Toxic", Kill = { "AcidRain" }, KillName = "Acid Rain" },
			{ Name = "Elder Root", Trail = false, Shape = "Runeblade", Hilt = "Wings", Pommel = "Gem", Blade = C(110, 75, 45), Edge = C(90, 255, 110), Guard = C(70, 50, 30), Material = "Wood", Aura = "Leaves", Kill = { "NatureBomb" }, KillName = "Nature Bomb" },
			{ Name = "Emerald Wrath", Trail = false, Shape = "Crystal", Hilt = "Wings", Pommel = "Gem", Blade = C(40, 230, 120), Edge = C(200, 255, 220), Guard = C(20, 90, 50), Material = "Glass", Aura = "Sparkles", Kill = { "WorldTree" }, KillName = "World Tree" },
		} },
	{ Id = "Ocean", ProductId = 0, Robux = 49, Name = "Ocean Crate", Price = 350, Side = "Left", Color = C(50, 170, 255),
		Swords = {
			{ Name = "Coral Blade", Trail = false, Shape = "Saber", Hilt = "Curved", Pommel = "Ball", Blade = C(255, 130, 120), Edge = C(255, 200, 190), Guard = C(90, 60, 70), Material = "Metal", Aura = "None", Kill = { "CoralBurst" }, KillName = "Coral Burst" },
			{ Name = "Tide Cutter", Trail = false, Shape = "Katana", Hilt = "Disc", Pommel = "Ring", Blade = C(40, 220, 220), Edge = C(200, 255, 255), Guard = C(30, 60, 80), Material = "Neon", Aura = "Bubbles", Kill = { "Riptide" }, KillName = "Riptide" },
			{ Name = "Shark Tooth", Trail = false, Shape = "Jagged", Hilt = "Cross", Pommel = "Spike", Blade = C(120, 140, 165), Edge = C(230, 240, 250), Guard = C(50, 60, 75), Material = "Metal", Aura = "Bubbles", Kill = { "SharkFrenzy" }, KillName = "Feeding Frenzy" },
			{ Name = "Trident Edge", Trail = false, Shape = "Twin", Hilt = "Wings", Pommel = "Gem", Blade = C(60, 200, 255), Edge = C(180, 240, 255), Guard = C(200, 170, 60), Material = "Neon", Aura = "Bubbles", Kill = { "Geyser" }, KillName = "Geyser" },
			{ Name = "Leviathan", Trail = true, Shape = "Energy", Hilt = "Wings", Pommel = "Gem", Blade = C(20, 70, 200), Edge = C(80, 240, 255), Guard = C(15, 40, 90), Material = "Neon", Aura = "Bubbles", Kill = { "Tsunami" }, KillName = "Tsunami" },
		} },
	{ Id = "Inferno", ProductId = 0, Robux = 69, Name = "Inferno Crate", Price = 500, Side = "Left", Color = C(255, 100, 30),
		Swords = {
			{ Name = "Cinder Blade", Trail = false, Shape = "Long", Hilt = "Cross", Pommel = "Ball", Blade = C(90, 40, 35), Edge = C(255, 110, 50), Guard = C(45, 30, 28), Material = "Metal", Aura = "None", Kill = { "BurnOut" }, KillName = "Burn Out" },
			{ Name = "Lava Sword", Trail = false, Shape = "Flame", Hilt = "Curved", Pommel = "Gem", Blade = C(255, 110, 20), Edge = C(255, 220, 90), Guard = C(70, 30, 20), Material = "Neon", Aura = "Fire", Kill = { "Meltdown" }, KillName = "Meltdown" },
			{ Name = "Hellfire Fang", Trail = false, Shape = "Jagged", Hilt = "Spiked", Pommel = "Spike", Blade = C(230, 30, 30), Edge = C(255, 170, 60), Guard = C(40, 15, 15), Material = "Neon", Aura = "Embers", Kill = { "HellBurst" }, KillName = "Hell Burst" },
			{ Name = "Phoenix Wing", Trail = false, Shape = "Saber", Hilt = "Wings", Pommel = "Gem", Blade = C(255, 170, 40), Edge = C(255, 80, 30), Guard = C(255, 210, 90), Material = "Neon", Aura = "Fire", Kill = { "MeteorShower" }, KillName = "Meteor Shower" },
			{ Name = "Inferno King", Trail = false, Shape = "Katana", Hilt = "Wings", Pommel = "Gem", Blade = C(220, 20, 20), Edge = C(255, 200, 40), Guard = C(255, 190, 40), Material = "Neon", Aura = "Fire", Kill = { "Phoenix" }, KillName = "Phoenix Dive" },
		} },
	{ Id = "Frost", ProductId = 0, Robux = 89, Name = "Frost Crate", Price = 750, Side = "Right", Color = C(150, 225, 255),
		Swords = {
			{ Name = "Frost Bite", Trail = false, Shape = "Long", Hilt = "Cross", Pommel = "Ball", Blade = C(170, 210, 235), Edge = C(235, 250, 255), Guard = C(60, 80, 100), Material = "Metal", Aura = "None", Kill = { "ColdSnap" }, KillName = "Cold Snap" },
			{ Name = "Icy Sword", Trail = false, Shape = "Katana", Hilt = "Disc", Pommel = "Gem", Blade = C(160, 230, 255), Edge = C(255, 255, 255), Guard = C(70, 110, 140), Material = "Glass", Aura = "Snow", Kill = { "FlashFreeze" }, KillName = "Flash Freeze" },
			{ Name = "Glacier Fang", Trail = false, Shape = "Crystal", Hilt = "Spiked", Pommel = "Spike", Blade = C(110, 210, 255), Edge = C(230, 250, 255), Guard = C(40, 80, 120), Material = "Neon", Aura = "Snow", Kill = { "Glacier" }, KillName = "Glacier" },
			{ Name = "Blizzard", Trail = false, Shape = "Runeblade", Hilt = "Wings", Pommel = "Gem", Blade = C(240, 250, 255), Edge = C(120, 200, 255), Guard = C(80, 120, 170), Material = "Neon", Aura = "Snow", Kill = { "FrostNova" }, KillName = "Frost Nova" },
			{ Name = "Absolute Zero", Trail = true, Shape = "Energy", Hilt = "Wings", Pommel = "Gem", Blade = C(90, 230, 255), Edge = C(255, 255, 255), Guard = C(30, 70, 110), Material = "ForceField", Aura = "Snow", Kill = { "IcePrison" }, KillName = "Ice Prison" },
		} },
	{ Id = "Shadow", ProductId = 0, Robux = 119, Name = "Shadow Crate", Price = 1000, Side = "Right", Color = C(130, 60, 220),
		Swords = {
			{ Name = "Dusk Blade", Trail = false, Shape = "Saber", Hilt = "Curved", Pommel = "Ball", Blade = C(60, 58, 70), Edge = C(130, 120, 150), Guard = C(30, 28, 36), Material = "Metal", Aura = "None", Kill = { "FadeAway" }, KillName = "Fade Away" },
			{ Name = "Purple Plasma", Trail = false, Shape = "Energy", Hilt = "Disc", Pommel = "Gem", Blade = C(170, 60, 255), Edge = C(240, 200, 255), Guard = C(40, 25, 60), Material = "Neon", Aura = "Void", Kill = { "Implode" }, KillName = "Implode" },
			{ Name = "Night Reaper", Trail = false, Shape = "Katana", Hilt = "Spiked", Pommel = "Spike", Blade = C(25, 22, 30), Edge = C(170, 80, 255), Guard = C(20, 18, 24), Material = "Metal", Aura = "Smoke", Kill = { "Reap" }, KillName = "Reap" },
			{ Name = "Void Sword", Trail = false, Shape = "Saber", Hilt = "Wings", Pommel = "Gem", Blade = C(15, 12, 20), Edge = C(140, 60, 255), Guard = C(30, 20, 45), Material = "Metal", Aura = "Void", Kill = { "VoidCollapse" }, KillName = "Void Collapse" },
			{ Name = "Abyssal Doom", Trail = true, Shape = "Katana", Hilt = "Wings", Pommel = "Gem", Blade = C(30, 10, 50), Edge = C(200, 90, 255), Guard = C(15, 8, 25), Material = "ForceField", Aura = "Void", Kill = { "DemonHand" }, KillName = "Demon's Grasp" },
		} },
	{ Id = "Celestial", ProductId = 0, Robux = 149, Name = "Celestial Crate", Price = 1500, Side = "Right", Color = C(90, 120, 255),
		Swords = {
			{ Name = "Moon Blade", Trail = false, Shape = "Saber", Hilt = "Cross", Pommel = "Ball", Blade = C(200, 205, 225), Edge = C(255, 255, 255), Guard = C(90, 95, 120), Material = "Metal", Aura = "None", Kill = { "Stardust" }, KillName = "Stardust" },
			{ Name = "Comet Edge", Trail = false, Shape = "Long", Hilt = "Curved", Pommel = "Ring", Blade = C(80, 150, 255), Edge = C(220, 240, 255), Guard = C(40, 50, 90), Material = "Neon", Aura = "Stars", Kill = { "Moonrise" }, KillName = "Moonrise" },
			{ Name = "Pink Lasers", Trail = false, Shape = "Energy", Hilt = "Disc", Pommel = "Gem", Blade = C(255, 60, 200), Edge = C(255, 210, 245), Guard = C(50, 25, 50), Material = "Neon", Aura = "Sparkles", Kill = { "CometStrike" }, KillName = "Comet Strike" },
			{ Name = "Galaxy Sword", Trail = false, Shape = "Long", Hilt = "Wings", Pommel = "Gem", Blade = C(110, 60, 255), Edge = C(255, 120, 230), Guard = C(30, 20, 70), Material = "ForceField", Aura = "Stars", Kill = { "StarFall" }, KillName = "Star Fall" },
			{ Name = "Starfall", Trail = false, Shape = "Crystal", Hilt = "Wings", Pommel = "Gem", Blade = C(255, 255, 255), Edge = C(255, 215, 90), Guard = C(255, 200, 70), Material = "Neon", Aura = "Stars", Kill = { "OrbitalStrike" }, KillName = "Orbital Strike" },
		} },
	{ Id = "Divine", ProductId = 0, Robux = 199, Name = "Divine Crate", Price = 2500, Side = "Right", Color = C(255, 220, 110),
		Swords = {
			{ Name = "Gilded Blade", Trail = false, Shape = "Long", Hilt = "Cross", Pommel = "Gem", Blade = C(230, 185, 60), Edge = C(255, 235, 150), Guard = C(150, 110, 40), Material = "Metal", Aura = "None", Kill = { "Blessed" }, KillName = "Blessed" },
			{ Name = "Halo Edge", Trail = false, Shape = "Long", Hilt = "Disc", Pommel = "Gem", Blade = C(255, 255, 255), Edge = C(255, 230, 140), Guard = C(220, 200, 150), Material = "Neon", Aura = "Sparkles", Kill = { "HaloLift" }, KillName = "Halo Lift" },
			{ Name = "Sun Blade", Trail = false, Shape = "Flame", Hilt = "Spiked", Pommel = "Spike", Blade = C(255, 200, 40), Edge = C(255, 120, 30), Guard = C(200, 140, 40), Material = "Neon", Aura = "Fire", Kill = { "Judgement" }, KillName = "Judgement" },
			{ Name = "Archangel", Trail = false, Shape = "Long", Hilt = "Wings", Pommel = "Gem", Blade = C(250, 250, 255), Edge = C(255, 210, 90), Guard = C(255, 215, 100), Material = "Metal", Aura = "Sparkles", Kill = { "HolyCross" }, KillName = "Holy Cross" },
			{ Name = "Heaven's Wrath", Trail = false, Shape = "Runeblade", Hilt = "Wings", Pommel = "Gem", Blade = C(255, 230, 120), Edge = C(255, 255, 255), Guard = C(255, 200, 60), Material = "Neon", Aura = "Rainbow", Kill = { "AngelArcher" }, KillName = "Angel's Arrow" },
		} },
}

-- Real Roblox sword models -------------------------------------------------------------------
-- These classic Roblox gear swords are loaded when the server starts (InsertService) and used as
-- the 3D shape of our swords. "Name" must appear in the loaded tool's name, otherwise it's skipped.
-- If one can't load, that sword falls back to the classic Roblox sword.

-- Build the sword list from the crates -----------------------------------------------------------
Config.Swords = {}
Config.SwordList = {}
local function addSword(def)
	Config.Swords[def.Id] = def
	table.insert(Config.SwordList, def)
end
addSword({ Id = "Classic", Name = "Classic Sword", Rarity = "Common", Crate = nil, Blade = C(200, 205, 215), Edge = C(230, 232, 238), Guard = C(120, 85, 40), Shape = "Classic", Aura = "None", Kill = { "Poof" }, KillName = "Poof" })
for _, crate in ipairs(Config.Crates) do
	crate.Pool = {}
	for i, s in ipairs(crate.Swords) do
		local rarity = Config.RarityOrder[i]
		local def = table.clone(s)
		def.Id = crate.Id .. "_" .. rarity
		def.Rarity = rarity
		def.Crate = crate.Id
		def.Big = rarity == "Godly" -- godly effects are the big versions
		addSword(def)
		table.insert(crate.Pool, def.Id)
	end
end

-- Exclusive swords (not in any crate) ---------------------------------------------------------------
addSword({
	Id = "Limis_Katana",
	Name = "Limis Katana",
	Rarity = "Exclusive",
	Crate = nil,
	Exclusive = true,
	Big = true,
	Blade = C(118, 38, 214),
	Edge = C(222, 150, 255),
	Guard = C(66, 22, 120),
	Shape = "Katana",
	Material = "Metal",
	Aura = "Butterflies",
	Trail = true,
	Kill = { "Limis" },
	KillName = "Violet Requiem",
})

addSword({
	Id = "Envy",
	Name = "ENVY",
	Rarity = "Exclusive",
	Crate = nil,
	Exclusive = true,
	Big = true,
	Blade = C(22, 24, 22),
	Edge = C(60, 255, 120),
	Guard = C(16, 80, 40),
	Shape = "Flame",
	Material = "Metal",
	Aura = "Envy",
	Trail = true,
	Kill = { "Envy" },
	KillName = "Green-Eyed Monster",
	DamageMult = 2, -- double damage
})

addSword({
	Id = "Gravebringer",
	Name = "Gravebringer",
	Rarity = "Exclusive",
	Crate = nil,
	Exclusive = true,
	Big = true,
	Blade = C(22, 22, 26),
	Edge = C(245, 245, 250),
	Guard = C(150, 18, 28),
	Shape = "Greatblade",
	Material = "Metal",
	Aura = "Smoke",
	Trail = true,
	Kill = { "LastRites" },
	KillName = "Last Rites",
})

addSword({
	Id = "Bloodmoon",
	Name = "Bloodmoon",
	Rarity = "Exclusive",
	Crate = nil,
	Exclusive = true,
	Big = true,
	Blade = C(130, 8, 18),
	Edge = C(255, 56, 56),
	Guard = C(24, 10, 12),
	Shape = "Katana",
	Material = "Metal",
	Aura = "Embers",
	Trail = true,
	Kill = { "Eclipse" },
	KillName = "Crimson Eclipse",
})

addSword({
	Id = "Null_Blade",
	Name = "NULL",
	Rarity = "Exclusive",
	Crate = nil,
	Exclusive = true,
	Big = true,
	Blade = C(12, 12, 14),
	Edge = C(255, 255, 255),
	Guard = C(44, 44, 50),
	Shape = "Forked",
	Material = "Metal",
	Aura = "Void",
	Trail = true,
	Kill = { "SystemFailure" },
	KillName = "System Failure",
})

addSword({
	Id = "Judgement",
	Name = "Judgement",
	Rarity = "Exclusive",
	Crate = nil,
	Exclusive = true,
	Big = true,
	Blade = C(250, 246, 235),
	Edge = C(255, 206, 84),
	Guard = C(240, 190, 70),
	Shape = "Long",
	Material = "Metal",
	Aura = "Sparkles",
	Trail = true,
	Kill = { "FinalVerdict" },
	KillName = "Final Verdict",
})

addSword({
	Id = "Leviathan",
	Name = "Leviathan",
	Rarity = "Exclusive",
	Crate = nil,
	Exclusive = true,
	Big = true,
	Blade = C(46, 18, 78),
	Edge = C(80, 255, 220),
	Guard = C(20, 10, 34),
	Shape = "Serrated",
	Material = "Metal",
	Aura = "Bubbles",
	Trail = true,
	Kill = { "FromTheDeep" },
	KillName = "From the Deep",
})

addSword({
	Id = "Supernova",
	Name = "Supernova",
	Rarity = "Exclusive",
	Crate = nil,
	Exclusive = true,
	Big = true,
	Blade = C(28, 30, 90),
	Edge = C(150, 220, 255),
	Guard = C(210, 170, 255),
	Shape = "Runeblade",
	Material = "Metal",
	Aura = "Stars",
	Trail = true,
	Kill = { "BigBang" },
	KillName = "Big Bang",
})

function Config.getSword(id)
	return Config.Swords[id] or Config.Swords.Classic
end

function Config.getCrate(id)
	for _, c in ipairs(Config.Crates) do
		if c.Id == id then
			return c
		end
	end
	return nil
end

-- Game passes and Robux products --------------------------------------------------------------
-- These are created on Roblox automatically when the game publishes (store/sync.py) and their IDs
-- land in StoreIds. An ID of 0 means "not set up yet" and the button says "coming soon".
local okIds, StoreIds = pcall(function()
	return require(script.Parent:WaitForChild("StoreIds", 5))
end)
if not okIds or type(StoreIds) ~= "table" then
	StoreIds = {}
end
Config.StoreIds = StoreIds

Config.Passes = {
	VIP = { Id = StoreIds.VIP or 0, Name = "VIP", Desc = "VIP tag, gold chat name and +25% coins", Price = 199 },
	DoubleCoins = { Id = StoreIds.DoubleCoins or 0, Name = "2x Coins", Desc = "Double coins from kills, wins and map coins", Price = 149 },
	Lucky = { Id = StoreIds.Lucky or 0, Name = "Lucky Crates", Desc = "2x Godly and 1.5x Legendary chance", Price = 299 },
	DoubleXP = { Id = StoreIds.DoubleXP or 0, Name = "2x Sword XP", Desc = "Your swords level up twice as fast", Price = 99 },
}
Config.PassOrder = { "VIP", "DoubleCoins", "Lucky", "DoubleXP" }
Config.TestPassesInStudio = false

Config.CoinPacks = {
	{ Key = "Coins500", Coins = 500, Robux = 25 },
	{ Key = "Coins1500", Coins = 1500, Robux = 59 },
	{ Key = "Coins5000", Coins = 5000, Robux = 149, Tag = "POPULAR" },
	{ Key = "Coins15000", Coins = 15000, Robux = 349, Tag = "BEST VALUE" },
}
for _, pack in ipairs(Config.CoinPacks) do
	pack.ProductId = StoreIds[pack.Key] or 0
end
for _, crate in ipairs(Config.Crates) do
	crate.ProductId = StoreIds["Crate3_" .. crate.Id] or 0
end

-- Donations (lobby board): each amount is a Robux developer product ----------------------------
Config.Donations = {}
for _, amount in ipairs({ 100, 250, 400, 550, 700, 1000, 2000, 3500, 5000, 10000 }) do
	table.insert(Config.Donations, { Robux = amount, ProductId = StoreIds["Donate" .. amount] or 0 })
end
-- starting totals on the Most Donated board (username = Robux)
Config.DonationSeeds = { ["1w9ie"] = 3200 }

-- One-time gifts: given the next time that player joins (each Key is only ever given once) ----------
Config.Gifts = {
	{ Key = "gift_scammiing_heavens_wrath", User = "scammiing", Sword = "Divine_Godly" },
}
-- every sword in the game for ja4ckw (locked, so they can't be traded away)
for _, def in ipairs(Config.SwordList) do
	if def.Id ~= "Classic" then
		table.insert(Config.Gifts, { Key = "gift_ja4ckw_all_" .. def.Id, User = "ja4ckw", Sword = def.Id, Locked = true })
	end
end

-- Anticheat (all checked on the server; strikes fade every StrikeDecay seconds) -------------------
Config.AntiCheat = { Enabled = true, KickAt = 1, -- 1 = instant kick on the first thing caught
	 StrikeDecay = 20, FlyTime = 2.5, MaxRise = 20, Teleport = 80, MaxReach = 12 }

-- Admins ----------------------------------------------------------------------------------------
Config.Admins = { Usernames = { "abitenvy", "ja4ckw" }, UserIds = {}, GroupRank = 255 }

-- Saving -----------------------------------------------------------------------------------------
Config.DataStoreName = "Vengeance_v1"
Config.LeaderboardRefresh = 60

return Config
