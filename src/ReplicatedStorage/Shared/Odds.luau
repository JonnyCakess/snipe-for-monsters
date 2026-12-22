-- Snipe for Monsters :: exact odds of every roll, computed from the same Config numbers the server rolls with.
-- Used by the shop's ODDS window (Roblox requires numeric odds before a paid random item or a luck boost is bought:
-- https://create.roblox.com/docs/production/monetization/paid-random-items) and by the server (fair quests).
-- Every list below is { fraction, ... } per tier and sums to 1. tests/balance/test_fixes.luau compares them with real rolls.
local Config = require(script.Parent:WaitForChild("Config"))

local Odds = {}

-- distribution of the product of the dice: { [luck] = probability }
function Odds.LuckDist(dice: { number }): { [number]: number }
	local dist: { [number]: number } = { [1] = 1 }
	for _, t in ipairs(dice) do
		local def = Config.Dice[t] or Config.Dice[1]
		local lo = def.min or 1
		local hi = math.max(lo, (def :: any).max or 6)
		local p = 1 / (hi - lo + 1)
		local nxt: { [number]: number } = {}
		for luck, q in pairs(dist) do
			for v = lo, hi do
				nxt[luck * v] = (nxt[luck * v] or 0) + q * p
			end
		end
		dist = nxt
	end
	return dist
end

-- mutation table with the odds that hold right now (Blizzard divides the Frost odds by frostLuck, like the server)
function Odds.Mutations(frostLuck: number?): { any }
	local fl = tonumber(frostLuck) or 1
	if fl <= 1 then return Config.Mutations end
	local t = {}
	for i, mu in ipairs(Config.Mutations) do
		t[i] = if mu.name == "Frost" then { name = mu.name, odds = math.max(1, mu.odds / fl) } else mu
	end
	return t
end

-- chance per tier of Config.RollTier(tbl, luck). minTier: everything below it becomes it (eggs, Lucky Snipes)
function Odds.Tiers(tbl: { any }, dist: { [number]: number }, mult: number?, minTier: number?): { number }
	local out = table.create(#tbl, 0)
	for luck, p in pairs(dist) do
		local f = (luck * (mult or 1)) ^ 0.75
		local left = p
		for i = #tbl, 2, -1 do
			local q = left * math.min(0.45, f / tbl[i].odds)
			out[i] += q
			left -= q
		end
		out[1] += left
	end
	for i = 1, (minTier or 1) - 1 do
		out[minTier :: number] += out[i]
		out[i] = 0
	end
	return out
end

-- a catch with these dice and this extra luck
function Odds.Catch(dice: { number }, mult: number?, lucky: boolean?, frostLuck: number?): { sizes: { number }, mutations: { number } }
	local dist = Odds.LuckDist(dice)
	local m = (mult or 1) * (if lucky then 3 else 1)
	return { sizes = Odds.Tiers(Config.Sizes, dist, m, if lucky then 2 else nil), mutations = Odds.Tiers(Odds.Mutations(frostLuck), dist, m) }
end

-- a bought egg opened with biome b as the highest unlocked one: species = { { s, chance } }
function Odds.Egg(kind: string, b: number, serverLuck: number?, frostLuck: number?): any
	local egg: any = (Config.Eggs :: any)[kind]
	local per = Config.SpeciesPerBiome
	local species = {}
	if kind == "Rainbow" then
		local sizes, muts = table.create(#Config.Sizes, 0), table.create(#Config.Mutations, 0)
		sizes[egg.size or 5] = 1
		muts[egg.mutation or 5] = 1
		for slot = 1, per do
			local s = (b - 1) * per + slot
			table.insert(species, { s = s, chance = Config.Rarities[Config.Species[s].rarity].weight / Config.BiomeWeight[b] })
		end
		return { species = species, sizes = sizes, mutations = muts }
	end
	local total = 0
	for i = 1, #egg.slots do total += egg.chances[i] or 1 end
	for i, slot in ipairs(egg.slots) do
		table.insert(species, { s = (b - 1) * per + slot, chance = (egg.chances[i] or 1) / total, beat = egg.beat and egg.beat[i] })
	end
	local dist = { [egg.luck or 1] = 1 }
	return { species = species, sizes = Odds.Tiers(Config.Sizes, dist, serverLuck, egg.minSize),
		mutations = Odds.Tiers(Odds.Mutations(frostLuck), dist, serverLuck) }
end

-- does one more die of type t change the roll? (8 dice at most: a full set only takes a BETTER die). set = snapshot.diceSet
function Odds.DieHelps(set: any, t: number): boolean
	if type(set) ~= "table" or #set < Config.MaxDice then return true end
	for _, have in ipairs(set) do
		if (tonumber(have) or 1) < t then return true end
	end
	return false
end

-- the dice after buying one more of type t (same rule as the server's diceSet)
function Odds.WithDie(set: { number }, t: number): { number }
	local out = table.clone(set)
	table.insert(out, t)
	table.sort(out, function(a, b) return a > b end)
	while #out > Config.MaxDice do table.remove(out) end
	return out
end

-- 0.1234 -> "12.3%", 0.0000093 -> "0.00093%"
function Odds.Percent(f: number): string
	local p = f * 100
	if p <= 0 then return "0%" end
	local s
	if p >= 10 then
		s = string.format("%.1f", p)
	elseif p >= 1 then
		s = string.format("%.2f", p)
	else
		s = string.format("%." .. math.min(12, 1 - math.floor(math.log10(p))) .. "f", p)
	end
	if string.find(s, ".", 1, true) then s = (s:gsub("0+$", "")); s = (s:gsub("%.$", "")) end
	return s .. "%"
end

return Odds
