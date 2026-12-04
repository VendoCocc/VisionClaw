--[[
	Bubble Buddies - Config
	Every number of the game lives here: change prices, pets, zones and codes
	without touching the rest of the code.
]]

local Config = {}

Config.GAME_NAME = "Bubble Buddies"
Config.DATASTORE_NAME = "BubbleBuddies_Data_v1"
Config.LEADERBOARD_STORE = "BubbleBuddies_Top_v1"

-- Gameplay timing
Config.BLOW_COOLDOWN = 0.18     -- min seconds between two blows (checked on the server)
Config.AUTO_BLOW_INTERVAL = 0.4 -- auto-blow is free: no need for auto-clickers
Config.GIFT_INTERVAL = 300      -- a free gift every 5 minutes of play
Config.CHEST_COOLDOWN = 900     -- the sky chest at the top of the obby: every 15 minutes
Config.COIN_RESPAWN = 15        -- floating coins come back after 15 seconds
Config.COINS_PER_ZONE = 10

-- Pets
Config.MAX_PETS = 60
Config.BASE_EQUIP = 3
Config.MAX_EQUIP = 6

-- World layout (zones are placed along -Z)
Config.ZONE_SIZE = 220
Config.ZONE_SPACING = 260

-- Wands: bubbles per blow
Config.Wands = {
	{ name = "Bubble Stick",   power = 1,    price = 0,        color = Color3.fromRGB(255, 255, 255) },
	{ name = "Twig Wand",      power = 3,    price = 40,       color = Color3.fromRGB(160, 110, 60) },
	{ name = "Star Wand",      power = 8,    price = 250,      color = Color3.fromRGB(255, 220, 60) },
	{ name = "Rainbow Wand",   power = 20,   price = 1200,     color = Color3.fromRGB(255, 120, 200) },
	{ name = "Candy Wand",     power = 50,   price = 6000,     color = Color3.fromRGB(255, 90, 140) },
	{ name = "Cloud Wand",     power = 130,  price = 30000,    color = Color3.fromRGB(200, 230, 255) },
	{ name = "Dragon Wand",    power = 350,  price = 150000,   color = Color3.fromRGB(230, 70, 50) },
	{ name = "Unicorn Wand",   power = 900,  price = 800000,   color = Color3.fromRGB(220, 160, 255) },
	{ name = "Galaxy Wand",    power = 2500, price = 4000000,  color = Color3.fromRGB(90, 60, 200) },
	{ name = "Cosmic Wand",    power = 7000, price = 20000000, color = Color3.fromRGB(40, 255, 220) },
}

-- Jars: how many bubbles you can carry before selling
Config.Bottles = {
	{ name = "Tiny Jar",      capacity = 25,       price = 0 },
	{ name = "Glass Jar",     capacity = 100,      price = 75 },
	{ name = "Big Bottle",    capacity = 400,      price = 400 },
	{ name = "Bubble Barrel", capacity = 1500,     price = 2000 },
	{ name = "Candy Tank",    capacity = 6000,     price = 9000 },
	{ name = "Cloud Sack",    capacity = 25000,    price = 40000 },
	{ name = "Mega Tank",     capacity = 100000,   price = 180000 },
	{ name = "Giga Dome",     capacity = 500000,   price = 900000 },
	{ name = "Star Vault",    capacity = 2500000,  price = 5000000 },
	{ name = "Black Hole",    capacity = 10000000, price = 25000000 },
}

Config.Rarities = {
	Common    = { order = 1, color = Color3.fromRGB(200, 200, 200) },
	Uncommon  = { order = 2, color = Color3.fromRGB(90, 220, 90) },
	Rare      = { order = 3, color = Color3.fromRGB(70, 150, 255) },
	Epic      = { order = 4, color = Color3.fromRGB(190, 80, 255) },
	Legendary = { order = 5, color = Color3.fromRGB(255, 190, 30) },
	Mythic    = { order = 6, color = Color3.fromRGB(255, 60, 120) },
}

-- Pets: boost = added to your bubble multiplier while equipped
-- ears: "cat", "dog", "bunny", "horn", "antenna", "wings", "none"
Config.Pets = {
	-- Sunny Meadow
	Kitty        = { name = "Kitty",         rarity = "Common",    boost = 0.2,  color = Color3.fromRGB(255, 170, 80),  ears = "cat" },
	Puppy        = { name = "Puppy",         rarity = "Common",    boost = 0.3,  color = Color3.fromRGB(190, 140, 90),  ears = "dog" },
	Bunny        = { name = "Bunny",         rarity = "Uncommon",  boost = 0.6,  color = Color3.fromRGB(250, 250, 250), ears = "bunny" },
	Fox          = { name = "Fox",           rarity = "Rare",      boost = 1.2,  color = Color3.fromRGB(240, 110, 40),  ears = "cat" },
	Panda        = { name = "Panda",         rarity = "Epic",      boost = 2.5,  color = Color3.fromRGB(240, 240, 240), ears = "dog", eyeColor = Color3.fromRGB(20, 20, 20) },
	GoldUnicorn  = { name = "Golden Unicorn",rarity = "Legendary", boost = 8,    color = Color3.fromRGB(255, 215, 0),   ears = "horn", sparkle = true },
	-- Candy Land
	GummyBear    = { name = "Gummy Bear",    rarity = "Common",    boost = 2,    color = Color3.fromRGB(255, 80, 80),   ears = "dog" },
	CupcakeCat   = { name = "Cupcake Cat",   rarity = "Uncommon",  boost = 3.5,  color = Color3.fromRGB(255, 180, 220), ears = "cat" },
	LolliDog     = { name = "Lolli Dog",     rarity = "Rare",      boost = 6,    color = Color3.fromRGB(120, 220, 255), ears = "dog" },
	CandyDragon  = { name = "Candy Dragon",  rarity = "Epic",      boost = 14,   color = Color3.fromRGB(255, 120, 200), ears = "wings" },
	CottonUnicorn= { name = "Cotton Unicorn",rarity = "Legendary", boost = 40,   color = Color3.fromRGB(255, 200, 250), ears = "horn", sparkle = true },
	-- Cloud Kingdom
	CloudPuppy   = { name = "Cloud Puppy",   rarity = "Common",    boost = 12,   color = Color3.fromRGB(235, 245, 255), ears = "dog" },
	SkyOwl       = { name = "Sky Owl",       rarity = "Uncommon",  boost = 20,   color = Color3.fromRGB(150, 190, 255), ears = "wings" },
	RainbowFox   = { name = "Rainbow Fox",   rarity = "Rare",      boost = 38,   color = Color3.fromRGB(255, 140, 90),  ears = "cat", rainbow = true },
	AngelCat     = { name = "Angel Cat",     rarity = "Epic",      boost = 90,   color = Color3.fromRGB(255, 255, 230), ears = "wings" },
	StormDragon  = { name = "Storm Dragon",  rarity = "Legendary", boost = 260,  color = Color3.fromRGB(80, 90, 200),   ears = "wings", sparkle = true },
	-- Space Station
	AlienBlob    = { name = "Alien Blob",    rarity = "Common",    boost = 110,  color = Color3.fromRGB(120, 255, 120), ears = "antenna" },
	RoboDog      = { name = "Robo Dog",      rarity = "Uncommon",  boost = 180,  color = Color3.fromRGB(170, 180, 190), ears = "antenna" },
	StarBunny    = { name = "Star Bunny",    rarity = "Rare",      boost = 350,  color = Color3.fromRGB(255, 240, 120), ears = "bunny" },
	CometPhoenix = { name = "Comet Phoenix", rarity = "Epic",      boost = 900,  color = Color3.fromRGB(255, 100, 40),  ears = "wings" },
	GalaxyDragon = { name = "Galaxy Dragon", rarity = "Legendary", boost = 3000, color = Color3.fromRGB(110, 60, 220),  ears = "wings", sparkle = true },
	-- Secret (from codes only)
	BubbleKing   = { name = "Bubble King",   rarity = "Mythic",    boost = 15,   color = Color3.fromRGB(130, 220, 255), ears = "horn", sparkle = true, rainbow = true },
}

-- Eggs: one per zone, chances are in percent and always shown to players
Config.Eggs = {
	{ zone = 1, name = "Meadow Egg", price = 50,      color = Color3.fromRGB(140, 220, 110),
		pets = { { "Kitty", 50 }, { "Puppy", 30 }, { "Bunny", 14 }, { "Fox", 5 }, { "Panda", 0.9 }, { "GoldUnicorn", 0.1 } } },
	{ zone = 2, name = "Candy Egg",  price = 1500,    color = Color3.fromRGB(255, 150, 210),
		pets = { { "GummyBear", 50 }, { "CupcakeCat", 32 }, { "LolliDog", 13 }, { "CandyDragon", 4.9 }, { "CottonUnicorn", 0.1 } } },
	{ zone = 3, name = "Cloud Egg",  price = 40000,   color = Color3.fromRGB(220, 235, 255),
		pets = { { "CloudPuppy", 50 }, { "SkyOwl", 32 }, { "RainbowFox", 13 }, { "AngelCat", 4.9 }, { "StormDragon", 0.1 } } },
	{ zone = 4, name = "Space Egg",  price = 1500000, color = Color3.fromRGB(120, 80, 220),
		pets = { { "AlienBlob", 50 }, { "RoboDog", 32 }, { "StarBunny", 13 }, { "CometPhoenix", 4.9 }, { "GalaxyDragon", 0.1 } } },
}

-- Zones: standing in a zone multiplies every blow
Config.Zones = {
	{ name = "Sunny Meadow",  mult = 1,  price = 0,       ground = Color3.fromRGB(110, 200, 70),  accent = Color3.fromRGB(255, 230, 90) },
	{ name = "Candy Land",    mult = 3,  price = 2500,    ground = Color3.fromRGB(255, 175, 215), accent = Color3.fromRGB(255, 90, 150) },
	{ name = "Cloud Kingdom", mult = 8,  price = 75000,   ground = Color3.fromRGB(240, 246, 255), accent = Color3.fromRGB(150, 200, 255) },
	{ name = "Space Station", mult = 25, price = 2500000, ground = Color3.fromRGB(60, 40, 110),    accent = Color3.fromRGB(80, 255, 230) },
}

-- Rebirth: start over (keep pets and zones) for a permanent multiplier
Config.REBIRTH_BASE_PRICE = 150000
Config.REBIRTH_PRICE_GROWTH = 3

-- Codes: share them on social media / Discord / in the game description.
-- Keys must be UPPERCASE.
Config.Codes = {
	BUBBLES   = { coins = 250 },
	POP       = { coins = 500 },
	FRIENDS   = { coins = 1000 },
	BUBBLEKING= { pet = "BubbleKing" },
}

-- Daily reward: coins * day of streak (max 7) * (1 + rebirths)
Config.DAILY_BASE = 100

-- Optional sounds (leave "" to disable). These are sounds that ship with Roblox.
Config.Sounds = {
	Blow = "rbxasset://sounds/electronicpingshort.wav",
	Click = "rbxasset://sounds/button.wav",
}

return Config
