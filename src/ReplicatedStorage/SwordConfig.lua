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
	Grace = 10, -- no damage for the first 10 seconds
	GraceSpeed = 30, -- everyone runs fast during the grace period
	RoundTime = 240,
	MapCoins = 45, -- coins scattered on the map each round
	MapCoinValue = 5,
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

Config.Maps = { "Beach", "Castle", "Volcano", "Snowy Peaks", "Sky City", "Jungle Temple" }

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
}
Config.RarityOrder = { "Common", "Uncommon", "Rare", "Legendary", "Godly" }

-- Crates: 4 on each side of the lobby. Each crate has one sword of every rarity. ------------------
-- BUY 1 costs coins (Price). BUY 3 costs Robux; its product is created automatically (see below).
-- Effect = the crate's kill effect theme. Commons get a small puff, uncommons sparks,
-- rares shatter, legendaries the theme effect, godlies a huge version of it.
local C = Color3.fromRGB
Config.Crates = {
	{ Id = "Starter", ProductId = 0, Robux = 25, Name = "Starter Crate", Price = 100, Side = "Left", Color = C(200, 200, 210), Effect = "Lightning",
		Swords = {
			{ "Wooden Sword", C(150, 105, 60), C(90, 60, 30), "Wooden" },
			{ "Paper Sword", C(130, 130, 135), C(70, 70, 75), "Paper" },
			{ "Knight's Sword", C(210, 215, 225), C(40, 40, 50), "Knight" },
			{ "Brigand's Sword", C(235, 240, 255), C(200, 160, 50), "Brigand" },
			{ "Fencing Sword", C(140, 220, 255), C(255, 210, 60), "Fencing" },
		} },
	{ Id = "Forest", ProductId = 0, Robux = 35, Name = "Forest Crate", Price = 200, Side = "Left", Color = C(80, 210, 90), Effect = "Leaves",
		Swords = {
			{ "Spring Sword", C(120, 85, 50), C(70, 110, 40), "Spring" },
			{ "Saw Sword", C(70, 140, 50), C(60, 40, 25), "Saw" },
			{ "Riddling Skull", C(40, 220, 110), C(30, 70, 40), "Skull" },
			{ "Unvanquished Snakes", C(120, 255, 80), C(90, 55, 25), "Snakes" },
			{ "Venom's Bite", C(60, 255, 140), C(255, 220, 90), "VenomsBite" },
		} },
	{ Id = "Ocean", ProductId = 0, Robux = 49, Name = "Ocean Crate", Price = 350, Side = "Left", Color = C(50, 170, 255), Effect = "Splash",
		Swords = {
			{ "Sword Fish", C(170, 140, 100), C(90, 75, 55), "SwordFish" },
			{ "Shark Sword", C(255, 120, 110), C(250, 220, 200), "Shark" },
			{ "Swordfish Blade", C(40, 160, 230), C(220, 240, 255), "Swordfish2" },
			{ "Sword of Seas", C(30, 90, 200), C(120, 40, 160), "Seas" },
			{ "Mythic Tides", C(60, 230, 255), C(255, 215, 70), "Tides" },
		} },
	{ Id = "Inferno", ProductId = 0, Robux = 69, Name = "Inferno Crate", Price = 500, Side = "Left", Color = C(255, 100, 30), Effect = "Flame",
		Swords = {
			{ "Dragon's Flame", C(200, 90, 50), C(60, 30, 20), "DragonFlame" },
			{ "Red Energy", C(90, 80, 80), C(255, 120, 40), "RedEnergy" },
			{ "Towering Inferno", C(255, 90, 20), C(40, 20, 15), "Inferno" },
			{ "Dragon's Blaze", C(255, 170, 40), C(220, 40, 30), "DragonBlaze" },
			{ "Fiery Justice", C(255, 60, 20), C(20, 10, 10), "FieryJustice" },
		} },
	{ Id = "Frost", ProductId = 0, Robux = 89, Name = "Frost Crate", Price = 750, Side = "Right", Color = C(150, 225, 255), Effect = "Freeze",
		Swords = {
			{ "Seven Winters", C(200, 235, 255), C(150, 180, 200), "SevenWinters" },
			{ "Winter Winds", C(240, 250, 255), C(80, 120, 170), "WinterWinds" },
			{ "Ghostfire", C(120, 210, 255), C(230, 245, 255), "Ghostfire" },
			{ "Winters Greatsword", C(170, 240, 255), C(40, 80, 140), "Greatsword" },
			{ "Ice Slasher", C(110, 255, 255), C(255, 255, 255), "IceSlasher" },
		} },
	{ Id = "Shadow", ProductId = 0, Robux = 119, Name = "Shadow Crate", Price = 1000, Side = "Right", Color = C(130, 60, 220), Effect = "BlackHole",
		Swords = {
			{ "Darkness", C(90, 80, 110), C(40, 35, 50), "Darkness" },
			{ "Shadow Sword", C(110, 50, 160), C(25, 20, 35), "Shadow" },
			{ "Darkest Arts", C(60, 30, 90), C(170, 90, 255), "DarkestArts" },
			{ "Darkheart", C(150, 60, 255), C(10, 5, 20), "Darkheart" },
			{ "Eternal Abyss", C(20, 10, 30), C(255, 80, 230), "Abyss" },
		} },
	{ Id = "Celestial", ProductId = 0, Robux = 149, Name = "Celestial Crate", Price = 1500, Side = "Right", Color = C(90, 120, 255), Effect = "Stars",
		Swords = {
			{ "Sword of Light", C(220, 220, 255), C(90, 90, 150), "Light" },
			{ "Intergalactic", C(200, 210, 240), C(120, 130, 200), "Intergalactic" },
			{ "Interplanetary", C(120, 180, 255), C(255, 255, 255), "Interplanetary" },
			{ "Starlight", C(200, 90, 255), C(70, 120, 255), "Starlight" },
			{ "Black Hole", C(255, 240, 120), C(90, 60, 255), "BlackHole" },
		} },
	{ Id = "Divine", ProductId = 0, Robux = 199, Name = "Divine Crate", Price = 2500, Side = "Right", Color = C(255, 220, 110), Effect = "Ascend",
		Swords = {
			{ "Glowing Hope", C(255, 250, 230), C(230, 200, 120), "GlowingHope" },
			{ "Glorious Sword", C(255, 240, 200), C(255, 255, 255), "Glorious" },
			{ "Sun Slayer", C(255, 225, 120), C(255, 250, 230), "SunSlayer" },
			{ "Ghostwalker", C(255, 255, 255), C(255, 200, 60), "Ghostwalker" },
			{ "Omega Rainbow", C(255, 245, 160), C(120, 220, 255), "OmegaRainbow" },
		} },
}

-- Real Roblox sword models -------------------------------------------------------------------
-- These classic Roblox gear swords are loaded when the server starts (InsertService) and used as
-- the 3D shape of our swords. "Name" must appear in the loaded tool's name, otherwise it's skipped.
-- If one can't load, that sword falls back to the classic Roblox sword.
Config.Gear = {
	Wooden = 12145515,
	Paper = 57229357,
	Knight = 10831509,
	Brigand = 10468915,
	Fencing = 88146486,
	Spring = 48159731,
	Saw = 54694324,
	Skull = 37821996,
	Snakes = 149612243,
	VenomsBite = 638089422,
	SwordFish = 54130543,
	Shark = 212500257,
	Swordfish2 = 1241156683,
	Seas = 155661985,
	Tides = 241017568,
	DragonFlame = 168140949,
	RedEnergy = 68233678,
	Inferno = 83704169,
	DragonBlaze = 105351545,
	FieryJustice = 99797381,
	SevenWinters = 93136666,
	WinterWinds = 42847923,
	Ghostfire = 64220933,
	Greatsword = 261439002,
	IceSlasher = 568920951,
	Darkness = 77443491,
	Shadow = 103359953,
	DarkestArts = 147143863,
	Darkheart = 16895215,
	Abyss = 532254782,
	Light = 77443461,
	Intergalactic = 170903610,
	Interplanetary = 1033136271,
	Starlight = 1981813154,
	BlackHole = 1340206957,
	GlowingHope = 431038614,
	Glorious = 1760406591,
	SunSlayer = 1829078563,
	Ghostwalker = 37816777,
	OmegaRainbow = 287426148,
}

-- Build the sword list from the crates -----------------------------------------------------------
Config.Swords = {}
Config.SwordList = {}
local function addSword(def)
	Config.Swords[def.Id] = def
	table.insert(Config.SwordList, def)
end
addSword({ Id = "Classic", Name = "Classic Sword", Rarity = "Common", Crate = nil, Blade = C(200, 205, 215), Guard = C(120, 85, 40), Effect = "Poof", Model = nil, Style = "Classic" })
for _, crate in ipairs(Config.Crates) do
	crate.Pool = {}
	for i, s in ipairs(crate.Swords) do
		local rarity = Config.RarityOrder[i]
		local fx = if rarity == "Common" then "Poof" elseif rarity == "Uncommon" then "Sparks" elseif rarity == "Rare" then "Shatter" else crate.Effect
		local model, style = s[4], "Real" -- every sword is its own real Roblox model
		local def = {
			Id = crate.Id .. "_" .. rarity,
			Name = s[1],
			Rarity = rarity,
			Crate = crate.Id,
			Blade = s[2],
			Guard = s[3],
			Effect = fx,
			Big = rarity == "Godly", -- godly = the huge version of the effect
			Model = model,
			Style = style,
		}
		addSword(def)
		table.insert(crate.Pool, def.Id)
	end
end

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

-- Admins ----------------------------------------------------------------------------------------
Config.Admins = { Usernames = { "abitenvy" }, UserIds = {}, GroupRank = 255 }

-- Saving -----------------------------------------------------------------------------------------
Config.DataStoreName = "Vengeance_v1"
Config.LeaderboardRefresh = 60

return Config
