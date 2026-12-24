-- Snipe for Monsters :: shared game data (v2). Every index is 1-based.
-- Pet = { id: number, s: speciesIndex(1..144), z: sizeIndex(1..8), m: mutationIndex(1..6) }
-- s = (biome-1)*Config.SpeciesPerBiome + slot

local Config = {}

Config.Version = 2
Config.MaxPlayers = 6
Config.LuckyN = 200         -- v9d: every 200 snipes (hits) = one FREE Lucky Snipe charge (x3 luck)
Config.BagMax = 60
Config.SellSeconds = 60     -- sell price = income/s * SellSeconds
Config.ShotCooldown = 0.35
Config.CatchMinGap = 2      -- server-side min seconds between two CATCHES (bullet cam + dice + walk back take longer; stops auto-shoot cheats)
Config.TrainMinGap = 0.1    -- server-side min seconds between accepted training hits
Config.TrainAutoGap = 0.45  -- client auto-fire gap while training
Config.WildPerBiome = 8   -- SHARED herd: per biome for the whole server (v7: TWO per tunnel row, see Config.CaveRowZ)
Config.TunnelRows = 4     -- v7: tunnel rows per biome (each row = an opening in BOTH lane walls); 2 wilds share a row
-- v6 SCOPE TRAVEL (SPEC6): zoom = the scope camera DOLLIES down the lane centre, it is not a telephoto.
-- slider 0 = camera at the lane start (z = startZ, low); slider 1 = camera `ahead` studs before the far end of
-- the furthest biome the player has range for (where the MAX RANGE marker stands). Constant FOV.
Config.ScopeTravel = {
	startZ = -3,        -- camera z at zoom 0 (v7e: just past the ledge, over the lane)
	height0 = 13,       -- camera Y at zoom 0 (floor top is Y 0)
	height1 = 11,       -- camera Y at full travel
	ahead = 70,         -- at full travel the camera stops this far before the max-range point
	fov = 62,           -- constant scope FOV (guns may tighten it slightly, see gunFovMin)
	gunFovMin = 48,     -- best gun's FOV at full travel
	speed = 0.55,       -- slider fraction per second while W/S held (camera glides, ~smooth lerp)
	auto = true,        -- v17: aiming flies the scope out to the furthest biome your Range reaches (false = start at the lane head)
	autoBack = 14,      -- ... and stops this many studs before that biome's first row, so the whole biome is in view
}
Config.WildRespawn = 2.5
-- v20.6: monsters are easier to hit than they look: a shot next to one counts while the crosshair is inside its size x grow
-- plus px screen pixels (far monsters are tiny; touch gets more). grow = 1, px = 0 -> only exact hits
Config.HitEasy = { grow = 1.5, px = 26, touchPx = 38 }
Config.ChestBoostSeconds = 1800 -- v20.3: daily chest = 30 minutes of 2x ...
Config.ChestLucky = 1           -- ... and this many Lucky Snipes
Config.ChestCooldown = 86400 -- v20.2: the free chest opens once a day; it resets together with the daily quests
Config.IndexBonus = 0.15    -- +15% cash per completed biome
Config.OfflineRate = 0.5
Config.OfflineCapSeconds = 8 * 3600
Config.StartCap = 8
Config.SpeciesPerBiome = 8
Config.MaxDice = 8

local hex = Color3.fromHex

----------------------------------------------------------------------------
-- Rarities (12). weight = spawn weight inside a biome (relative), mult = income multiplier.
-- glow = UI/model should glow. color2 = gradient end (Cosmic/Eternal). stroke = text stroke override.
----------------------------------------------------------------------------
Config.Rarities = {
	{ name = "Common",    color = hex("b5b5b5"), weight = 50,    mult = 1,     glow = false },
	{ name = "Uncommon",  color = hex("5bd85b"), weight = 25,    mult = 2,     glow = false },
	{ name = "Rare",      color = hex("3aa0ff"), weight = 12,    mult = 5,     glow = false },
	{ name = "Epic",      color = hex("a64dff"), weight = 6,     mult = 12,    glow = false },
	{ name = "Legendary", color = hex("ffc21a"), weight = 3,     mult = 30,    glow = true },
	{ name = "Mythic",    color = hex("ff3b5c"), weight = 1.2,   mult = 80,    glow = true },
	{ name = "Secret",    color = hex("1a1a1a"), weight = 0.5,   mult = 220,   glow = true, stroke = hex("ffffff") },
	{ name = "Ancient",   color = hex("c8a26b"), weight = 0.2,   mult = 600,   glow = true },
	{ name = "Divine",    color = hex("fff4b0"), weight = 0.08,  mult = 1600,  glow = true },
	{ name = "Ethereal",  color = hex("7df9ff"), weight = 0.03,  mult = 4500,  glow = true },
	{ name = "Cosmic",    color = hex("6b2bff"), weight = 0.012, mult = 12000, glow = true, color2 = hex("ff2bd6") },
	{ name = "Eternal",   color = hex("ffffff"), weight = 0.005, mult = 35000, glow = true, color2 = hex("ff5fd0"), rainbow = true },
}

-- odds = base "1 in N" chance before luck
Config.Sizes = {
	{ name = "Normal",   mult = 1,  odds = 1,     scale = 1.00 },
	{ name = "Big",      mult = 2,  odds = 10,    scale = 1.18 },
	{ name = "Large",    mult = 3,  odds = 40,    scale = 1.30 },
	{ name = "Huge",     mult = 5,  odds = 150,   scale = 1.45 },
	{ name = "Massive",  mult = 10, odds = 700,   scale = 1.65 },
	{ name = "Gigantic", mult = 20, odds = 3500,  scale = 1.85 },
	{ name = "Colossal", mult = 30, odds = 15000, scale = 2.05 },
	{ name = "Titanic",  mult = 40, odds = 80000, scale = 2.30 },
}

-- Income stacks ADDITIVELY with size: income * (size.mult + mutation.mult - 1)
Config.Mutations = {
	{ name = "Normal",  mult = 1,   odds = 1,    color = hex("ffffff") },
	{ name = "Silver",  mult = 1.5, odds = 12,   color = hex("dfe7ee") },
	{ name = "Gold",    mult = 3,   odds = 50,   color = hex("ffc93a") },
	{ name = "Ruby",    mult = 5,   odds = 200,  color = hex("ff1f5a") },
	{ name = "Rainbow", mult = 10,  odds = 1000, color = hex("ff5fd0") }, -- color cycles at runtime
	{ name = "Frost",   mult = 15,  odds = 6000, color = hex("8fe3ff") }, -- boosted during Blizzard
}

Config.Dice = {
	{ name = "Normal",  min = 1, color = hex("ffffff"), pip = hex("16161d") },
	{ name = "Golden",  min = 2, color = hex("ffd23a"), pip = hex("16161d") },
	{ name = "Rainbow", min = 3, color = hex("ff7ad9"), pip = hex("16161d") },
	{ name = "Void",    min = 4, color = hex("2a0b4a"), pip = hex("e8d4ff") },
	{ name = "Glitch",  min = 5, color = hex("00b36b"), pip = hex("d9fff0") },
}

----------------------------------------------------------------------------
-- v16 LADDER: gun, dummy and pen prices + zone ranges are tuned TOGETHER with tests/balance (run.sh sim): a sensible player
-- finds something new at least about every 45-60 min of play, zone 17 after ~20 h, zone 18 after ~27 h, the last gun after
-- ~43 h. Changing one number moves all the others: rerun the simulation.
-- Blasters (21). dice = LIST of Config.Dice indices (best first), e.g. {2,2,1}.
-- Derived: diceCount = #dice, diceType = highest die type in the set (v1 compatibility).
-- scope: no-scope guns zoom 3; scoped 8..40. rarity = Config.Rarities index.
----------------------------------------------------------------------------
local N, G, RB = 1, 2, 3
local function dset(nG: number, nN: number, nR: number?): { number }
	local t = {}
	for _ = 1, (nR or 0) do table.insert(t, RB) end
	for _ = 1, nG do table.insert(t, G) end
	for _ = 1, nN do table.insert(t, N) end
	return t
end
Config.Guns = {
	{ name = "Pip Popper",      cost = 0,      dice = dset(0, 1),    rarity = 1,  color = hex("3aa0ff") },
	{ name = "Goo Slinger",     cost = 30,     dice = dset(1, 0),    rarity = 1,  color = hex("8fdc3a") },
	{ name = "Boomblob",        cost = 2e3,    dice = dset(1, 1),    rarity = 1,  color = hex("ff8a3a") },
	{ name = "Hayloader",       cost = 40e3,   dice = dset(2, 0),    rarity = 1,  color = hex("d9a066") },
	{ name = "Clawshot",        cost = 2.5e6,  dice = dset(2, 1),    rarity = 2,  color = hex("5bd85b") },
	{ name = "Thornscope",      cost = 140e6,  dice = dset(3, 0),    rarity = 2,  color = hex("3f8f3a") },
	{ name = "Spinecracker",    cost = 9e9,   dice = dset(3, 1),    rarity = 2,  color = hex("c4e538") },
	{ name = "Tuskhorn",        cost = 200e9,  dice = dset(4, 0),    rarity = 2,  color = hex("f2e6c9") },
	{ name = "Tidal Bubbler",   cost = 6.5e12,    dice = dset(4, 1),    rarity = 3,  color = hex("5ee0ff") },
	{ name = "Frostbite Fang",  cost = 90e12,   dice = dset(5, 0),    rarity = 3,  color = hex("9fd8ff") },
	{ name = "Thunderpuff",     cost = 180e12,  dice = dset(5, 1),    rarity = 3,  color = hex("ffe14d") },
	{ name = "Toxic Stinger",   cost = 4e15,   dice = dset(6, 0),    rarity = 4,  color = hex("39ff6a") },
	{ name = "Hexwisp",         cost = 50e15,  dice = dset(6, 1),    rarity = 4,  color = hex("a64dff") },
	{ name = "Turbo Zapper",    cost = 1e18, dice = dset(7, 0),    rarity = 4,  color = hex("00f0ff") },
	{ name = "Magma Muncher",   cost = 4.5e18,   dice = dset(7, 1),    rarity = 5,  color = hex("ff5a1f") },
	{ name = "Solar Lance",     cost = 70e18,  dice = dset(8, 0),    rarity = 5,  color = hex("ffc21a") },
	{ name = "Blazewing",       cost = 320e18, dice = dset(7, 0, 1), rarity = 5,  color = hex("ff3d2e") },
	{ name = "Wyrmspitter",     cost = 750e18, dice = dset(6, 0, 2), rarity = 6,  color = hex("d11f1f") },
	{ name = "Void Gobbler",    cost = 13e21,   dice = dset(5, 0, 3), rarity = 6,  color = hex("5a2bd6") },
	{ name = "Moonmaw",         cost = 500e21,  dice = dset(4, 0, 4), rarity = 6,  color = hex("c9a6ff") },
	{ name = "Saucer Snatcher", cost = 1.3e24, dice = dset(3, 0, 5), rarity = 11, color = hex("6bff8f") },
}
for i, g in ipairs(Config.Guns) do
	g.scope = i >= 6
	g.zoom = if g.scope then math.floor(8 + (i - 6) * 32 / 15 + 0.5) else 3
	g.diceCount = #g.dice
	local best = 1
	for _, d in ipairs(g.dice) do best = math.max(best, d) end
	g.diceType = best
end

-- copy of a gun's dice type list
function Config.GunDice(g: number): { number }
	local gun = Config.Guns[g] or Config.Guns[1]
	return table.clone(gun.dice)
end

----------------------------------------------------------------------------
-- Training dummies (23). gain = range per hit (before multipliers).
----------------------------------------------------------------------------
local Mat = Enum.Material
Config.Dummies = {
	{ name = "Wood",     gain = 1,     cost = 0,      color = hex("9b6a3c"), material = Mat.WoodPlanks },
	{ name = "Straw",    gain = 2,     cost = 1.5e3,  color = hex("e8c46a"), material = Mat.Fabric },
	{ name = "Stone",    gain = 5,     cost = 7e3,    color = hex("9aa3ad"), material = Mat.Slate },
	{ name = "Cactus",   gain = 10,    cost = 400e3,   color = hex("4fae4a"), material = Mat.Grass },
	{ name = "Knight",   gain = 15,    cost = 25e6,   color = hex("b8c2cc"), material = Mat.DiamondPlate },
	{ name = "Pirate",   gain = 25,    cost = 1.5e9,  color = hex("7a4a2a"), material = Mat.Wood },
	{ name = "Gold",     gain = 50,    cost = 9e9,    color = hex("ffc93a"), material = Mat.Foil },
	{ name = "Candy",    gain = 100,   cost = 40e9,    color = hex("ff8fc8"), material = Mat.SmoothPlastic },
	{ name = "Ice",      gain = 150,   cost = 400e9,   color = hex("bfe9ff"), material = Mat.Ice },
	{ name = "Coral",    gain = 250,   cost = 3.2e12,   color = hex("ff7a8a"), material = Mat.Plastic },
	{ name = "Zappy",    gain = 600,   cost = 9e12,  color = hex("ffe600"), material = Mat.Neon },
	{ name = "Tiki",     gain = 1.5e3, cost = 120e12,    color = hex("b5733a"), material = Mat.Wood },
	{ name = "Obsidian", gain = 4e3,   cost = 320e12,    color = hex("2a2233"), material = Mat.Basalt },
	{ name = "Pumpkin",  gain = 10e3,  cost = 2.5e15,   color = hex("ff8c1a"), material = Mat.SmoothPlastic },
	{ name = "Fire",     gain = 25e3,  cost = 30e15,   color = hex("ff4a1f"), material = Mat.CrackedLava },
	{ name = "Samurai",  gain = 60e3,  cost = 90e15,  color = hex("e8e8e8"), material = Mat.Fabric },
	{ name = "Robot",    gain = 150e3, cost = 750e15,   color = hex("8a9bb0"), material = Mat.Metal },
	{ name = "Crystal",  gain = 400e3, cost = 1.2e18,   color = hex("7fe0ff"), material = Mat.Glass },
	{ name = "Toxic",    gain = 1e6,   cost = 7.5e18,  color = hex("6bff3a"), material = Mat.Neon },
	{ name = "Space",    gain = 2.5e6, cost = 40e18,  color = hex("2b3a7a"), material = Mat.Glass },
	{ name = "Dragon",   gain = 7e6,   cost = 100e18, color = hex("c4223a"), material = Mat.Slate },
	{ name = "Galaxy",   gain = 20e6,  cost = 500e18,   color = hex("7a3cff"), material = Mat.Neon },
	{ name = "Void",     gain = 60e6,  cost = 900e18,   color = hex("1a0b2e"), material = Mat.ForceField },
}

-- { newCap, cost }
Config.Caps = { { 10, 20e3 }, { 12, 2.2e9 }, { 14, 18e12 }, { 16, 140e15 }, { 18, 100e18 } }

Config.Codes = {
	-- cash = fixed amount, or income x seconds when that is more; lucky = Lucky Snipes; boost = seconds of 2x
	-- ends = os.time after which a code stops working (leave it out: never). To retire a code set ends, do not delete the line.
	MONSTERS = { desc = "$1,000 cash", cash = 1000 },
	LUCKY = { desc = "a charged Lucky Snipe", lucky = 1 },
	BOOST = { desc = "2X boost for 5 minutes", boost = 300 },
	-- v24
	SNIPER = { desc = "10 minutes of cash", cash = 2500, seconds = 600 },
	BOSSFIGHT = { desc = "2 Lucky Snipes", lucky = 2 },
	SPOOKY = { desc = "2X boost for 15 minutes", boost = 900 },
	WELCOME = { desc = "a Lucky Snipe + 2X boost for 10 minutes", lucky = 1, boost = 600 },
	KRAMPUS = { desc = "100 candy canes", candy = 100, ends = 1799643600 }, -- v25.2 winter event, stops with it (= Config.Event.to)
}

-- v24 LOGIN STREAK (Server/RewardService.luau): seven days, a missed day starts again at day 1
Config.Streak = {
	{ kind = "cash", seconds = 300, min = 200 },
	{ kind = "boost", seconds = 600 },
	{ kind = "lucky", n = 1 },
	{ kind = "cash", seconds = 900, min = 1000 },
	{ kind = "boost", seconds = 1200 },
	{ kind = "lucky", n = 2 },
	{ kind = "egg", egg = "Rainbow", n = 1 },
}

-- v24 GROUP GIFT: once, for members of the Roblox group. 0 = the group that owns the game (no group: the gift is hidden)
Config.GroupId = 0
Config.GroupGift = { { kind = "lucky", n = 3 }, { kind = "cash", seconds = 900, min = 1000 } }

-- v24 BADGES: make them on the Creator Hub (the game > Engagement > Badges), then paste each id here. Pictures: research/art/badges
Config.Badges = {
	{ key = "catch", id = 0, name = "First Catch", desc = "Catch your first monster." },
	{ key = "boss", id = 0, name = "Boss Slayer", desc = "Help beat a weekly boss." },
	{ key = "zone", id = 0, name = "Zone Master", desc = "Find every monster in one zone." },
	{ key = "void", id = 0, name = "Into the Void", desc = "Reach Cosmic Void, the last zone." },
	{ key = "streak", id = 0, name = "7 Days Strong", desc = "Claim your reward 7 days in a row." },
}

-- v24: the one "like and favorite" card: after `played` seconds in this visit and a best catch of 1 in `odds` or rarer
Config.LikeCard = { played = 480, odds = 1000, show = 12 }

-- luck tag on the catch card: highest entry whose odds <= Config.Odds(pet)
Config.LuckTags = {
	{ odds = 100,   text = "NICE LUCK!",    color = hex("5bd85b") },
	{ odds = 1000,  text = "AMAZING LUCK!", color = hex("ff9a1a") },
	{ odds = 10000, text = "INSANE LUCK!",  color = hex("ff2b4a") },
}
function Config.LuckTag(odds: number)
	local best = nil
	for _, t in ipairs(Config.LuckTags) do
		if odds >= t.odds then best = t end
	end
	return best
end

-- server-wide "X caught a ..." banner when Config.Odds(pet) >= minOdds
Config.Announce = { minOdds = 5000 }

-- free "2X TRAIN 5 MIN FREE!"
-- v5: while TRAINING, the purple x2 bubble pops up every popupEvery seconds (random in range) and stays
-- popupShow seconds; tapping it gives x2 range for `seconds`. Server refuses claims closer than `cooldown` apart.
Config.Train2x = { seconds = 15, cooldown = 8, popupEvery = { 10, 15 }, popupShow = { 4, 5 } }

-- weather events, alternating every `every` seconds
Config.Events = {
	every = 1800,
	list = {
		{ id = "GoldenSun", name = "GOLDEN SUN", seconds = 300, cash = 2, color = hex("ffc21a") },
		{ id = "Blizzard",  name = "BLIZZARD",   seconds = 300, frostLuck = 5, color = hex("8fe3ff") },
	},
}

-- Daily bounties: 3 quests per day (reset at os.time day boundary), 1 free reroll each.
-- text is a string.format pattern. Args by kind:
--   catch(goal) | catchRarity(goal, rarityName) | train(goal) | earn(Config.Money(goal))
--   mutation(goal) | size(goal, sizeName)
-- goal = base (catch/catchRarity/train/mutation/size), or base * player income/s for "earn"
-- (fallback earnMin when income is tiny). catchRarity/size use the `rarity`/`size` minimum
-- (server may raise rarity to the best rarity of the player's highest unlocked biome - 2).
Config.Quests = {
	count = 3,
	rerolls = 1,
	resetSeconds = 86400,
	templates = {
		{ id = "catch",    text = "Catch %d monsters",              kind = "catch",       base = 10 },
		{ id = "rarity",   text = "Catch %d %s or better monsters", kind = "catchRarity", base = 3, rarity = 3 },
		{ id = "train",    text = "Hit the dummy %d times",         kind = "train",       base = 150 },
		{ id = "earn",     text = "Earn %s cash",                   kind = "earn",        base = 600, earnMin = 500 },
		{ id = "mutation", text = "Catch %d mutated monsters",      kind = "mutation",    base = 2 },
		{ id = "size",     text = "Catch %d %s or bigger monsters", kind = "size",        base = 2, size = 4 },
	},
	-- reward n unlocks when questsDone >= n
	rewards = {
		{ kind = "cash",  seconds = 600, text = "CASH",     color = hex("5bd85b") }, -- 10 min of income
		{ kind = "boost", seconds = 600, text = "2X RANGE", color = hex("a64dff") }, -- 10 min 2x training
		{ kind = "egg",                  text = "EGG",      color = hex("ffc21a") }, -- random monster
	},
}

----------------------------------------------------------------------------
-- Biomes (18). Ranges follow the research ladder. prop = decoration set (see Config.PropTypes).
-- floor (optional, v18) = exact lane floor colour; without it Decor and Grade derive the floor from ground.
-- palette = 8 colours, one per species slot. rarities = rarity index per slot.
----------------------------------------------------------------------------
Config.Biomes = {
	{ name = "Mossy Meadow",    range = 0,     ground = "5ec43c", floor = "5cab3c", path = "8fd65a", groundMat = Mat.Grass,         pathMat = Mat.Ground,        prop = "tree",
	  rarities = { 1, 1, 1, 2, 2, 2, 3, 3 },
	  palette = { "9be15d", "ffd23f", "ff8fb1", "6ec6ff", "7be07a", "b47cff", "ffe9a8", "3dffb0" },
	  species = { "Blobbit", "Sproutle", "Puffpaw", "Hopgrub", "Clovercub", "Mossmaw", "Dandelurk", "Clovergeist" } },
	{ name = "Mushroom Woods",  range = 25,    ground = "3f8f3a", path = "9a7652", groundMat = Mat.LeafyGrass,    pathMat = Mat.Mud,           prop = "shroom",
	  rarities = { 1, 1, 2, 2, 2, 3, 3, 4 },
	  palette = { "d9a066", "ff5c5c", "f2e6c9", "ffb347", "9c6bff", "4fd1c5", "7dfcff", "ff3df2" },
	  species = { "Capling", "Sporepuff", "Shroomster", "Toadstoolie", "Truffle Troll", "Morelbeast", "Glowcap Golem", "Mycelord" } },
	{ name = "Jelly Jungle",    range = 750,   ground = "2f9e44", path = "a8743f", groundMat = Mat.LeafyGrass,    pathMat = Mat.Ground,        prop = "jungle",
	  rarities = { 1, 2, 2, 2, 3, 3, 4, 4 },
	  palette = { "ff7ad9", "5fd35f", "7fd8ff", "c98b4f", "ffe14d", "e0772e", "ff4f8b", "38e0c0" },
	  species = { "Jellybub", "Vineling", "Wobblewump", "Cocoboing", "Bananaconda", "Totem Tot", "Jigglefang", "Gelatitan" } },
	{ name = "Slime Swamp",     range = 4e3,   ground = "4a6b2f", path = "6b7f3a", groundMat = Mat.Mud,           pathMat = Mat.Ground,        prop = "bog",
	  rarities = { 2, 2, 2, 3, 3, 4, 4, 5 },
	  palette = { "8fdc3a", "6aa84f", "3fd9a8", "c4e538", "9be07a", "7d3cff", "b05cff", "00ff9c" },
	  species = { "Gloopy", "Bogsnort", "Ooze Pup", "Murkfin", "Croakoze", "Sludge Golem", "Bogwitch Blob", "Swamp Sovereign" } },
	{ name = "Candy Canyon",    range = 12e3,  ground = "ff9ccf", path = "ffd6ec", groundMat = Mat.SmoothPlastic, pathMat = Mat.SmoothPlastic, prop = "candy",
	  rarities = { 2, 2, 3, 3, 4, 4, 5, 5 },
	  palette = { "ff6fb5", "7fd8ff", "ffe066", "8b4a2b", "fff0f5", "b388ff", "ff1f6b", "ffb3e6" },
	  species = { "Gumdrop Gob", "Lollipup", "Taffy Toad", "Choco Chomper", "Marshmonster", "Sugar Wyrm", "Cotton Kraken", "Sprinkle Sphinx" } },
	{ name = "Dusty Dunes",     range = 30e3,  ground = "e8c47a", floor = "f0d9b8", path = "f2dca0", groundMat = Mat.Sand,          pathMat = Mat.Sandstone,     prop = "dune",
	  rarities = { 2, 3, 3, 4, 4, 5, 5, 6 },
	  palette = { "e0b070", "c98b4f", "7fbf5a", "d9c08a", "3fa9a0", "b58cff", "ff7b2e", "ffd700" },
	  species = { "Sandsnoot", "Dunehopper", "Cactoad", "Tumblebuddy", "Scarab Scamp", "Mirage Moth", "Dune Drakelet", "Sultan Sandwyrm" } },
	{ name = "Frostbite Peaks", range = 80e3, ground = "e8f4ff", floor = "8aa3c0", path = "bfe3ff", groundMat = Mat.Snow,          pathMat = Mat.Ice,           prop = "pine",
	  rarities = { 3, 3, 4, 4, 5, 5, 6, 6 },
	  palette = { "ffffff", "9fd8ff", "c8b6ff", "5aa9e6", "2f6bff", "e0f7ff", "7dffd8", "00e5ff" },
	  species = { "Snowpuff", "Icicle Imp", "Brrrbear", "Shiverfoot", "Glacier Gnasher", "Snowglobe Sprite", "Aurora Owlbear", "Blizzard Lord" } },
	{ name = "Bubble Lagoon",   range = 250e3, ground = "f2df9b", path = "5cc6e8", groundMat = Mat.Sand,          pathMat = Mat.Glass,         prop = "coral",
	  rarities = { 3, 4, 4, 5, 5, 6, 6, 7 },
	  palette = { "5ee0ff", "ff7a59", "ff9de2", "2fb39a", "fff1d6", "3a5bff", "ffd700", "1a2a4a" },
	  species = { "Bubblefin", "Coral Crab", "Squishtopus", "Reefjaw", "Shellybop", "Tide Serpent", "Abyss Angler", "Pearlmaw Titan" } },
	{ name = "Abyssal Trench",  range = 700e3, ground = "0f2a4a", floor = "2b6272", path = "1a3d66", groundMat = Mat.Slate,         pathMat = Mat.Sand,          prop = "kelp",
	  rarities = { 4, 4, 5, 5, 6, 6, 7, 7 },
	  palette = { "3fe0ff", "ffe14d", "8a5cff", "ff9ad5", "2fffb0", "4a6bff", "ff4f6b", "0b0b1f" },
	  species = { "Glowgulp", "Lanternbub", "Inkling Squib", "Pressure Puff", "Trenchtooth", "Gloomray", "Deepdweller", "Abyssal Hydrake" } },
	{ name = "Crystal Caverns", range = 4e6,  ground = "4b3f6b", path = "6c5a99", groundMat = Mat.Slate,         pathMat = Mat.Marble,        prop = "crystal",
	  rarities = { 4, 5, 5, 6, 6, 7, 7, 8 },
	  palette = { "9fe8ff", "ff9df5", "d0c2ff", "7a5cff", "c98b4f", "00ffd5", "fff4b0", "ffffff" },
	  species = { "Gemling", "Quartzy", "Shardback", "Amethyst Moth", "Geode Grub", "Prism Drake", "Opal Oracle", "Diamond Behemoth" } },
	{ name = "Toybox Carnival", range = 25e6,  ground = "ff5c5c", path = "fff0c2", groundMat = Mat.Fabric,        pathMat = Mat.WoodPlanks,    prop = "circus",
	  rarities = { 5, 5, 6, 6, 7, 7, 8, 8 },
	  palette = { "ffd23f", "ff4fd8", "fff4dc", "ff3b3b", "3aa0ff", "1a1a1a", "a64dff", "ffc21a" },
	  species = { "Windup Wobbler", "Jester Jelly", "Popcorn Poppet", "Balloon Bloop", "Tickettooth", "Ringleader Blob", "Stringlord", "Carousel Colossus" } },
	{ name = "Haunted Hollow",  range = 150e6, ground = "2f3a2a", floor = "5a5464", path = "4a4a3a", groundMat = Mat.Ground,        pathMat = Mat.Cobblestone,   prop = "haunt",
	  rarities = { 5, 6, 6, 7, 7, 8, 9, 9 },
	  palette = { "e8e8f0", "ff8c1a", "9b7bd6", "6b8f71", "ffe9a8", "48d1cc", "7cff4f", "d6c2ff" },
	  species = { "Boo Blob", "Pumpkid", "Wraithling", "Gravegnaw", "Candle Creep", "Phantom Stag", "Lich Wyrm", "Banshee Baroness" } },
	{ name = "Lava Lands",      range = 1.4e9, ground = "3a2522", floor = "704a3a", path = "5a3328", groundMat = Mat.Basalt,        pathMat = Mat.CrackedLava,   prop = "lava",
	  rarities = { 6, 6, 7, 7, 8, 8, 9, 9 },
	  palette = { "ff7b2e", "ff3d2e", "9a9a9a", "ffc12e", "2a2233", "d11f1f", "ffb070", "ffe14d" },
	  species = { "Emberkin", "Magmite", "Cinder Hound", "Scorch Beetle", "Obsidigon", "Inferno Rex", "Ashen Archon", "Volcanus" } },
	{ name = "Blossom Bluffs",  range = 6.5e9,   ground = "8fd18a", path = "f7d6e0", groundMat = Mat.Grass,         pathMat = Mat.Cobblestone,   prop = "blossom",
	  rarities = { 6, 7, 7, 8, 8, 9, 9, 10 },
	  palette = { "ffb7d5", "ff6b4a", "ff9a3a", "6b8f4a", "fff4dc", "c9a6ff", "7df9ff", "ff4f9a" },
	  species = { "Petalpuff", "Lanternling", "Koi Kappa", "Bonsai Brute", "Origami Ox", "Moonpetal Moth", "Spiritbloom Drake", "Blossom Empress" } },
	{ name = "Neon City",       range = 22e9,  ground = "1d1b2e", floor = "4a4874", path = "2c2a45", groundMat = Mat.Asphalt,       pathMat = Mat.Pavement,      prop = "neon",
	  rarities = { 7, 7, 8, 8, 9, 9, 10, 10 },
	  palette = { "00f0ff", "ff2bd6", "b6ff00", "ffe600", "ff8a00", "7b2bff", "7df9ff", "ff3355" },
	  species = { "Glitchbit", "Pixel Pup", "Synth Cat", "Laser Lynx", "Byte Beetle", "Mecha Kaiju", "Holo Hydra", "Neon Overlord" } },
	{ name = "Cloud Kingdom",   range = 180e9,  ground = "f4f8ff", floor = "ad9fb4", path = "ffe9a8", groundMat = Mat.SmoothPlastic, pathMat = Mat.Marble,        prop = "cloud",
	  rarities = { 7, 8, 8, 9, 9, 10, 10, 11 },
	  palette = { "ffffff", "bfe6ff", "ffe066", "ffb3d9", "c0c8ff", "8fb8ff", "fff4b0", "ffd700" },
	  species = { "Fluffling", "Zephyr Pup", "Thunder Ram", "Halo Owl", "Nimbus Knight", "Storm Griffin", "Sunbeam Seraph", "Sky Titan" } },
	{ name = "Rune Ruins",      range = 800e9, ground = "6b6f5a", floor = "46584c", path = "b8ad8a", groundMat = Mat.Slate,         pathMat = Mat.Limestone,     prop = "rune",
	  rarities = { 8, 8, 9, 9, 10, 10, 11, 11 },
	  palette = { "c8a26b", "8a8f7a", "fff4b0", "3fd9a8", "7df9ff", "a64dff", "ff4f6b", "ffc21a" },
	  species = { "Runeling", "Glyph Golem", "Obelisk Owl", "Sigil Snake", "Oracle Orb", "Tomebeast", "Arcane Wyrmlord", "Runeforged Colossus" } },
	{ name = "Cosmic Void",     range = 7.5e12,  ground = "150a2e", floor = "5a5680", path = "26124d", groundMat = Mat.Basalt,        pathMat = Mat.Glass,         prop = "void",
	  rarities = { 8, 9, 9, 10, 10, 11, 11, 12 },
	  palette = { "c9a6ff", "6ae3ff", "ff8ad8", "ffd86b", "6bff8f", "8a2be2", "2b1a4a", "ffffff" },
	  species = { "Stardust Sprite", "Nebula Newt", "Orbit Eel", "Comet Hound", "Quasar Quirk", "Galaxy Leviathan", "Singularity Slug", "Void Emperor" } },
}

-- zone ranges before v16: DataService lifts the range of older saves so nobody loses a zone they had
Config.OldRanges = { 0, 25, 750, 3e3, 15e3, 50e3, 200e3, 750e3, 2.5e6, 10e6, 40e6, 200e6, 750e6, 3e9, 15e9, 75e9, 300e9, 2e12 }
Config.Ladder = 2 -- saved with every profile; older saves (no number) get the lift once

-- every biome prop key (WORLD implements each). First 12 existed in v1.
Config.PropTypes = { "tree", "shroom", "bog", "candy", "pine", "coral", "crystal", "lava", "haunt", "cloud", "neon", "void",
	"jungle", "dune", "kelp", "circus", "blossom", "rune" }

----------------------------------------------------------------------------
-- Species table (144). s = (biome-1)*8 + slot
----------------------------------------------------------------------------
export type Species = {
	name: string, biome: number, slot: number, rarity: number, color: Color3, color2: Color3, income: number,
	feat: { body: number, eyes: number, top: number, extra: number, legs: number, pattern: number },
}
local function hash(str: string): number
	local h = 7
	for i = 1, #str do
		h = (h * 31 + string.byte(str, i)) % 2147483647
	end
	return h
end
-- round to 2 significant digits (3 when >= 100) so incomes read nicely
local function nice(x: number): number
	if x < 10 then return math.floor(x * 10 + 0.5) / 10 end
	local p = 10 ^ (math.floor(math.log10(x)) - (if x >= 100 then 2 else 1))
	return math.floor(x / p + 0.5) * p
end
Config.BiomeIncomeBase = 6
Config.BiomeIncomeStep = 4.37 -- per-biome income growth; Cosmic Void Eternal ~ 16Qa/s
Config.Species = {} :: { Species }
for b, biome in ipairs(Config.Biomes) do
	local seen = {}
	for slot, name in ipairs(biome.species) do
		local r = biome.rarities[slot]
		local c = hex(biome.palette[slot])
		local h, s, v = c:ToHSV()
		local c2 = Color3.fromHSV(h, s, math.max(0, v - (if s < 0.05 then 0.25 else 0.18)))
		local hv = hash(name)
		seen[r] = (seen[r] or 0) + 1
		local body = hv % 5
		-- body: 0 box, 1 tall box, 2 round, 3 wide/low, 4 long quadruped
		-- eyes: 0 two, 1 cyclops, 2 three, 3 big sleepy/cute
		-- top: 0 none, 1 ears, 2 horns, 3 antenna, 4 spikes, 5 crest/fin, 6 leaf/sprout
		-- extra: 0 none, 1 tail, 2 wings, 3 spots, 4 tusks/fangs, 5 shell/backplate
		-- legs: 0 two, 1 four, 2 six/no-legs-floaty  (body 4 always four legs)
		-- pattern: 0 none, 1 stripes, 2 belly, 3 two-tone
		local legs = (hv // 4096) % 3
		if body == 4 then legs = 1 end
		table.insert(Config.Species, {
			name = name, biome = b, slot = slot, rarity = r, color = c, color2 = c2,
			income = nice(Config.BiomeIncomeBase * Config.BiomeIncomeStep ^ (b - 1) * Config.Rarities[r].mult * 1.4 ^ (seen[r] - 1)),
			feat = {
				body = body,
				eyes = (hv // 5) % 4,
				top = (hv // 20) % 7,
				extra = (hv // 140) % 6,
				legs = legs,
				pattern = (hv // 840) % 4,
			},
		})
	end
end

----------------------------------------------------------------------------
-- v25 SEASON EVENT (Server/EventService.luau, Client/Winter.luau, UI/PanelEvent.luau). Its monsters are species 145+: in no zone
-- and not in the 144 of the Index. They belong to every zone: caught in zone b they earn `like` x the zone's monster in `slot`
-- (stored as pet.x, see Config.EventX). NEVER remove or reorder them once players have some; the next event adds its own behind.
----------------------------------------------------------------------------
Config.Event = {
	id = "winter26", name = "Nightmare Winter", short = "WINTER",
	from = 1798002000, -- Dec 23, 2026 00:00 New York
	to = 1799643600,   -- Jan 11, 2027 00:00 New York
	newYear = 1798779600, -- Jan 1, 2027 00:00 New York
	first = 145, count = 6, boss = 150,
	chance = 0.16,     -- part of the monsters in the lane that are event monsters
	monsters = {
		{ name = "Snowfang",    rarity = 3, color = "dcecff", slot = 4, like = 1.2, weight = 40, feat = { body = 0, eyes = 3, top = 1, extra = 1, legs = 1, pattern = 2 } },
		{ name = "Gingerghoul", rarity = 4, color = "a8602a", slot = 5, like = 1.2, weight = 25, feat = { body = 1, eyes = 0, top = 0, extra = 3, legs = 0, pattern = 0 } },
		{ name = "Giftmaw",     rarity = 4, color = "7a2bd0", slot = 5, like = 1.5, weight = 20, feat = { body = 0, eyes = 2, top = 3, extra = 0, legs = 0, pattern = 1 } },
		{ name = "Deadnose",    rarity = 5, color = "6b4a33", slot = 6, like = 1.3, weight = 10, feat = { body = 4, eyes = 3, top = 2, extra = 1, legs = 1, pattern = 0 } },
		{ name = "Crackjaw",    rarity = 6, color = "1d3fa8", slot = 7, like = 1.3, weight = 5, feat = { body = 1, eyes = 3, top = 4, extra = 0, legs = 0, pattern = 3 } },
		{ name = "Krampus",     rarity = 7, color = "8c1a22", slot = 8, like = 1.5, weight = 0, feat = { body = 0, eyes = 3, top = 2, extra = 5, legs = 0, pattern = 2 } }, -- only from beating the boss
	},
	candy = 1, candyOf = { 3, 5, 6, 10, 20, 0 }, candyBoss = 25, -- every catch / + for an event monster / Krampus
	shop = {
		{ key = "lucky", name = "Lucky Snipe",  kind = "lucky",   n = 1, price = 60 },
		{ key = "boost", name = "2x 15 min",    kind = "boost",   seconds = 900, price = 80 },
		{ key = "tag",   name = "Name Tag",     kind = "tag",     tag = "FROST", price = 250, max = 1 },
		{ key = "gift",  name = "Frozen Gift",  kind = "monster", z = 3, m = 6, price = 500, max = 5 }, -- a random event monster, Large and Frost
		{ key = "egg",   name = "Monster Egg",  kind = "egg",     egg = "Scaled", price = 2500, daily = true }, -- user: a grind, one a day
	},
}
for i, e in ipairs(Config.Event.monsters) do
	local c = hex(e.color)
	table.insert(Config.Species, { name = e.name, biome = 1, slot = i, rarity = e.rarity, color = c, color2 = c:Lerp(Color3.new(0, 0, 0), 0.25), event = true,
		income = 1, feat = e.feat } :: any)
end
function Config.EventOn(t: number): boolean return t >= Config.Event.from and t < Config.Event.to end
-- income factor (pet.x) of event monster s caught in zone b
function Config.EventX(s: number, b: number): number
	local e = Config.Event.monsters[s - Config.Event.first + 1]
	return math.max(1, Config.Species[(b - 1) * Config.SpeciesPerBiome + e.slot].income * e.like / Config.Species[s].income)
end
function Config.RollEventSpecies(rng: Random?): number
	local total = 0
	for _, e in ipairs(Config.Event.monsters) do total += e.weight end
	local x = (if rng then rng:NextNumber() else math.random()) * total
	for i, e in ipairs(Config.Event.monsters) do
		x -= e.weight
		if x < 0 then return Config.Event.first + i - 1 end
	end
	return Config.Event.first
end

-- v26 MINI GAMES on the training screen (UI/MiniGames.luau, Server/MiniService.luau). stars = score for 1 / 2 / 3 stars,
-- rate = most points a second a score may have (cheat guard), hits = prize in dummy hits for 0 / 1 / 2 / 3 stars.
-- (auto training = 2.2 hits a second, so three stars in 30 s are worth about as much as the training itself)
Config.Mini = {
	minSeconds = 5, perSecond = 2, hits = { 5, 15, 30, 60 },
	games = {
		{ id = "whack",  name = "Whack-a-Monster", help = "Tap monsters, no bombs!", secs = 30, stars = { 14, 25, 35 }, rate = 2.5, color = "green" },
		{ id = "run",    name = "Monster Run",     help = "Tap to jump!",            secs = 45, stars = { 8, 18, 30 },  rate = 1.3, color = "cyan" },
		{ id = "memory", name = "Memory Match",    help = "Find the pairs!",         secs = 45, stars = { 4, 8, 13 },   rate = 1.5, color = "purple" },
		{ id = "catch",  name = "Egg Catch",       help = "Catch eggs, no bombs!",   secs = 30, stars = { 15, 30, 43 }, rate = 5,   color = "gold" },
	},
}
Config.MiniById = {} :: { [any]: any }
for _, g in ipairs(Config.Mini.games) do Config.MiniById[g.id] = g end

-- total spawn weight of each biome (for odds)
Config.BiomeWeight = {}
for b, biome in ipairs(Config.Biomes) do
	local t = 0
	for _, r in ipairs(biome.rarities) do t += Config.Rarities[r].weight end
	Config.BiomeWeight[b] = t
end

-- v1 save migration: v1 species index (1..72, 6 per biome) -> v2 species index (by name)
local V1_NAMES = {
	"Blobbit", "Sproutle", "Puffpaw", "Hopgrub", "Mossmaw", "Clovergeist",
	"Capling", "Sporepuff", "Shroomster", "Truffle Troll", "Morelbeast", "Mycelord",
	"Gloopy", "Bogsnort", "Ooze Pup", "Murkfin", "Sludge Golem", "Swamp Sovereign",
	"Gumdrop Gob", "Lollipup", "Taffy Toad", "Choco Chomper", "Sugar Wyrm", "Cotton Kraken",
	"Snowpuff", "Icicle Imp", "Brrrbear", "Shiverfoot", "Glacier Gnasher", "Blizzard Lord", -- v1 "Frost Yeti" renamed
	"Bubblefin", "Coral Crab", "Squishtopus", "Reefjaw", "Tide Serpent", "Abyss Angler",
	"Gemling", "Quartzy", "Shardback", "Amethyst Moth", "Prism Drake", "Diamond Behemoth",
	"Emberkin", "Magmite", "Cinder Hound", "Scorch Beetle", "Inferno Rex", "Volcanus",
	"Boo Blob", "Pumpkid", "Wraithling", "Gravegnaw", "Phantom Stag", "Lich Wyrm",
	"Fluffling", "Zephyr Pup", "Thunder Ram", "Halo Owl", "Storm Griffin", "Sky Titan",
	"Glitchbit", "Pixel Pup", "Synth Cat", "Laser Lynx", "Mecha Kaiju", "Neon Overlord",
	"Stardust Sprite", "Nebula Newt", "Orbit Eel", "Comet Hound", "Galaxy Leviathan", "Void Emperor",
}
local byName = {}
for s, sp in ipairs(Config.Species) do byName[sp.name] = s end
function Config.ConvertV1Species(oldS: number): number
	local n = V1_NAMES[oldS]
	return (n and byName[n]) or 1
end

----------------------------------------------------------------------------
-- v12 3D MONSTER MESHES (Meshy -> Studio 3D Importer -> ReplicatedStorage.MonsterMeshes). See README
-- "3D monster meshes" and Shared/MonsterMeshes.luau. A species with an imported mesh is built from it
-- (static mesh, animated by code); every other species keeps the LEGO voxel model.
----------------------------------------------------------------------------
Config.UseMeshes = true -- false = always the voxel models (quick A/B switch)
-- The 18 hero species of the first Meshy round (one per biome: the biome's slot-8 "boss").
Config.MeshHeroes = { 8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88, 96, 104, 112, 120, 128, 136, 144 }
-- Asset ids of uploaded Models/Folders holding meshes (Studio: right-click the MonsterMeshes folder > Save to
-- Roblox). The server loads them at start into ReplicatedStorage.MonsterMeshes, so the meshes survive a re-pack
-- of the place file. Must be owned by the game's creator (InsertService rule). Example: { 1234567890 }.
Config.MeshPackAssetIds = {}
-- Default fix for EVERY mesh (e.g. yaw = 180 if all your imports walk backwards).
Config.MeshFixDefault = { yaw = 0 }
-- Per-species fixes, by species id: yaw (deg, turns the mesh so its face looks along -Z), pitch / roll (deg),
-- scale (x the automatic size), y (studs up / down after grounding), gait ("hop" | "waddle" | "float"),
-- crownZ (crown position along the body, -1 back .. 1 front, default 0.35) and crownY (fraction of the height,
-- default 1). The same keys can also be set as ATTRIBUTES on the imported model in Studio (Yaw, Pitch, Roll,
-- Scale, Y, Gait, CrownZ, CrownY); attributes win. Example: Config.MeshFix[8] = { yaw = 180, scale = 1.1 }
Config.MeshFix = {} :: { [number]: { [string]: any } }

-- v12 3D GUN AND DUMMY MESHES: ReplicatedStorage.GunMeshes / DummyMeshes, see README "3D gun and dummy meshes" and
-- Shared/GearMeshes.luau. Anything without a mesh keeps its block model.
Config.UseGearMeshes = true -- false = always the block guns and dummies
-- Saved mesh folders, loaded by the server at start (same rules as MeshPackAssetIds).
Config.GunMeshPackAssetIds = {}
Config.DummyMeshPackAssetIds = {}
-- Fix for ALL guns / dummies, then per index (Config.Guns / Config.Dummies order): yaw, pitch, roll (deg), scale,
-- y (studs up). Guns also: z (studs back), autoTurn (false = don't lay the longer side along the barrel) and
-- muzzleX / muzzleY / muzzleZ (studs added to the automatic barrel tip: right, up, back). The same keys work as
-- attributes on the imported model (Yaw, MuzzleY, ...); attributes win. Example: Config.GunMeshFix[2] = { yaw = 180 }
Config.GunMeshFixDefault = { yaw = 0 }
Config.GunMeshFix = {} :: { [number]: { [string]: any } }
Config.DummyMeshFixDefault = { yaw = 0 }
Config.DummyMeshFix = {} :: { [number]: { [string]: any } }

----------------------------------------------------------------------------
-- World layout (studs). Plot things use plot-local coords: origin = Config.PlotOrigin(i). The valley (lane)
-- is ONE shared world-space valley since v4 (see LaneHalfAt).
-- v5: plots are ROTATED (see PlotOrigin) — always use CFrame maths (origin * local). Canyon runs toward -Z.
-- Lane ground top is at Y = 0. Base plateau top is at Y = BaseY.
----------------------------------------------------------------------------
local Layout = {
	PlotSpacing = 140,
	BaseY = 12,
	BaseHalfWidth = 60,   -- plateau spans x -60..60
	BaseDepth = 120,      -- plateau spans z 0..120
	-- v5: ONE narrow shared canyon (like Snipe For Animals). World coords, x = 0 is the centre line.
	-- Floor top Y = 0 from z = LaneStart to LaneEndZ(); half-width LaneHalf everywhere (no funnel).
	-- The canyon HEAD (z = 0) has the shared SNIPING LEDGE (Config.SnipeSpot(i)); the six plots sit on the two
	-- rims beside the first stretch of the canyon (3 left facing +X, 3 right facing -X), see PlotOrigin.
	LaneHalf = 40,        -- canyon floor x -40..40
	MouthHalf = 40,       -- (v4 compat) no funnel any more
	FunnelLen = 1,        -- (v4 compat)
	WallTop = 34,         -- canyon walls climb to this height beyond the plot stretch
	RimY = 12,            -- plot plateau / head ledge top height
	HeadDepth = 44,       -- head plaza spans z 0..HeadDepth, x -HeadHalf..HeadHalf
	HeadHalf = 160,
	PlotRun = 74,         -- v9d: fenced plot width (local x -37..37 = PlotPitch: plots touch)
	PlotFirstZ = 0,       -- (v5 compat)
	PlotPitch = 74,       -- v9d (user: "plots a little smaller"; v9c 92): plots touch (one shared fence on each seam); centre x = (i - 3.5) * 74
	RowHalf = 226,        -- v9d: 3 * PlotPitch + 4 (outer plots' ground reaches the row ends)
	TrenchZ = 0,          -- v7e: NO front trench any more (user: no gap) - the hills/lane meet the ledge face at z = 0
	PlotDeep = 110,       -- v9d: plot plateau local z 0..70 + 3-tier back cliff 70..110 (plot-local; Decor's ROW_BACK = FrontGap + PlotDeep)
	FrontGap = 56,        -- v9 (v8 36): open grass between the ledge (world z 0..8) and each plot's front (plot origin z = FrontGap)
	SideMin = 64, SideMax = 110, -- legacy decoration band (v3 code); v4 uses LaneHalfAt
	LaneStart = 0,        -- v7e: first biome begins right under the ledge at z = 0 (18 biomes -> lane ends at z = -1980)
	BiomeLen = 110,
	LedgeZ = 1,           -- glowing ledge strip
	SnipePad = Vector3.new(0, 12, 7),
	SnipeCam = Vector3.new(0, 22, 3),
	Spawn = Vector3.new(0, 12, -6),       -- v9c: players SPAWN AT THE FRONT of their plot (same spot as PlotFrontCFrame)
	PlotSign = Vector3.new(0, 12, 116),
	-- v9b (user: "put the dummies in front of the plots"): the TRAINING spot is on the open grass IN FRONT of the plot
	-- (plot-local z < 0 = world z 0..FrontGap): v9d pad at (24, -4), dummy 16 studs further toward the lane (z -20 =
	-- world 16, clear of the yellow strip z 0..8 and of the Monster Hunter), facing +Z (the player); all inside x +-37.
	Dummy = Vector3.new(24, 12, -20),     -- dummy faces +Z (toward TrainPad)
	TrainPad = Vector3.new(24, 12, -4),   -- player stands here facing -Z (toward the dummy / lane)
	TrainCam = Vector3.new(31, 24, 6),    -- behind-right above the player, in front of the stall row / cap sign (x <= RowHalf - 6 - 185 = 35: plot 6 never mirrors)
	TrainLook = Vector3.new(24, 15, -18),
	-- v9: PlotService READS these plot-local spots (single source of truth): the stalls + chest stand in a row at
	-- the plot front (z 6, in front of the pen's front fence at z 16), counters facing -Z.
	Booths = {
		Shop = Vector3.new(-28, 12, 6),  -- v9d: awning x -35..-21
		Sell = Vector3.new(-14, 12, 6),  -- v9d: awning x -20..-8
	},
	Chest = Vector3.new(9, 12, 6),       -- v9d: right of the pen opening (x 6.3..11.7)
	PenCols = 6, PenRows = 3,
	-- v2 zones / signs
	SnipeZone = Vector3.new(0, 12, 9),
	SnipeZoneRadius = 7,
	TrainZone = Vector3.new(24, 12, -4),  -- = TrainPad
	TrainZoneRadius = 5,
	DummySign = Vector3.new(10, 12, -20), -- v9d: PlotService DUMMY_SIGN (double-sided, x 4.6..15.4), left of the dummy, faces -Z
	CapSign = Vector3.new(23, 12, 8),     -- v9d: PlotService CAP_SIGN (double-sided, x 17.6..28.4), right of the chest
	BountyHunter = Vector3.new(-24, 12, 12), -- (plot-local legacy) v7c shared hunter: WORLD (-52, 12, 12), beside the strip
	Train2xSign = Vector3.new(24, 12, -12), -- (unused: Signs.Train2xSign is a no-op)
}
Config.Layout = Layout

-- v7: the six plots stand IN A ROW IN FRONT OF THE LANE (like Snipe For Animals), all facing down the lane (-Z).
-- Plot-local frame: local x = across the plot (width -63..63), local z = 0 is the plot's FRONT EDGE (the glowing
-- ledge over the front trench), local +z goes away from the lane. Origins are NOT rotated in v7, but keep using
-- CFrame maths (world = origin * localVector) so a later layout change stays a one-line edit.
-- Row: x centres (i - 3.5) * PlotPitch (-340 .. 340). In front (z TrenchZ..0, Y 0) runs the front trench across
-- the whole row; the lane (x -40..40) leaves the trench at x = 0 and runs toward -Z.
function Config.PlotOrigin(i: number): CFrame
	return CFrame.new((i - 3.5) * Layout.PlotPitch, 0, Layout.FrontGap)
end

-- v7: each player snipes from THEIR OWN plot's front ledge: pad at the plot's front centre. Returns WORLD
-- (stand, camera-before-scope) positions. While scoped the camera rides the lane (Config.ScopeTravel), it does not
-- stay here.
function Config.SnipeSpot(i: number): (Vector3, Vector3)
	-- v7c: the yellow SHOOTING STRIP is only as wide as the lane (x -40..40) at the lane head; all six pads sit on it
	-- side by side (11 studs apart), like the shared head ledge in SFA.
	local x = (i - 3.5) * 11
	local stand = Vector3.new(x, Layout.RimY, 5)
	local cam = Vector3.new(x, Layout.RimY + 9, 2)
	return stand, cam
end
Config.SnipeSpotRadius = 4.5
Config.PlotSeams = { -222, -148, -74, 0, 74, 148, 222 } -- v25: x of the fences between the plots (PlotPitch 74)
-- v7d: where a player is put back on their plot (= PlotService.SpawnCFrame): plot-local (4, RimY + 3.5, 66), facing the lane.
function Config.PlotSpawnCFrame(i: number): CFrame
	return Config.PlotOrigin(i) * CFrame.new(0, Layout.RimY + 3.5, -6) -- v9c: front of the plot, facing the lane
end
-- v9: where a player is put after a catch: the FRONT of their plot, on the open grass in front of the pen
-- opening (plot-local (0, RimY + 3.5, -6)), facing the plot (+Z) so they see their pen/stalls.
function Config.PlotFrontCFrame(i: number): CFrame
	return Config.PlotOrigin(i) * CFrame.new(0, Layout.RimY + 3.5, -6) * CFrame.Angles(0, math.pi, 0)
end
-- v7d: NO snipe pads. The yellow SHOOTING STRIP at the lane head (world x -40..40, z 0..8, top Y 12) is open to
-- everyone: walk onto it anywhere and the scope starts (you stay where you stood). SnipeSpot(i) is legacy only
-- (tutorial / fallback positions).
Config.ShootStrip = { xMin = -40, xMax = 40, zMin = 0, zMax = 8, y = 12 }

-- top-center of pedestal i (1..18), plot-local
function Config.PedestalPos(i: number): Vector3
	local c = (i - 1) % Layout.PenCols
	local r = (i - 1) // Layout.PenCols
	return Vector3.new(-32.5 + c * 13, Layout.BaseY + 1.2, 34 + r * 15)
end

-- v4: half-width of the shared valley floor at WORLD z (z <= LaneStart)
function Config.LaneHalfAt(z: number): number
	local d = Layout.LaneStart - z
	if d <= 0 then return Layout.MouthHalf end
	if d >= Layout.FunnelLen then return Layout.LaneHalf end
	local a = d / Layout.FunnelLen
	return Layout.MouthHalf + (Layout.LaneHalf - Layout.MouthHalf) * a
end

-- v4: world z of the far end of the valley
function Config.LaneEndZ(): number
	return Layout.LaneStart - #Config.Biomes * Layout.BiomeLen
end

-- v4: default point every plot's sniper looks at (valley centre, past the funnel)
Config.ValleyFocus = Vector3.new(0, 0, -700)

-- near (larger) and far (smaller) WORLD z of biome b (v4: the valley is shared, plots sit at z >= 0)
function Config.BiomeZ(b: number): (number, number)
	local near = Layout.LaneStart - (b - 1) * Layout.BiomeLen
	return near, near - Layout.BiomeLen
end

-- v7 TUNNELS: biome b has Config.TunnelRows tunnel rows (27.5 apart). Row k (1..TunnelRows) is a straight tunnel crossing UNDER the lane
-- walls: an opening in the LEFT wall and one in the RIGHT wall at the same world z. Wilds walk out of one tunnel,
-- across the lane and into the opposite tunnel (and back). Decor builds the openings exactly here.
Config.Tunnel = { width = 12, height = 13, depth = 16 } -- opening width (along z) / height / how deep it goes into the wall
function Config.CaveRowZ(b: number, k: number): number
	local near = Layout.LaneStart - (b - 1) * Layout.BiomeLen
	local n = Config.TunnelRows
	return near - (k - 0.5) * (Layout.BiomeLen / n)
end

-- which biome a WORLD z falls in (or nil)
function Config.BiomeAt(z: number): number?
	local b = math.floor((Layout.LaneStart - z) / Layout.BiomeLen) + 1
	if b >= 1 and b <= #Config.Biomes then return b end
	return nil
end

----------------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------------
local SUFFIX = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td" }
function Config.Format(n: number): string
	if n ~= n or n == math.huge then return "∞" end
	if n < 0 then return "-" .. Config.Format(-n) end
	if n >= 999.5e42 then return (string.format("%.1e", n):gsub("e%+", "e")) end -- past the last suffix (admin gifts only)
	if n < 1000 then
		if n < 10 and n % 1 ~= 0 then return (string.format("%.1f", n):gsub("%.0$", "")) end
		return tostring(math.floor(n))
	end
	local i = 0
	while n >= 1000 and i < #SUFFIX do n /= 1000; i += 1 end
	if n >= 999.5 and i < #SUFFIX then n /= 1000; i += 1 end -- "1M", never "1000K"
	local s
	if n < 10 then s = string.format("%.2f", n) elseif n < 100 then s = string.format("%.1f", n) else s = string.format("%.0f", n) end
	if s:find("%.") then s = (s:gsub("0+$", "")); s = (s:gsub("%.$", "")) end
	return s .. SUFFIX[i]
end
function Config.Money(n: number): string return "$" .. Config.Format(n) end

-- additive: income * (size + mutation - 1), times the pet's optional egg boost x (v9: Monster Egg pets are
-- boosted to beat the owner's best monster; x >= 1, absent = 1)
function Config.PetIncome(p: { s: number, z: number, m: number, x: number? }): number
	local sp = Config.Species[p.s]
	if not sp then return 0 end
	local z = Config.Sizes[p.z] or Config.Sizes[1]
	local m = Config.Mutations[p.m] or Config.Mutations[1]
	local x = p.x
	if type(x) ~= "number" or x ~= x or x < 1 then x = 1 end
	return sp.income * (z.mult + m.mult - 1) * x
end
-- v20.4: "+250%" of a monster out of a Robux Monster Egg (pet.b = how much better than the best one it was), nil for others
function Config.EggBonus(p: any): string?
	local b = tonumber(p and p.b)
	return if b and b > 0 then "+" .. math.floor(b) .. "%" else nil
end
function Config.SellPrice(p): number return Config.PetIncome(p) * Config.SellSeconds end

-- combined "1 in N" odds shown on the catch card
function Config.Odds(p): number
	local sp = Config.Species[p.s]
	if not sp then return 1 end
	local z = Config.Sizes[p.z] or Config.Sizes[1]
	local m = Config.Mutations[p.m] or Config.Mutations[1]
	return math.max(1, math.floor(100 / Config.Rarities[sp.rarity].weight * z.odds * m.odds + 0.5))
end

function Config.FullName(p): string
	local parts = {}
	if p.m > 1 then table.insert(parts, Config.Mutations[p.m].name) end
	if p.z > 1 then table.insert(parts, Config.Sizes[p.z].name) end
	table.insert(parts, Config.Species[p.s].name)
	return table.concat(parts, " ")
end

-- Roll a size/mutation tier with luck L. Rarest checked first.
function Config.RollTier(tbl, luck: number, rng: Random?): number
	local f = luck ^ 0.75
	for i = #tbl, 2, -1 do
		local roll = if rng then rng:NextNumber() else math.random()
		if roll < math.min(0.45, f / tbl[i].odds) then return i end
	end
	return 1
end

-- pick a species slot in biome b by rarity weight -> species index
function Config.RollSpecies(b: number, rng: Random?): number
	local biome = Config.Biomes[b]
	local x = (if rng then rng:NextNumber() else math.random()) * Config.BiomeWeight[b]
	for slot, r in ipairs(biome.rarities) do
		x -= Config.Rarities[r].weight
		if x <= 0 then return (b - 1) * Config.SpeciesPerBiome + slot end
	end
	return (b - 1) * Config.SpeciesPerBiome + 1
end

function Config.RangeNeeded(b: number): number return Config.Biomes[b].range end

-- key used in State.idx (string keys so the table survives remotes)
function Config.IdxKey(s: number): string return "s" .. s end

----------------------------------------------------------------------------
-- v3: Robux shop (developer products + game passes). id = 0 -> placeholder: paste the real
-- Product / Game Pass IDs from the Creator Hub (the client shows a toast instead of prompting).
-- section: "Money" | "Range" | "Dice" | "Lucky" | "Egg"
-- Money: server amount = max(min, income/s * seconds). Range: max(min, next-biome gap * k).
-- The progress-scaled amount for each key is sent in the snapshot as productAmounts[key].
----------------------------------------------------------------------------
-- v23 FRIEND BONUS: +per cash for each Roblox friend in the same server, at most max of them
Config.FriendBonus = { per = 0.1, max = 5 }

-- v23: the steps of a new player, as they show on the Funnel page of the Creator Hub (Server/FunnelService.luau)
Config.Funnel = { "Joined", "First monster", "First dummy", "Range 25", "First gun", "Zone 3", "Zone 5" }

-- v23 WEEKLY BOSS (Server/BossService.luau, Client/BossShow.luau). Fights start every `every` s, `offset` s after the full hour
-- (weather events are on the hour and half hour, so they never start together).
Config.Boss = {
	every = 1800, offset = 900, seconds = 240,
	hp = 2500,          -- for each player in the server when it starts: about 25 hits each
	damage = 100, perGun = 4, -- one hit = damage + perGun x (gun - 1), +-10 %
	crit = 0.15, critMul = 2,
	gap = 1.1,          -- seconds between two shots at the boss (client) ...
	minGap = 0.95,      -- ... and the least the server accepts
	minHits = 3,        -- hits needed for the reward
	cashSeconds = 180, cashMin = 300,   -- every win: this many seconds of income
	weekSeconds = 1800, weekMin = 1000, -- the first win of a week, + 1 Lucky Snipe + the trophy
	trophy = 0.02,      -- +2 % cash for each of the 18 trophies
	pos = Vector3.new(0, 21, -100), -- where its feet stand (top of the flying rock); the rock is 7 thick, monsters in the lane are up to 13 tall
	height = 40, width = 24, sway = 11, -- studs: how tall, half as wide at most, how far the rock drifts to each side
}
-- weeks start on Monday 00:00 UTC (Sunday evening in America); week 0 = Dec 21, 2026
function Config.BossWeek(t: number): number return (t - 345600) // 604800 - 2972 end
function Config.BossOfWeek(week: number): number return week % #Config.Biomes + 1 end
-- boss 19 = the event boss
function Config.BossSpecies(b: number): number return if b > #Config.Biomes then Config.Event.boss else b * Config.SpeciesPerBiome end
function Config.TrophyCount(t: any): number
	local n = 0
	for b = 1, #Config.Biomes do
		if type(t) == "table" and t[b] == true then n += 1 end
	end
	return n
end

Config.GiftEnabled = false -- v24: no GIFT! button until gifting is built
Config.DiceUpMax = 8       -- max extra dice bought per Config.Dice type
Config.Products = {
	-- Money & Range
	{ key = "Money1", section = "Money", name = "Cash Pack",  robux = 20,  id = 3746132166, amount = 1e3,  min = 1e3,  seconds = 600 },
	{ key = "Money2", section = "Money", name = "Cash Pile",  robux = 48,  id = 3746132175, amount = 2.5e3, min = 2.5e3, seconds = 1500 },
	{ key = "Money3", section = "Money", name = "Cash Stack", robux = 64,  id = 3746132190, amount = 10e3, min = 10e3, seconds = 6000,  tag = "Good Value" },
	{ key = "Money4", section = "Money", name = "Cash Vault", robux = 160, id = 3746132198, amount = 30e3, min = 30e3, seconds = 17280, tag = "Most Value" },
	{ key = "Range1", section = "Range", name = "Range Pack",  robux = 32,  id = 3746132202, amount = 100,  min = 100,  k = 0.13 },
	{ key = "Range2", section = "Range", name = "Range Sack",  robux = 80,  id = 3746132211, amount = 500,  min = 500,  k = 0.35, tag = "Good Value" },
	{ key = "Range3", section = "Range", name = "Range Chest", robux = 144, id = 3746132221, amount = 2e3, min = 2e3, k = 0.65, tag = "Most Value" },
	-- Dice upgrades: +1 die of Config.Dice[dice] added to every roll (max Config.DiceUpMax each)
	{ key = "DiceGold",    section = "Dice", name = "Gold Dice",    robux = 22,  id = 3746132226, amount = 1, dice = 2 },
	{ key = "DiceRainbow", section = "Dice", name = "Rainbow Dice", robux = 56,  id = 3746132230, amount = 1, dice = 3 },
	{ key = "DiceVoid",    section = "Dice", name = "Void Dice",    robux = 240, id = 3746132236, amount = 1, dice = 4 },
	{ key = "DiceGlitch",  section = "Dice", name = "Glitch Dice",  robux = 400, id = 3746132246, amount = 1, dice = 5 },
	-- Lucky Snipe charges
	{ key = "Lucky1",  section = "Lucky", name = "+1 Lucky Snipe",   robux = 12, id = 3746132253, amount = 1 },
	{ key = "Lucky3",  section = "Lucky", name = "+3 Lucky Snipes",  robux = 32, id = 3746132255, amount = 3,  tag = "Good Value" },
	{ key = "Lucky10", section = "Lucky", name = "+10 Lucky Snipes", robux = 99, id = 3746132262, amount = 10, tag = "Most Value" },
	-- Eggs (opened with Action "OpenEgg"(egg) -> roll result like the quest egg)
	{ key = "Scaled1",  section = "Egg", name = "Monster Egg x1",  robux = 64,  id = 3746132267, amount = 1,  egg = "Scaled" },
	{ key = "Scaled3",  section = "Egg", name = "Monster Egg x3",  robux = 160, id = 3746132273, amount = 3,  egg = "Scaled" },
	{ key = "Scaled10", section = "Egg", name = "Monster Egg x10", robux = 520, id = 3746132280, amount = 10, egg = "Scaled" },
	{ key = "Rainbow1", section = "Egg", name = "Rainbow Egg x1", robux = 80,  id = 3746132288, amount = 1,  egg = "Rainbow" },
	{ key = "Rainbow3", section = "Egg", name = "Rainbow Egg x3", robux = 200, id = 3746132296, amount = 3,  egg = "Rainbow" },
}
Config.ProductByKey = {}
for _, p in ipairs(Config.Products) do Config.ProductByKey[p.key] = p end

Config.Gamepasses = {
	{ key = "x2Cash",  name = "x2 Cash",  desc = "Double cash from every monster", robux = 149, id = 2123556373, color = hex("3aa0ff") },
	{ key = "x2Range", name = "x2 Range", desc = "Double range from every shot",   robux = 149, id = 2123546617, color = hex("a64dff") },
	{ key = "x2Luck",  name = "x2 Luck",  desc = "Double luck on every catch",     robux = 299, id = 2120971951, color = hex("5bd85b") },
}

-- Eggs. Scaled ("Monster Egg"): species slot of the player's highest unlocked biome picked by `chances` (percent,
-- per slot in `slots`), rolled with `luck`, size at least `minSize`. v9: the hatched monster is guaranteed to earn
-- `beat[i]` PERCENT MORE than the player's current best monster (pen + bag) - if its natural income is lower it gets
-- an income boost (pet.x). Rainbow: random species of that biome, forced mutation/size.
Config.Eggs = {
	Scaled = { name = "Monster Egg", slots = { 3, 4, 5, 6, 7, 8 }, chances = { 40, 27, 18, 10, 4, 1 }, luck = 10, minSize = 2,
		beat = { 10, 25, 50, 100, 250, 500 }, -- % better than the player's best monster, per slot (v9)
		color = hex("5bd85b") },
	Rainbow = { name = "Rainbow Egg", mutation = 5, size = 5, desc = "Hatches a random Rainbow MASSIVE monster!",
		color = hex("ff5fd0") },
}

-- v14: bought eggs go to the inventory and are placed in the pen to open. Plot-local egg spots (ground centre), just
-- inside the pen's front fence, clear of the walk-in opening (x -5..5). #Config.EggSpots = eggs placed at once.
Config.EggSpots = { Vector3.new(11.5, 12, 22), Vector3.new(-11.5, 12, 22), Vector3.new(20.5, 12, 22) }

-- Tutorial objective (server step machine; snapshot.objective = steps[tutorial] or nil when done)
-- target = world anchor CONTROLS points at: plot parts "ObjSnipe","ObjDummySign","ObjTrain","ObjGunShop","ObjPen"
Config.Tutorial = {
	range = 25,      -- step 3 goal
	dummyCost = 1,   -- step 2: the first dummy purchase (Wood) costs $1 via BuyDummySign
	steps = {
		{ text = "SHOOT A MONSTER!", target = "snipe" },
		{ text = "BUY A DUMMY!",     target = "dummySign" },
		{ text = "TRAIN TO 25!",     target = "train" },
		{ text = "BUY A GUN!",       target = "gunShop" },
	},
}

-- v21: the few words of the moving tutorial (Client/Tutorial.luau, at most 3 words each). Everything it says is in this
-- table, in Config.Tutorial.steps and in Config.Guide.steps: translate it here.
Config.TutorialWords = {
	luck = "MORE LUCK = BIGGER!",
	earn = "MONSTERS MAKE MONEY!",
	skip = "SKIP",
	sure = "SURE?",
	next = "NEXT",
}

-- The same line after the tutorial (Server/Guide.luau). target = arrow (plot part "Obj<Target>"); "pets" has no arrow in the
-- world, the Pets button gets a "!" instead. nil = no guide at all.
Config.Guide = {
	ignore = 180,      -- a step that is ignored this many seconds never comes back
	ignoreGoal = 300,  -- a goal nobody works on goes quiet until the next new gun or zone
	arrow = 25,        -- seconds the arrow points the way for a goal (the line stays)
	steps = {
		chest = { text = "OPEN THE CHEST!", target = "chest" },
		equip = { text = "EQUIP BEST!", target = "pets" },
		hunter = { text = "MEET THE HUNTER!", target = "hunter" },
	},
	gunBuy = "BUY THE %s!",
	gunSave = "NEXT GUN: %s (%s)",
	zone = "TRAIN TO %s RANGE: %s!",
}

-- "A Mythic X is spawning in Y!" (Announce kind "spawn", to ALL players (v4 shared herd)): rarity >= minRarity and among
-- the biome's top `topTiers` rarities; at most one per `gap` seconds per player.
Config.SpawnAnnounce = { minRarity = 6, topTiers = 2, gap = 20 }

-- Sound overrides (client, Client/Audio.luau). Every sound name in the bank (see README "Sounds") plays a Roblox
-- built-in sound by default. Put a Creator Store sound here to replace one, e.g.
--   shoot = "rbxassetid://1234567890",
--   reveal_epic = { id = "rbxassetid://1234567890", pitch = 1, volume = 0.6 },
-- Living-world slots (README "Sounds" has a Creator Store search term for each). Slots marked * are SILENT until
-- you give them an id; the others play a re-pitched built-in sound until then.
--   Beds (loops, crossfade by zone): amb_lobby amb_meadow amb_woods amb_jungle amb_swamp amb_candy amb_desert
--     amb_snow amb_lagoon amb_deep amb_cave amb_carnival amb_haunt amb_lava amb_blossom amb_city amb_sky
--     amb_ruins amb_void
--   Sweeteners (random far one-shots): sw_bird sw_frog* sw_owl* sw_bat* sw_chime sw_drip sw_bubble sw_ember*
--     sw_crackle* sw_zap* sw_whoosh_far sw_star*
--   3D spots / one-shots: spot_chest_ready* spot_lava spot_water spot_neon* spot_tunnel_breath tunnel_peek
--     critter_flee bounce_soft
--   Weather + music: weather_lucky* (loop while server luck is on), music_lobby* (lobby theme), music_hunt*
--     (layer added while scoped; same tempo/length as music_lobby), stinger_rare* (falls back to "announce")
-- Loops (amb_*, spot_*, weather_*, music_*) must be uploaded as seamless loops; use volume to balance them.
Config.SoundIds = {
	-- v17: free Creator Store audio (APM / Pro Sound Effects). Not heard in Studio yet: if one is refused it stays silent.
	music_lobby = "rbxassetid://1837467330",   -- On Tip Toes (1:54). Others: 1837467285 Dark Magic, 1837467198 Night of the Ghouls
	music_hunt = "rbxassetid://9044721653",    -- Suspicion (c) (2:55). Others: 1841154333 Suspense, 1843956046 Tension
	stinger_rare = "rbxassetid://9126071508",  -- Synth Sparkle (1.5 s). Others: 9119802009, 9045807976
}

----------------------------------------------------------------------------
-- v10 Admin menu (crown ADMIN button / F2). Admins are decided on the SERVER (AdminService):
--   * the place owner (game.CreatorId) when the place belongs to a user account,
--   * for a group-owned place: the group owner and members whose group rank >= AdminMinRank,
--   * every UserId listed in Config.Admins,
--   * everyone who plays in Roblox Studio (testing).
-- Add more admins by UserId (the number in their profile URL), e.g. Config.Admins = { 12345678, 87654321 }
----------------------------------------------------------------------------
Config.Admins = {}
Config.AdminMinRank = 255         -- group rank (1-255) that counts as admin in a group-owned place; 255 = owner only
Config.AdminLogAllServers = false -- true: admin actions are also sent to admins in every other server (MessagingService)

-- v22 (user asked): the game's owner is not on the 3 leaderboards and has no Cash / Range in Roblox's player list
Config.HideOwnerOnBoards = true
Config.HiddenOnBoards = {}        -- more UserIds to keep off the leaderboards, e.g. { 12345678 }

----------------------------------------------------------------------------
-- v11 Player TAGS ([DEV], [OWNER], [OG] ...): shown before the name in chat, as a pill above the head and on the
-- leaderboards. The SERVER (TagService) decides who owns which tag; clients only draw them (player attributes
-- SFM_Tags = "OWNER,ADMIN" (highest priority first) and SFM_TagShown = "OWNER" ("" = no tag shown)).
-- Fields: id (UPPER CASE, unique, used in saves - never rename one that was handed out), text (what is drawn),
--   colors = { top, bottom } (gradient; give 1 colour for a flat pill), chat (colour of the chat prefix, default
--   colors[1]), priority (higher wins: the shown tag by default is the highest one the player owns),
--   icon (optional short text drawn before the text; use plain characters that the game font has), ownerOnly = true: only the game OWNER may
--   grant/revoke it (OWNER, ADMIN, DEV); every admin may grant/revoke the others.
-- Automatic tags: OWNER (place owner / group owner), ADMIN (everyone the admin menu counts as admin - see "Admin menu"),
--   VIP (owns a game pass listed in Config.VipTagPasses), OG (first join before Config.OGCutoff, off by default).
-- A manual ADMIN / OWNER tag is ONLY a name tag - it does NOT give admin powers (those come from Config.Admins).
-- To add a tag: add a line below. Tags handed out are stored by id, so removing a line only hides it.
----------------------------------------------------------------------------
Config.Tags = {
	{ id = "OWNER",   text = "OWNER",   colors = { hex("ffe45c"), hex("ff3b2f") }, chat = hex("ffb92e"), priority = 100, ownerOnly = true },
	{ id = "DEV",     text = "DEV",     colors = { hex("7cf3ff"), hex("0a9ad6") }, chat = hex("5fe3ff"), priority = 90, ownerOnly = true },
	{ id = "ADMIN",   text = "ADMIN",   colors = { hex("ff7a7a"), hex("c8102e") }, chat = hex("ff5a5a"), priority = 80, ownerOnly = true },
	{ id = "MOD",     text = "MOD",     colors = { hex("ffc061"), hex("e8610c") }, chat = hex("ffa53a"), priority = 70 },
	{ id = "CREATOR", text = "CREATOR", colors = { hex("e59bff"), hex("ff3fa4") }, chat = hex("f07cff"), priority = 60 },
	{ id = "TESTER",  text = "TESTER",  colors = { hex("8fb8ff"), hex("2f5fe0") }, chat = hex("7fa8ff"), priority = 40 },
	{ id = "OG",      text = "OG",      colors = { hex("fff3a0"), hex("e8a10c") }, chat = hex("ffd34a"), priority = 30 },
	{ id = "FROST",   text = "FROSTBITTEN", colors = { hex("e6faff"), hex("4fb8ff") }, chat = hex("9fe2ff"), priority = 25 }, -- v25 winter event shop
	{ id = "VIP",     text = "VIP",     colors = { hex("9dff6a"), hex("1fa83a") }, chat = hex("6dff5a"), priority = 20 },
}

-- Permanent tags written here (they can't be removed from the admin menu - delete the line instead). Use the
-- UserId (the number in roblox.com/users/12345678/profile), e.g.
--   Config.TagAssignments = { [12345678] = { "DEV" }, [87654321] = { "CREATOR", "TESTER" } }
-- Tags given from the admin menu (TAGS tab) are saved in the DataStore instead and stay until an admin removes them.
Config.TagAssignments = {}

-- Automatic OG: players whose FIRST join was before this moment (os.time() seconds, UTC) get OG. 0 = off (default).
-- Example: 1767225600 = 1 Jan 2026 00:00 UTC. Careful: a date in the FUTURE gives OG to everyone who joins until then.
-- First joins are recorded from v11 on; older saves count from their last visit (never earlier), so an old player
-- can miss OG but nobody gets it by accident.
Config.OGCutoff = 0

-- Game passes (Config.Gamepasses keys) that give the automatic VIP tag, e.g. { "x2Cash", "x2Luck" }. A pass with
-- key "VIP" always counts. Empty = VIP is only given by hand.
Config.VipTagPasses = {}

Config.TagById = {}
for _, t in ipairs(Config.Tags) do
	Config.TagById[t.id] = t
end

return Config
