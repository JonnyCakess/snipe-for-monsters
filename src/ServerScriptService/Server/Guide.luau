-- Snipe for Monsters :: what the line at the top says after the tutorial (one step at a time, texts in Config.Guide):
--   chest   OPEN THE FREE CHEST!       until the chest was opened once
--   equip   PEN FULL! ... EQUIP BEST   once, when the pen is full and something better waits in the backpack
--   hunter  TALK TO THE MONSTER HUNTER until the quest window was opened once
--   goal    the next gun or the next zone, whichever is closer; stays until reached, then the next one
-- A step that is ignored goes away for good (Config.Guide.ignore seconds); an ignored goal is quiet until the player
-- reaches any new gun or zone. d.guide is saved, so nothing comes back after a rejoin:
--   { chest / equip / hunter = 1 done | 2 ignored, step = shown step, t = seconds shown, n = steps + goals done,
--     goal = { k = "gun" | "zone", i = index }, quiet = guns + zones owned when the last goal was ignored }
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local Guide = {}
local G = Config.Guide
local ORDER = { "chest", "equip", "hunter" }

local function zones(d): number
	local n = 0
	for _, b in ipairs(Config.Biomes) do
		if d.range >= b.range then n += 1 end
	end
	return n
end

local function gunsOwned(d): number
	return math.max(d.bestGun or 1, d.gun)
end

-- pen full and at least one backpack monster earns more than the weakest one in the pen
function Guide.BetterWaits(d): boolean
	local weakest = math.huge
	for i = 1, d.cap do
		local p = d.pen[i]
		if not p then return false end
		weakest = math.min(weakest, Config.PetIncome(p))
	end
	for _, p in ipairs(d.bag) do
		if Config.PetIncome(p) > weakest then return true end
	end
	return false
end

local function done(g, id: string)
	g[id] = 1
	g.n += 1
	if g.step == id then g.step, g.t = nil, 0 end
end

-- the player did something: "chest" (opened), "equip" (EQUIP BEST or swapped one in), "hunter" (opened the quests)
function Guide.Did(d, id: string)
	if G and (id == "chest" or id == "equip" or id == "hunter") and not d.guide[id] then
		done(d.guide, id)
	end
end

local function pickGoal(d, income: number, gain: number): any
	local gi, zi = gunsOwned(d) + 1, zones(d) + 1
	local gun, zone = Config.Guns[gi], Config.Biomes[zi]
	local tg = if gun then math.max(0, gun.cost - d.cash) / math.max(income, 0.001) else math.huge
	local tz = if zone then (zone.range - d.range) / math.max(gain, 0.001) * Config.TrainAutoGap else math.huge
	if gun and tg <= tz then return { k = "gun", i = gi } end
	if zone then return { k = "zone", i = zi } end
	return nil
end

local function reached(d, goal): boolean
	return if goal.k == "gun" then gunsOwned(d) >= goal.i else zones(d) >= goal.i
end

-- called about once per second while the tutorial is done. ctx = { dt, income (per s), gain (range per hit), chestReady,
-- trained (hit the dummy just now), caught (caught something just now) }
function Guide.Tick(d, ctx)
	if not G then return end
	local g = d.guide
	-- done without being asked
	if not g.chest and d.chestAt > 0 then done(g, "chest") end
	if not g.hunter and (d.questRewards[1] or d.questRewards[2] or d.questRewards[3]) then done(g, "hunter") end
	if g.goal and reached(d, g.goal) then
		g.goal = nil
		g.n += 1
		if g.step == "goal" then g.step, g.t = nil, 0 end
	end
	if g.quiet and gunsOwned(d) + zones(d) > g.quiet then g.quiet = nil end

	local can = { chest = ctx.chestReady, equip = Guide.BetterWaits(d), hunter = true }
	-- the shown step stays until it is done, ignored or no longer possible; a goal makes room for a real step
	if g.step and g.step ~= "goal" and (g[g.step] or not can[g.step]) then g.step, g.t = nil, 0 end
	if g.step == nil or g.step == "goal" then
		for _, id in ipairs(ORDER) do
			if not g[id] and can[id] then
				g.step, g.t = id, 0
				break
			end
		end
	end
	if g.step == nil and not g.quiet then
		g.goal = g.goal or pickGoal(d, ctx.income, ctx.gain)
		if g.goal then g.step, g.t = "goal", 0 end
	end
	if not g.step then return end

	g.t += ctx.dt
	if g.step == "goal" then
		-- working on it keeps it alive
		if (g.goal.k == "zone" and ctx.trained) or (g.goal.k == "gun" and ctx.caught) then g.t = math.min(g.t, G.arrow) end
		if g.t >= G.ignoreGoal then
			g.quiet = gunsOwned(d) + zones(d)
			g.goal, g.step, g.t = nil, nil, 0
		end
	elseif g.t >= G.ignore then
		g[g.step] = 2
		g.step, g.t = nil, 0
	end
end

-- { text, target?, step, n } for the snapshot, or nil
function Guide.Objective(d): any
	local g = d.guide
	if not G or not g.step then return nil end
	local base = Config.Tutorial and #Config.Tutorial.steps or 0
	local text, target
	if g.step == "goal" then
		local goal = g.goal
		if not goal then return nil end
		if goal.k == "gun" then
			local gun = Config.Guns[goal.i]
			if d.cash >= gun.cost then
				text, target = string.format(G.gunBuy, gun.name), "gunShop"
			else
				text = string.format(G.gunSave, gun.name, Config.Money(gun.cost))
			end
		else
			local zone = Config.Biomes[goal.i]
			text, target = string.format(G.zone, Config.Format(zone.range), zone.name), "train"
		end
		if g.t > G.arrow then target = nil end -- the arrow only points the way at first, the line stays
	else
		text, target = G.steps[g.step].text, G.steps[g.step].target
	end
	return { text = string.upper(text), target = target, step = g.step, n = base + g.n }
end

-- any saved value -> a valid guide table. veteran = an old save that is far along: only the goals
function Guide.Sanitize(raw: any, veteran: boolean?): any
	local g: any = { n = 0, t = 0 }
	if type(raw) ~= "table" then
		if veteran then g.chest, g.equip, g.hunter = 1, 1, 1 end
		return g
	end
	for _, id in ipairs(ORDER) do
		if raw[id] == 1 or raw[id] == 2 then g[id] = raw[id] end
	end
	local function num(v: any, hi: number): number?
		return if type(v) == "number" and v >= 0 and v <= hi then v else nil
	end
	g.n = math.floor(num(raw.n, 1e6) or 0)
	g.quiet = num(raw.quiet, 1000)
	local go = raw.goal
	if type(go) == "table" and type(go.i) == "number" and ((go.k == "gun" and Config.Guns[go.i]) or (go.k == "zone" and Config.Biomes[go.i])) then
		g.goal = { k = go.k, i = go.i }
	end
	if (raw.step == "goal" and g.goal and not g.quiet) or (table.find(ORDER, raw.step) and not g[raw.step]) then
		g.step = raw.step
		g.t = num(raw.t, 1e5) or 0
	end
	return g
end

return Guide
