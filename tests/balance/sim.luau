-- Economy simulation on the REAL Config (costs, gains, rolls, incomes). Time = ACTIVE play time (nothing offline).
-- bundled after tests/eggs/mock_server.luau by run.sh; prints CSV lines "ev,<profile>,<seed>,<seconds>,<kind>,<index>,<name>".
-- The shared herd is modelled like GameService: 8 wilds per zone, never despawning, replaced by a fresh roll when caught.
local Config = MOD_CONFIG
local floor, max, min = math.floor, math.max, math.min

-- WHAT-IF (PROPOSE = { range = {18}, gun = {21}, dummy = {23}, pen = {5} }): other numbers than the ones in Config
if PROPOSE then
	for i, v in ipairs(PROPOSE.range) do Config.Biomes[i].range = v end
	for i, v in ipairs(PROPOSE.gun) do Config.Guns[i].cost = v end
	for i, v in ipairs(PROPOSE.dummy) do Config.Dummies[i].cost = v end
	for i, v in ipairs(PROPOSE.pen) do Config.Caps[i][2] = v end
end

local PROFILES = {
	-- catch = seconds from one shot to the next (bullet cam + dice + card + walk back to the strip + gun drop + aiming),
	-- hit = seconds per training hit, switch = walking between the strip and the dummy, slots = how often pets are managed
	-- sensible: aims for the rarest monster it sees, taps while training, but fills the pen too (4 catches per training minute)
	-- speedrun: same skill, trains whenever the next zone is near. casual: holds still while training, shoots anything, misses 30 %,
	-- opens the pen screen every 15 minutes, buys half of what the popup offers, never uses the chest or the x2 bubble
	speedrun = { catch = 18, hit = 0.25, switch = 6, equipEvery = 60, chest = true, bubble = true, pick = "best", buyChance = 1, catchesPerTrain = 0 },
	sensible = { catch = 18, hit = 0.25, switch = 6, equipEvery = 60, chest = true, bubble = true, pick = "best", buyChance = 1, catchesPerTrain = 4 },
	casual   = { catch = 30, hit = 0.45, switch = 10, equipEvery = 900, chest = false, bubble = false, pick = "random", buyChance = 0.5, miss = 0.3 },
	passes   = { catch = 18, hit = 0.25, switch = 6, equipEvery = 60, chest = true, bubble = true, pick = "best", buyChance = 1, catchesPerTrain = 4, x2Cash = true, x2Range = true, x2Luck = true },
}

local function luckOf(d, p, rng)
	local luck = 1
	for _, t in ipairs(Config.Guns[d.gun].dice) do
		local def = Config.Dice[t]
		luck *= rng:NextInteger(def.min or 1, def.max or 6)
	end
	return luck * (if p.x2Luck then 2 else 1)
end

local function run(name: string, seed: number, hours: number)
	math.randomseed(seed)
	local p = PROFILES[name]
	local rng = Random.new()
	local d = { cash = 0, range = 0, gun = 1, dum = 1, cap = Config.StartCap, pen = {}, bag = {}, idx = {}, lucky = 0, charges = 0 }
	local t = 0
	local limit = hours * 3600
	local chestEnd, chestAt, lastEquip = 0, 0, 0
	local unlocked = 1
	local rarest, bestOdds = 0, 0
	local income, done = 0, 0
	local trainTotal, catches = 0, 0
	local function ev(kind, i, label) print(string.format("ev,%s,%d,%.0f,%s,%d,%s", name, seed, t, kind, i, label)) end
	local herd = {}
	for b = 1, #Config.Biomes do
		herd[b] = {}
		for i = 1, Config.WildPerBiome do herd[b][i] = Config.RollSpecies(b, rng) end
	end
	local function recount()
		income = 0
		for _, q in ipairs(d.pen) do income += Config.PetIncome(q) end
	end
	local function mul() return (1 + Config.IndexBonus * done) * (if p.x2Cash then 2 else 1) * (if t < chestEnd then 2 else 1) end
	local function pass(dt) d.cash += income * mul() * dt t += dt end
	local function equipBest()
		local all = {}
		for _, q in ipairs(d.pen) do table.insert(all, q) end
		for _, q in ipairs(d.bag) do table.insert(all, q) end
		table.sort(all, function(a, b) return Config.PetIncome(a) > Config.PetIncome(b) end)
		d.pen, d.bag = {}, {}
		for i, q in ipairs(all) do
			if i <= d.cap then table.insert(d.pen, q) else d.cash += Config.SellPrice(q) end
		end
		recount()
		lastEquip = t
	end
	local shown = {}
	local function buy()
		-- newest affordable gun / dummy is offered by the popup; the sensible player always takes it
		for i = #Config.Guns, d.gun + 1, -1 do
			if d.cash >= Config.Guns[i].cost then
				if p.buyChance >= 1 or not shown["g" .. i] or rng:NextNumber() < 0.05 then
					shown["g" .. i] = true
					if rng:NextNumber() <= p.buyChance then d.cash -= Config.Guns[i].cost d.gun = i ev("gun", i, Config.Guns[i].name) end
				end
				break
			end
		end
		for i = #Config.Dummies, d.dum + 1, -1 do
			if d.cash >= Config.Dummies[i].cost then
				if p.buyChance >= 1 or not shown["d" .. i] or rng:NextNumber() < 0.05 then
					shown["d" .. i] = true
					if rng:NextNumber() <= p.buyChance then d.cash -= Config.Dummies[i].cost d.dum = i ev("dummy", i, Config.Dummies[i].name) end
				end
				break
			end
		end
		for _, c in ipairs(Config.Caps) do
			if c[1] > d.cap then
				if d.cash >= c[2] and rng:NextNumber() <= p.buyChance then d.cash -= c[2] d.cap = c[1] ev("pen", c[1], c[1] .. " slots") end
				break
			end
		end
	end
	local function chest()
		if p.chest and t >= chestAt then chestEnd = t + Config.ChestBoostSeconds chestAt = t + Config.ChestCooldown pass(4) end
	end
	local function rangePerSec()
		return Config.Dummies[d.dum].gain / p.hit * (if t < chestEnd then 2 else 1) * (if p.x2Range then 2 else 1) * (if p.bubble then 1.6 else 1)
	end
	local function train(seconds)
		pass(p.switch)
		local stop = t + seconds
		while t < stop do
			pass(1)
			trainTotal += 1
			d.range += rangePerSec()
			local nb = Config.Biomes[unlocked + 1]
			if nb and d.range >= nb.range then
				unlocked += 1
				ev("zone", unlocked, nb.name)
				return
			end
		end
	end
	local function snipe()
		pass(p.catch)
		if p.miss and rng:NextNumber() < p.miss then return end
		local b, k
		if p.pick == "best" then
			local best = -1
			for bb = max(1, unlocked - 2), unlocked do
				for i, s in ipairs(herd[bb]) do
					local v = Config.Species[s].income * (if d.idx[s] then 1 else 1.3)
					if v > best then best, b, k = v, bb, i end
				end
			end
		else
			b = max(1, unlocked - (if rng:NextNumber() < 0.6 then 0 else rng:NextInteger(0, 3)))
			k = rng:NextInteger(1, #herd[b])
		end
		local s = herd[b][k]
		herd[b][k] = Config.RollSpecies(b, rng)
		catches += 1
		local luck = luckOf(d, p, rng)
		local isLucky = d.charges > 0
		if isLucky then luck *= 3 d.charges -= 1 end
		d.lucky += 1
		if d.lucky >= Config.LuckyN then d.lucky = 0 d.charges += 1 end
		local z = Config.RollTier(Config.Sizes, luck, rng)
		if isLucky then z = max(z, 2) end
		local pet = { s = s, z = z, m = Config.RollTier(Config.Mutations, luck, rng) }
		local odds = Config.Odds(pet)
		if odds > bestOdds then bestOdds = odds end
		local r = Config.Species[s].rarity
		if r > rarest then rarest = r ev("rarity", r, Config.Rarities[r].name) end
		if z >= 4 and not shown.huge then shown.huge = true ev("roll", 4, "Huge or bigger") end
		if pet.m >= 3 and not shown.gold then shown.gold = true ev("roll", 3, "Gold or better") end
		if not d.idx[s] then
			d.idx[s] = true
			done = 0
			for bb = 1, #Config.Biomes do
				local all = true
				for i = 1, 8 do if not d.idx[(bb - 1) * 8 + i] then all = false break end end
				if all then done += 1 end
			end
		end
		if #d.pen < d.cap then table.insert(d.pen, pet) recount()
		elseif #d.bag < Config.BagMax then table.insert(d.bag, pet)
		else d.cash += Config.SellPrice(pet) end
		if t - lastEquip >= p.equipEvery then equipBest() end
	end
	-- tutorial: one catch, the $1 dummy, 25 range
	ev("start", 0, "spawn")
	pass(25) -- help window, walk to the strip
	snipe()
	while d.cash < 1 do pass(1) end
	d.cash -= 1
	train(120)
	local nextMark, since = 600, 0
	local packs = 1 -- PACKS = { { at = seconds, cash = seconds of income | range = part of the way to the next zone
	-- | egg = "Scaled" / "Rainbow" }, ... }
	while t < limit do
		while PACKS and PACKS[packs] and t >= PACKS[packs].at do
			local k = PACKS[packs]
			packs += 1
			if k.cash then d.cash += income * (1 + Config.IndexBonus * done) * k.cash end
			if k.egg then
				local e = (Config.Eggs :: any)[k.egg]
				local s, pet
				if k.egg == "Rainbow" then
					pet = { s = Config.RollSpecies(unlocked, rng), z = e.size, m = e.mutation }
				else
					local x, slot = rng:NextNumber() * 100, #e.slots
					for i, c in ipairs(e.chances) do x -= c if x < 0 then slot = i break end end
					pet = { s = (unlocked - 1) * 8 + e.slots[slot], z = max(e.minSize, Config.RollTier(Config.Sizes, e.luck, rng)), m = Config.RollTier(Config.Mutations, e.luck, rng) }
					local best = 0
					for _, q in ipairs(d.pen) do best = max(best, Config.PetIncome(q)) end
					local want = best * (1 + e.beat[slot] / 100)
					if Config.PetIncome(pet) < want then pet.x = want / Config.PetIncome(pet) end
				end
				table.insert(d.bag, pet)
				equipBest()
			end
			local nb = Config.Biomes[unlocked + 1]
			if k.range and nb then
				d.range += k.range * (nb.range - Config.Biomes[unlocked].range)
				while Config.Biomes[unlocked + 1] and d.range >= Config.Biomes[unlocked + 1].range do unlocked += 1 ev("zone", unlocked, Config.Biomes[unlocked].name) end
			end
		end
		chest()
		buy()
		local nb = Config.Biomes[unlocked + 1]
		if p.pick == "best" then
			local tz = if nb then (nb.range - d.range) / rangePerSec() else math.huge
			local nd = Config.Dummies[d.dum + 1]
			local td = if nd and income > 0 then max(0, nd.cost - d.cash) / (income * mul()) else math.huge
			-- the next zone is close, or the next dummy is much further away than the training itself: train; else snipe
			if nb and since >= p.catchesPerTrain and (tz <= 300 or tz < td) then since = 0 train(60) else since += 1 snipe() end
		else
			if nb and rng:NextNumber() < 0.12 then train(60) else snipe() end
		end
		while t >= nextMark do
			print(string.format("st,%s,%d,%d,%.6g,%.6g,%.6g,%d,%d,%d,%d,%d,%d,%.4g,%d", name, seed, nextMark, d.cash, income * mul(), d.range, d.gun, d.dum, d.cap, unlocked, done, catches, bestOdds, trainTotal))
			nextMark += 600
		end
	end
end
for _, name in ipairs(WHO or { "speedrun", "sensible", "casual", "passes" }) do
	for seed = 1, SEEDS do run(name, seed, HOURS) end
end
