-- Snipe for Monsters :: persistent player data (DataStoreService).
-- Profile = { cash, range, gun, dum, cap, pen (array, false = empty, length cap), bag, idx ("sN" -> bitmask),
--             lucky, boostEnd, chestAt, codes, nid, seen, lastOnline, version, schema,
--             train2xEnd, train2xReadyAt, bestIncome, bestGun (highest blaster bought; gun = equipped, <= bestGun),
--             quests = { {t=templateIndex, goal, progress, rerolled, p=param?} x3 }, questDay, questRewards = {bool x3},
--             v3: luckyCharges, diceUp = {count per Config.Dice type}, receipts = {PurchaseId strings, capped},
--                 tutorial (1..#Config.Tutorial.steps+1 = done), eggs = {Scaled=n, Rainbow=n} (all unopened eggs, placed or not),
--                 eggsPlaced = {{k=kind, slot=1..3}, ...} (v14: the ones standing in the pen), bestOdds, bestCatch,
--             v11: firstJoin (os.time of the first ever join; saves from before v11 get their lastOnline, else now) }
-- (v11 player TAGS are NOT stored here: TagService keeps them in their own DataStore, so a data reset never touches them)
-- schema 1 (v1 saves): 6 species per biome, 12 biomes, 7 guns, 10 dummies -> migrated on load (see migrateV1).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Guide = require(script.Parent:WaitForChild("Guide"))

local DataService = {}

local STORE_NAME = "SnipeForMonsters_v1"
local KEY_PREFIX = "u_"
local LOAD_TRIES = 4
local SAVE_TRIES = 3
local AUTOSAVE_SECONDS = 60
local CLOSE_TIMEOUT = 25
local MAX_NUMBER = 1e300
-- Fast server hop: every save is stamped with the server that still holds the profile (session / sessionAt), the final
-- save clears it. A new server that finds a fresh stamp of another server waits for that final save, so it never loads
-- (and later writes back) an old profile. After SESSION_TRIES the profile is used anyway: nobody gets locked out.
local SESSION_FRESH = 150
local SESSION_TRIES = 5
local SESSION_GAP = 3
local SCHEMA = 2 -- our own save-format number (independent of Config.Version)

local IS_STUDIO = RunService:IsStudio()

local store: DataStore? = nil
local disabled = false -- true => DataStores unavailable, play in memory only
local initialized = false
local closing = false -- the server shuts down: every save is a final one

-- entries[userId] = { player, data, saving, releasing, noSave }
local entries = {}

local function disable(reason: any)
	if not disabled then
		disabled = true
		warn("[SFM] DataStores unavailable (" .. tostring(reason) .. ") - progress will NOT be saved this session.")
	end
end

----------------------------------------------------------------------------
-- Sanitizing
----------------------------------------------------------------------------
local function num(v: any, default: number, lo: number, hi: number): number
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
		return default
	end
	return math.clamp(v, lo, hi)
end

local function int(v: any, default: number, lo: number, hi: number): number
	return math.floor(num(v, default, lo, hi))
end

local function validCaps(): { number }
	local caps = { Config.StartCap }
	for _, c in ipairs(Config.Caps) do
		table.insert(caps, c[1])
	end
	return caps
end
local VALID_CAPS = validCaps()
local MAX_CAP = VALID_CAPS[#VALID_CAPS]

local function snapCap(v: any): number
	local c = int(v, Config.StartCap, Config.StartCap, MAX_CAP)
	local best = Config.StartCap
	for _, vc in ipairs(VALID_CAPS) do
		if vc <= c and vc > best then
			best = vc
		end
	end
	return best
end

-- returns a fresh pet table or nil if invalid
local function cleanPet(p: any): { id: number, s: number, z: number, m: number }?
	if type(p) ~= "table" then return nil end
	local s, z, m = p.s, p.z, p.m
	if type(s) ~= "number" or type(z) ~= "number" or type(m) ~= "number" then return nil end
	if s ~= s or z ~= z or m ~= m then return nil end
	s, z, m = math.floor(s), math.floor(z), math.floor(m)
	if s < 1 or s > #Config.Species then return nil end
	if z < 1 or z > #Config.Sizes then return nil end
	if m < 1 or m > #Config.Mutations then return nil end
	local id = p.id
	if type(id) ~= "number" or id ~= id or id < 1 or id > 1e12 then
		id = 0 -- reassigned below
	end
	-- v9: optional Monster Egg income boost (>= 1, finite, sane cap)
	local x = p.x
	-- v20.4: percent better than the best monster it was hatched with (Monster Egg), only shown, never used for money
	local b = p.b
	if type(b) ~= "number" or b ~= b or b < 1 or b > 1e5 then
		b = nil
	else
		b = math.floor(b)
	end
	if type(x) == "number" and x == x and x > 1 and x < (if s >= Config.Event.first then 1e21 else 1e12) then
		return { id = math.floor(id), s = s, z = z, m = m, x = math.floor(x * 1000 + 0.5) / 1000, b = b }
	end
	return { id = math.floor(id), s = s, z = z, m = m, b = b }
end

local function arrayGet(t: any, i: number): any
	if type(t) ~= "table" then return nil end
	local v = t[i]
	if v == nil then
		v = t[tostring(i)]
	end
	return v
end

function DataService.Default()
	local pen = {}
	for i = 1, Config.StartCap do
		pen[i] = false
	end
	return {
		cash = 0,
		range = 0,
		gun = 1,
		bestGun = 1,
		dum = 1,
		cap = Config.StartCap,
		pen = pen,
		bag = {},
		idx = {},
		lucky = 0,
		boostEnd = 0,
		chestAt = 0,
		codes = {},
		nid = 1,
		seen = false,
		lastOnline = 0,
		version = Config.Version,
		schema = SCHEMA,
		ladder = Config.Ladder, -- v16: saves without it get their range lifted to the new zone ranges once (liftRange)
		train2xEnd = 0,
		train2xReadyAt = 0,
		bestIncome = 0,
		quests = {},
		questDay = -1,
		questRewards = { false, false, false },
		luckyCharges = 0,
		luckyOn = true, -- v9e: player toggle (scope button): use stored Lucky Snipe charges or save them
		diceUp = table.create(#Config.Dice, 0),
		receipts = {},
		tutorial = 1,
		guide = Guide.Sanitize(nil), -- v16: the steps after the tutorial (see Guide.luau)
		tutSkip = false, -- v21: SKIP was pressed: no moving tutorial any more (the steps and the line stay)
		eggs = { Scaled = 0, Rainbow = 0 },
		eggsPlaced = {},
		bestOdds = 0,
		bestCatch = "",
		trophies = table.create(#Config.Biomes, false), -- v23: weekly bosses beaten ([1..18] = true)
		bossWeek = -1, -- v23: week (Config.BossWeek) of the last boss reward
		bossWins = 0,
		streak = 0, -- v24: last day of the login streak that was claimed (0..7) ...
		streakDay = -1, -- ... and the game day it was claimed on
		streakBest = 0,
		mini = {}, -- v26: best score of each mini game
		groupGift = false, -- v24: the gift for joining the group was given
		likeAsked = false, -- v24: the "like and favorite" card was shown
		ev = { id = "", candy = 0, buys = {}, last = {}, boss = false, year = 0 }, -- v25: season event (EventService)
		frostTag = false, -- v25: bought the FROSTBITTEN tag (kept for good)
		fun = 0, -- v23: last step sent to the onboarding funnel (FunnelService)
		firstJoin = os.time(), -- v11 (used by the automatic OG tag, Config.OGCutoff)
	}
end

local MAX_RECEIPTS = 100
local function tutorialDone(): number
	return #((Config.Tutorial and Config.Tutorial.steps) or {}) + 1
end

----------------------------------------------------------------------------
-- v1 -> v2 migration helpers
----------------------------------------------------------------------------
-- prices of the new tiers before v16: a v1 save is matched against these, so the slower ladder never costs it a gun
local V2_GUN_COST = { 0, 30, 2e3, 25e3, 300e3, 1.5e6, 20e6, 300e6, 3e9, 40e9, 500e9, 6e12, 75e12, 750e12, 6e15, 40e15, 300e15, 1.5e18, 6e18, 20e18, 300e18 }
local V2_DUM_COST = { 0, 1.5e3, 5e3, 15e3, 60e3, 250e3, 1e6, 4e6, 15e6, 60e6, 250e6, 1e9, 4e9, 15e9, 60e9, 250e9, 1e12, 3e12, 10e12, 50e12, 200e12, 1e15, 5e15 }
local V1_PER_BIOME = 6
local V1_GUN_COST = { 0, 750, 60e3, 8e6, 1.5e9, 4e11, 1.5e14 }
local V1_DUM_COST = { 0, 250, 6e3, 15e4, 5e6, 2e8, 1e10, 6e11, 4e13, 3e15 }

local function perBiome(): number
	return Config.SpeciesPerBiome or 8
end

-- old species (6 per biome, slot == rarity 1..6) -> new species. Prefers Config.ConvertV1Species (same monster
-- by name); falls back to the same biome with the nearest rarity.
local function migrateSpecies(old: number): number?
	if type(old) ~= "number" or old ~= old or old < 1 then return nil end
	old = math.floor(old)
	if type(Config.ConvertV1Species) == "function" and old <= 72 then
		local ok, ns = pcall(Config.ConvertV1Species, old)
		if ok and type(ns) == "number" and Config.Species[ns] then
			return ns
		end
	end
	local b = (old - 1) // V1_PER_BIOME + 1
	local r = (old - 1) % V1_PER_BIOME + 1
	if b > #Config.Biomes then return nil end
	local spb = perBiome()
	local best, bestDiff = nil, math.huge
	for slot = 1, spb do
		local s = (b - 1) * spb + slot
		local sp = Config.Species[s]
		if sp then
			local diff = math.abs((sp.rarity or slot) - r)
			if diff < bestDiff then
				best, bestDiff = s, diff
			end
		end
	end
	return best
end

-- largest new tier whose cost <= what the old tier cost
local function migrateTier(old: any, oldCosts: { number }, costs: { number }): number
	local o = if type(old) == "number" and old == old then math.clamp(math.floor(old), 1, #oldCosts) else 1
	local paid = oldCosts[o]
	local best = 1
	for i, cost in ipairs(costs) do
		if cost <= paid then
			best = i
		end
	end
	return best
end

local function migratePetTable(p: any)
	if type(p) ~= "table" then return p end
	local ns = migrateSpecies(p.s)
	if not ns then return nil end
	local q = table.clone(p)
	q.s = ns -- mutation 6 Galaxy -> 6 Frost: same index, nothing to do
	return q
end

-- converts a v1 raw save into v2 shape (only species indices / guns / dummies / idx change)
local function migrateV1(raw)
	local out = table.clone(raw)
	out.gun = migrateTier(raw.gun, V1_GUN_COST, V2_GUN_COST)
	out.dum = migrateTier(raw.dum, V1_DUM_COST, V2_DUM_COST)
	if type(raw.pen) == "table" then
		local pen = {}
		for k, v in pairs(raw.pen) do
			pen[k] = migratePetTable(v) or false
		end
		out.pen = pen
	end
	if type(raw.bag) == "table" then
		local bag = {}
		for k, v in pairs(raw.bag) do
			local q = migratePetTable(v)
			if q then bag[k] = q end
		end
		out.bag = bag
	end
	if type(raw.idx) == "table" then
		local idx = {}
		for k, v in pairs(raw.idx) do
			if type(k) == "string" and type(v) == "number" and v == v then
				local ns = migrateSpecies(tonumber(string.match(k, "^s(%d+)$")) or -1)
				if ns then
					local key = Config.IdxKey(ns)
					idx[key] = bit32.bor(idx[key] or 0, math.floor(math.clamp(v, 0, 2 ^ 31)))
				end
			end
		end
		out.idx = idx
	end
	return out
end

-- v16: the zones need other ranges now. An older save keeps every zone it had: its range goes up (never down) to what the
-- highest one needs today.
local function liftRange(range: number): number
	local b = 1
	for i, need in ipairs(Config.OldRanges) do
		if range >= need then b = i end
	end
	return math.max(range, Config.Biomes[b].range)
end

-- Builds a brand-new, JSON-safe profile table from any input (nil -> defaults). Never errors.
function DataService.Sanitize(raw: any)
	local d = DataService.Default()
	if type(raw) ~= "table" then
		return d
	end
	local now = os.time()
	if type(raw.schema) ~= "number" or raw.schema < SCHEMA then
		local ok, res = pcall(migrateV1, raw)
		if ok and type(res) == "table" then
			raw = res
		else
			warn("[SFM] v1 save migration failed: " .. tostring(res))
		end
	end

	d.cash = num(raw.cash, 0, 0, MAX_NUMBER)
	d.range = num(raw.range, 0, 0, MAX_NUMBER)
	if raw.ladder == nil then d.range = liftRange(d.range) end
	d.gun = int(raw.gun, 1, 1, #Config.Guns)
	-- bestGun: highest blaster bought (migration: = gun). Equipped gun can never exceed it.
	d.bestGun = math.max(d.gun, int(raw.bestGun, d.gun, 1, #Config.Guns))
	d.dum = int(raw.dum, 1, 1, #Config.Dummies)
	d.cap = snapCap(raw.cap)
	-- lucky = progress to the next free charge (0..LuckyN-1); v2 saves stored a full meter (== LuckyN) -> 1 charge
	local rawLucky = int(raw.lucky, 0, 0, Config.LuckyN)
	d.luckyCharges = int(raw.luckyCharges, 0, 0, 1e6)
	if raw.luckyCharges == nil and rawLucky >= Config.LuckyN then
		d.luckyCharges = 1
		rawLucky = 0
	end
	d.lucky = math.clamp(rawLucky, 0, Config.LuckyN - 1)
	d.luckyOn = raw.luckyOn ~= false -- v9e (missing in older saves = on)
	d.boostEnd = int(raw.boostEnd, 0, 0, now + 7 * 86400)
	d.chestAt = int(raw.chestAt, 0, 0, now + Config.ChestCooldown)
	d.seen = raw.seen == true
	d.lastOnline = int(raw.lastOnline, 0, 0, now)
	d.version = Config.Version
	d.schema = SCHEMA
	d.train2xEnd = int(raw.train2xEnd, 0, 0, now + 86400)
	local t2 = Config.Train2x or { seconds = 300, cooldown = 1800 }
	d.train2xReadyAt = int(raw.train2xReadyAt, 0, 0, now + (t2.cooldown or 1800))
	d.bestIncome = num(raw.bestIncome, 0, 0, MAX_NUMBER)

	-- v3 fields
	local diceUp = table.create(#Config.Dice, 0)
	for t = 1, #Config.Dice do
		diceUp[t] = int(arrayGet(raw.diceUp, t), 0, 0, Config.DiceUpMax or 8)
	end
	d.diceUp = diceUp
	local receipts = {}
	if type(raw.receipts) == "table" then
		for i = 1, #raw.receipts do
			local r = raw.receipts[i]
			if type(r) == "string" and #r <= 100 then
				table.insert(receipts, r)
			end
		end
		while #receipts > MAX_RECEIPTS do
			table.remove(receipts, 1)
		end
	end
	d.receipts = receipts
	if raw.tutorial == nil then
		-- pre-v3 save: veterans skip the tutorial
		local veteran = raw.seen == true or d.range > 0 or d.bestGun > 1 or d.dum > 1
		d.tutorial = if veteran then tutorialDone() else 1
	else
		d.tutorial = int(raw.tutorial, 1, 1, tutorialDone())
	end
	d.guide = Guide.Sanitize(raw.guide, d.bestGun >= 5)
	d.tutSkip = raw.tutSkip == true
	for b = 1, #Config.Biomes do -- v23
		d.trophies[b] = arrayGet(raw.trophies, b) == true
	end
	d.bossWeek = int(raw.bossWeek, -1, -1e5, 1e6)
	d.streak = int(raw.streak, 0, 0, #Config.Streak)
	d.streakDay = int(raw.streakDay, -1, -1, 1e6)
	d.streakBest = math.max(d.streak, int(raw.streakBest, 0, 0, #Config.Streak))
	d.groupGift = raw.groupGift == true
	if type(raw.mini) == "table" then
		for _, g in ipairs(Config.Mini.games) do
			local n = int(raw.mini[g.id], 0, 0, 1e6)
			if n > 0 then d.mini[g.id] = n end
		end
	end
	d.frostTag = raw.frostTag == true
	if type(raw.ev) == "table" then -- v25
		d.ev = { id = if type(raw.ev.id) == "string" then raw.ev.id else "", candy = int(raw.ev.candy, 0, 0, 1e9), buys = {}, last = {}, boss = raw.ev.boss == true, year = int(raw.ev.year, 0, 0, 1e11) }
		for _, it in ipairs(Config.Event.shop) do
			local n = if type(raw.ev.buys) == "table" then int(raw.ev.buys[it.key], 0, 0, 1e6) else 0
			if n > 0 then d.ev.buys[it.key] = n end
			local l = if type(raw.ev.last) == "table" then int(raw.ev.last[it.key], 0, 0, 1e9) else 0
			if l > 0 then d.ev.last[it.key] = l end
		end
	end
	d.likeAsked = raw.likeAsked == true
	d.bossWins = int(raw.bossWins, 0, 0, 1e9)
	d.fun = int(raw.fun, #Config.Funnel, 0, #Config.Funnel) -- (saves from before v23: not a new player, nothing is sent)
	local eggs = { Scaled = 0, Rainbow = 0 }
	if type(raw.eggs) == "table" then
		for k in pairs(Config.Eggs or {}) do
			eggs[k] = int(raw.eggs[k], 0, 0, 1e4)
		end
	end
	d.eggs = eggs
	-- v14: placement only says WHERE an owned egg stands: valid kind, one egg per spot, never more placed than owned
	local placed, spotUsed, perKind = {}, {}, {}
	if type(raw.eggsPlaced) == "table" then
		for i = 1, 16 do
			local e = arrayGet(raw.eggsPlaced, i)
			local k = type(e) == "table" and e.k
			local slot = type(e) == "table" and int(e.slot, 0, 0, 1e6) or 0
			if type(k) == "string" and (eggs[k] or 0) > (perKind[k] or 0) and slot >= 1 and slot <= #Config.EggSpots and not spotUsed[slot] then
				spotUsed[slot] = true
				perKind[k] = (perKind[k] or 0) + 1
				table.insert(placed, { k = k, slot = slot })
			end
		end
	end
	d.eggsPlaced = placed
	d.bestOdds = num(raw.bestOdds, 0, 0, MAX_NUMBER)
	d.bestCatch = if type(raw.bestCatch) == "string" then string.sub(raw.bestCatch, 1, 80) else ""
	-- v11 first join: never in the future. Saves from before v11 have none: use their last visit (the player was
	-- certainly here then, and it is never EARLIER than the real first join, so an old save can't become OG by
	-- accident), else now (brand-new profile).
	local fjFallback = if d.lastOnline >= 1e9 then d.lastOnline else now
	local fj = raw.firstJoin
	if type(fj) == "number" and fj == fj and fj >= 1e9 then -- 1e9 = Sep 2001: anything earlier is junk, not a real join
		d.firstJoin = math.floor(math.min(fj, now))
	else
		d.firstJoin = fjFallback
	end

	-- quests (GameService regenerates them when the day changes / they are invalid)
	local templates = (Config.Quests and Config.Quests.templates) or {}
	local quests = {}
	if type(raw.quests) == "table" then
		for i = 1, 3 do
			local q = arrayGet(raw.quests, i)
			if type(q) == "table" and type(q.t) == "number" and q.t == q.t then
				local t = math.floor(q.t)
				if templates[t] then
					local goal = num(q.goal, 1, 1, MAX_NUMBER)
					table.insert(quests, {
						t = t,
						goal = goal,
						progress = num(q.progress, 0, 0, goal),
						rerolled = q.rerolled == true,
						p = if type(q.p) == "number" and q.p == q.p then math.floor(q.p) else nil,
					})
				end
			end
		end
	end
	d.quests = quests
	d.questDay = int(raw.questDay, -1, -1, 1e9)
	local rw = { false, false, false }
	if type(raw.questRewards) == "table" then
		for i = 1, 3 do
			rw[i] = arrayGet(raw.questRewards, i) == true
		end
	end
	d.questRewards = rw

	-- pets: pen first, then bag; ids made unique
	local usedIds = {}
	local maxId = 0
	local fixLater = {}
	local function register(p)
		if p.id < 1 or usedIds[p.id] then
			table.insert(fixLater, p)
		else
			usedIds[p.id] = true
			if p.id > maxId then maxId = p.id end
		end
	end

	local pen = {}
	local overflow = {}
	local rawPen = raw.pen
	if type(rawPen) == "table" then
		-- slots inside the cap
		for i = 1, d.cap do
			local p = cleanPet(arrayGet(rawPen, i))
			if p then
				register(p)
				pen[i] = p
			else
				pen[i] = false
			end
		end
		-- pets that sat beyond the cap go to the bag
		for i = d.cap + 1, MAX_CAP do
			local p = cleanPet(arrayGet(rawPen, i))
			if p then
				register(p)
				table.insert(overflow, p)
			end
		end
	else
		for i = 1, d.cap do
			pen[i] = false
		end
	end
	d.pen = pen

	local bag = {}
	local rawBag = raw.bag
	if type(rawBag) == "table" then
		-- collect numeric keys in order (tolerates holes / string keys)
		local keys = {}
		for k in pairs(rawBag) do
			local n = tonumber(k)
			if n and n >= 1 and n % 1 == 0 then
				table.insert(keys, n)
			end
		end
		table.sort(keys)
		for _, k in ipairs(keys) do
			if #bag >= Config.BagMax then break end
			local p = cleanPet(arrayGet(rawBag, k))
			if p then
				register(p)
				table.insert(bag, p)
			end
		end
	end
	for _, p in ipairs(overflow) do
		if #bag >= Config.BagMax then break end
		table.insert(bag, p)
	end
	d.bag = bag

	d.nid = math.max(int(raw.nid, 1, 1, 1e12), maxId + 1)
	for _, p in ipairs(fixLater) do
		p.id = d.nid
		d.nid += 1
	end

	-- idx
	local idx = {}
	if type(raw.idx) == "table" then
		for k, v in pairs(raw.idx) do
			if type(k) == "string" and type(v) == "number" and v == v then
				local s = tonumber(string.match(k, "^s(%d+)$"))
				if s and s >= 1 and s <= #Config.Species then
					local mask = bit32.band(math.floor(math.clamp(v, 0, 2 ^ 31)), 2 ^ #Config.Mutations - 1)
					if mask > 0 then
						idx[Config.IdxKey(s)] = mask
					end
				end
			end
		end
	end
	d.idx = idx

	-- codes
	local codes = {}
	if type(raw.codes) == "table" then
		for k, v in pairs(raw.codes) do
			if type(k) == "string" and Config.Codes[k] and v == true then
				codes[k] = true
			end
		end
	end
	d.codes = codes

	return d
end

----------------------------------------------------------------------------
-- Saving
----------------------------------------------------------------------------
local function saveEntry(uid: number, entry): boolean
	if disabled or not store or entry.noSave then
		return true
	end
	while entry.saving do
		task.wait(0.1)
	end
	if disabled then return true end
	entry.saving = true
	local success = false
	local lastErr = nil
	for attempt = 1, SAVE_TRIES do
		local ds = store :: DataStore
		local ok, err = pcall(function()
			ds:UpdateAsync(KEY_PREFIX .. uid, function(old)
				-- never overwrite data written by a newer schema
				if type(old) == "table" and type(old.schema) == "number" and old.schema > SCHEMA then
					return nil
				end
				local out = DataService.Sanitize(entry.data)
				out.lastOnline = os.time()
				if game.JobId ~= "" and not entry.releasing and not closing then
					out.session, out.sessionAt = game.JobId, os.time()
				end
				if uid > 0 then
					return out, { uid }
				end
				return out
			end)
		end)
		if ok then
			success = true
			break
		end
		lastErr = err
		if IS_STUDIO then
			disable(err)
			break
		end
		if attempt < SAVE_TRIES then
			task.wait(2 ^ attempt)
		end
	end
	entry.saving = false
	if not success and not disabled then
		warn("[SFM] Failed to save data for " .. tostring(uid) .. ": " .. tostring(lastErr))
	end
	return success
end

----------------------------------------------------------------------------
-- Public API
----------------------------------------------------------------------------
function DataService.Init()
	if initialized then return end
	initialized = true

	local ok, res = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok and res then
		store = res
	else
		disable(res)
	end

	-- autosave
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			if not disabled and store then
				local list = {}
				for uid, entry in pairs(entries) do
					if not entry.releasing then
						table.insert(list, { uid, entry })
					end
				end
				for _, pair in ipairs(list) do
					task.spawn(saveEntry, pair[1], pair[2])
					task.wait(0.5) -- spread the requests a little
				end
			end
		end
	end)

	game:BindToClose(function()
		closing = true
		if disabled or not store then
			return
		end
		local pending = 0
		for uid, entry in pairs(entries) do
			pending += 1
			task.spawn(function()
				saveEntry(uid, entry)
				pending -= 1
			end)
		end
		local t0 = os.clock()
		while pending > 0 and os.clock() - t0 < CLOSE_TIMEOUT do
			task.wait(0.1)
		end
	end)
end

-- Loads (yields). Returns (profile, status) where status is "loaded" | "new" | "memory" | "failed",
-- or (nil, "left") if the player left while loading.
function DataService.Load(player: Player)
	if not initialized then
		DataService.Init()
	end
	local uid = player.UserId

	-- a previous session of this user may still be saving (quick rejoin)
	local t0 = os.clock()
	while entries[uid] and entries[uid].releasing and os.clock() - t0 < 15 do
		task.wait(0.2)
	end
	local existing = entries[uid]
	if existing and existing.player == player then
		return existing.data, "cached"
	end

	local raw = nil
	local status = "new"
	if disabled or not store then
		status = "memory"
	else
		local ds = store :: DataStore
		local ok, res = false, nil
		for attempt = 1, LOAD_TRIES do
			ok, res = pcall(function()
				return ds:GetAsync(KEY_PREFIX .. uid)
			end)
			if ok then break end
			if IS_STUDIO then
				disable(res)
				break
			end
			warn("[SFM] Load attempt " .. attempt .. " failed for " .. uid .. ": " .. tostring(res))
			if player.Parent ~= Players then
				return nil, "left"
			end
			if attempt < LOAD_TRIES then
				task.wait(2 ^ (attempt - 1))
			end
		end
		if ok and game.JobId ~= "" then
			local function held(r: any): boolean
				return type(r) == "table" and type(r.session) == "string" and r.session ~= game.JobId
					and type(r.sessionAt) == "number" and os.time() - r.sessionAt < SESSION_FRESH
			end
			local tries = 0
			while held(res) and tries < SESSION_TRIES do
				tries += 1
				task.wait(SESSION_GAP)
				if player.Parent ~= Players then
					return nil, "left"
				end
				local ok2, res2 = pcall(function()
					local o = Instance.new("DataStoreGetOptions")
					o.UseCache = false
					return ds:GetAsync(KEY_PREFIX .. uid, o)
				end)
				if ok2 then res = res2 end
			end
		end
		if ok then
			raw = res
			status = if res == nil then "new" else "loaded"
		elseif disabled then
			status = "memory"
		else
			status = "failed"
		end
	end

	if player.Parent ~= Players then
		return nil, "left"
	end

	local profile = DataService.Sanitize(raw)
	entries[uid] = {
		player = player,
		data = profile,
		saving = false,
		releasing = false,
		noSave = status == "failed", -- never overwrite real data with a fresh profile
	}
	return profile, status
end

function DataService.Get(player: Player)
	local e = entries[player.UserId]
	if e and e.player == player then
		return e.data
	end
	return nil
end

function DataService.Save(player: Player): boolean
	local e = entries[player.UserId]
	if not e or e.player ~= player then
		return false
	end
	return saveEntry(player.UserId, e)
end

-- Saves and forgets the player's profile (yields).
function DataService.Release(player: Player)
	local uid = player.UserId
	local e = entries[uid]
	if not e or e.player ~= player or e.releasing then
		return
	end
	e.releasing = true
	saveEntry(uid, e)
	if entries[uid] == e then
		entries[uid] = nil
	end
end

-- Forgets the profile WITHOUT saving (e.g. player kicked before playing).
function DataService.Forget(player: Player)
	local e = entries[player.UserId]
	if e and e.player == player then
		entries[player.UserId] = nil
	end
end

-- true when this player's profile failed to load (noSave): Robux grants must not be confirmed this session
function DataService.IsSaveBlocked(player: Player): boolean
	local e = entries[player.UserId]
	return e ~= nil and e.player == player and e.noSave == true and not disabled
end

function DataService.IsPersistent(): boolean
	return not disabled and store ~= nil
end

return DataService
