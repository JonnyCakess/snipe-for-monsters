-- Snipe for Monsters :: server game logic (per-player state, income, shared wild herd, remotes).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))
local Odds = require(Shared:WaitForChild("Odds"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local Server = script.Parent
local PlotService = require(Server:WaitForChild("PlotService"))
local DataService = require(Server:WaitForChild("DataService"))
local Guide = require(Server:WaitForChild("Guide"))
local Hold = require(Server:WaitForChild("HoldService"))

local GameService = {}

-- v11 hooks for TagService (set by it; each call is pcall'd and never blocks the game):
--   Loaded(player)          after the player's profile is loaded and the join finished
--   PassOwned(player, key)  the player really OWNS a game pass (Roblox check on join or a purchase; not admin toggles)
GameService.Hooks = {} :: { [string]: any }
-- v23: more than one listener per hook (GameService.On); FriendService, FunnelService and BossService use it. More names:
--   Leaving(player, data) / Tutorial(player, step) / Zone(player, b) / Gun(player, i) / SkipTutorial(player) / Invite(player)
--   Friend(player, n) / BossWin(player, boss, first)
local listeners: { [string]: { any } } = {}
function GameService.On(name: string, fn: (...any) -> ())
	listeners[name] = listeners[name] or {}
	table.insert(listeners[name], fn)
end
-- v23: extra cash multipliers fn(data) -> number, and extra snapshot fields fn(st, out)
GameService.CashBonus = {} :: { any }
GameService.SnapExtra = {} :: { any }

local function fireHook(name: string, ...)
	for _, l in ipairs(listeners[name] or {}) do
		task.spawn(function(...)
			local ok, err = pcall(l, ...)
			if not ok then warn("[SFM] listener " .. name .. " failed: " .. tostring(err)) end
		end, ...)
	end
	local fn = GameService.Hooks[name]
	if type(fn) == "function" then
		task.spawn(function(...)
			local ok, err = pcall(fn, ...)
			if not ok then
				warn("[SFM] hook " .. name .. " failed: " .. tostring(err))
			end
		end, ...)
	end
end

local StateRemote = Net.Get("State")
local WildSpawnRemote = Net.Get("WildSpawn")
local WildRemoveRemote = Net.Get("WildRemove")
local NotifyRemote = Net.Get("Notify")
local TrainHitRemote = Net.Get("TrainHit")
local ShootRemote = Net.Get("Shoot")
local ActionRemote = Net.Get("Action")
local AnnounceRemote = Net.Get("Announce")

local GOLD = Color3.fromRGB(255, 205, 60)
local GREEN = Color3.fromRGB(90, 230, 110)
local RED = Color3.fromRGB(255, 80, 80)

local FLUSH_MIN = 0.25
local FLUSH_MAX = 1
local TRAIN_SLACK = 0.02
local SHOT_SLACK = 0.05
local MAX_NUMBER = 1e300
local ACTION_BURST, ACTION_RATE = 25, 12 -- Action remote: calls at once / refilled per second (every pen change redraws for everyone)

local SPB = Config.SpeciesPerBiome or 6
local TRAIN2X = Config.Train2x or { seconds = 15, cooldown = 8 }
local TRAIN2X_ACTIVE_GAP = 12 -- s since the last train hit that still counts as "training" (loose check)
local EVENTS = Config.Events or {
	every = 1800,
	list = {
		{ id = "GoldenSun", name = "GOLDEN SUN", seconds = 300, cash = 2, color = Color3.fromRGB(255, 200, 40) },
		{ id = "Blizzard", name = "BLIZZARD", seconds = 300, frostLuck = 5, color = Color3.fromRGB(150, 220, 255) },
	},
}
local QUESTS = Config.Quests or {}
local QUEST_TEMPLATES = QUESTS.templates or {}
local QUEST_REWARDS = QUESTS.rewards or { { kind = "cash", seconds = 600 }, { kind = "boost", seconds = 600 }, { kind = "egg" } }
local ANNOUNCE_MIN = (Config.Announce and Config.Announce.minOdds) or 5000
local MAX_DICE = Config.MaxDice or 8
local DICE_UP_MAX = Config.DiceUpMax or 8
local TUTORIAL = Config.Tutorial or { range = 25, dummyCost = 1, steps = {} }
local TUT_STEPS = TUTORIAL.steps or {}
local TUT_DONE = #TUT_STEPS + 1
local SPAWN_ANN = Config.SpawnAnnounce or { minRarity = 6, topTiers = 2, gap = 20 }
local PRODUCTS = Config.Products or {}
local GAMEPASSES = Config.Gamepasses or {}
local EGGS = Config.Eggs or {}
local MAX_RECEIPTS = 100
local LEADERBOARD_EVERY = 30

local FROST = 6
for i, mu in ipairs(Config.Mutations) do
	if mu.name == "Frost" then
		FROST = i
	end
end

-- P[player] = per-player state (see newState)
local P = {}
local deliverCatch -- forward declaration (defined below)
local applyRange -- forward declaration (defined below)
local checkPolicy -- forward declaration (defined in the Robux section)
local checkPasses -- forward declaration (defined in the Robux section)
local chestWait -- forward declaration (next to Actions.Chest)
local grantQuestReward -- forward declaration (defined next to Actions.QuestClaim)
local lbDueAt = 0 -- next leaderboard push (os.time); pulled forward on join/leave
local joining = {} -- players whose join is in progress
local initialized = false

-- v4: ONE shared wild herd for the whole server (id -> { id, s, b, seed, t0 })
local herd = {}
local nextWildId = 1
local herdRng = Random.new()
local lastSpawnAnn = -math.huge -- os.clock() of the last server-wide spawn announcement

----------------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------------
local function plotCall(fnName: string, ...)
	local fn = PlotService[fnName]
	if type(fn) ~= "function" then
		warn("[SFM] PlotService." .. fnName .. " missing")
		return nil
	end
	local ok, res = pcall(fn, ...)
	if not ok then
		warn("[SFM] PlotService." .. fnName .. " error: " .. tostring(res))
		return nil
	end
	return res
end

-- like plotCall, but for APIs that WORLD-PLOT adds in parallel: silent if missing, warns once per error
local quietWarned = {}
local function plotCallQuiet(fnName: string, ...)
	local fn = PlotService[fnName]
	if type(fn) ~= "function" then
		return nil
	end
	local ok, res = pcall(fn, ...)
	if not ok then
		if not quietWarned[fnName] then
			quietWarned[fnName] = true
			warn("[SFM] PlotService." .. fnName .. " error: " .. tostring(res))
		end
		return nil
	end
	return res
end

-- game passes owned (runtime only, keyed by profile table; re-checked on join)
local passesOf = setmetatable({}, { __mode = "k" })
local function hasPass(d, key: string): boolean
	local t = passesOf[d]
	return t ~= nil and t[key] == true
end

-- 1234567 -> "1,234,567" (falls back to Config.Format for huge numbers)
local function commas(n: number): string
	if n ~= n or n >= 1e15 then
		return Config.Format(n)
	end
	local s = tostring(math.floor(n + 0.5))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	if string.sub(out, 1, 1) == "," then
		out = string.sub(out, 2)
	end
	return out
end

-- round to 3 significant digits so pack amounts read nicely ("+$650K")
local function nice3(x: number): number
	if x < 100 then return math.floor(x + 0.5) end
	local p = 10 ^ (math.floor(math.log10(x)) - 2)
	return math.floor(x / p + 0.5) * p
end

local function notify(player: Player, text: string, color: Color3?)
	if player.Parent == Players then
		NotifyRemote:FireClient(player, text, color)
	end
end

local function isInt(v: any, lo: number, hi: number): boolean
	return type(v) == "number" and v == v and v % 1 == 0 and v >= lo and v <= hi
end

local function addCash(d, n: number)
	if n ~= n then return end
	d.cash = math.clamp(d.cash + n, 0, MAX_NUMBER)
end

-- v20.5: monsters out of a Monster Egg (pet.b percent) keep up: they always earn at least b% more than the player's best monster
-- that did not come out of such an egg (pen + bag). Only ever upwards, so selling the best one takes nothing away.
-- Egg monsters are left out of "best": otherwise two of them would push each other up for ever.
local function keepUp(d): boolean
	local best, eggs = 0, {}
	local function look(p)
		if type(p) ~= "table" then return end
		if p.b then table.insert(eggs, p) else best = math.max(best, Config.PetIncome(p)) end
	end
	for i = 1, d.cap do look(d.pen[i]) end
	for _, p in ipairs(d.bag) do look(p) end
	local changed = false
	for _, p in ipairs(eggs) do
		local want = best * (1 + p.b / 100)
		local x = math.max(1, tonumber(p.x) or 1)
		local natural = Config.PetIncome(p) / x
		if natural > 0 and natural * x < want * 0.9995 then
			p.x = math.floor((want / natural) * 1000 + 0.999) / 1000
			changed = true
		end
	end
	return changed
end

-- eggs hatched before v20.4 only have the boost: find the percent that fits it best (at least the smallest one)
local function nameOldEggs(d)
	local best, old = 0, {}
	local function look(p)
		if type(p) ~= "table" or p.b then return end
		if (tonumber(p.x) or 1) > 1 and not (Config.Species[p.s] and (Config.Species[p.s] :: any).event) then table.insert(old, p) else best = math.max(best, Config.PetIncome(p)) end
	end
	for i = 1, d.cap do look(d.pen[i]) end
	for _, p in ipairs(d.bag) do look(p) end
	local beat = EGGS.Scaled and EGGS.Scaled.beat
	if not beat or #beat == 0 then return end
	for _, p in ipairs(old) do
		local pct = if best > 0 then (Config.PetIncome(p) / best - 1) * 100 else 0
		local fit = beat[1]
		for _, v in ipairs(beat) do
			if pct >= v * 0.98 then fit = v end
		end
		p.b = fit
	end
end

local function copyPet(p)
	return { id = p.id, s = p.s, z = p.z, m = p.m, x = p.x, b = p.b }
end

local function boostOn(d): boolean
	return os.time() < d.boostEnd
end

local function completedBiomes(d): number
	local n = 0
	for b, biome in ipairs(Config.Biomes) do
		local all = true
		for r = 1, SPB do
			local s = (b - 1) * SPB + r
			if Config.Species[s] and not d.idx[Config.IdxKey(s)] then
				all = false
				break
			end
		end
		if all then n += 1 end
	end
	return n
end

local function indexMul(d): number
	return 1 + Config.IndexBonus * completedBiomes(d)
end

-- global weather event state
local curEvent = nil -- { def, endsAt }
local nextEvent = nil -- { def, at }
local warnedNext = false

local function eventMul(field: string): number
	if curEvent and os.time() < curEvent.endsAt then
		local v = curEvent.def[field]
		if type(v) == "number" and v > 0 then
			return v
		end
	end
	return 1
end

-- v10 admin SERVER LUCK (AdminService -> GameService.Admin.SetServerLuck): multiplies every catch's luck in this server
-- while os.time() < endsAt. Mirrored to ReplicatedStorage attributes SFM_ServerLuck / SFM_ServerLuckEnd for the HUD banner.
local serverLuck = { mult = 1, endsAt = 0, global = false }

local function serverLuckMul(): number
	if serverLuck.mult > 1 and os.time() < serverLuck.endsAt then
		return serverLuck.mult
	end
	return 1
end

local function train2xOn(d): boolean
	return os.time() < d.train2xEnd
end

local function cashMul(d): number
	local m = (if boostOn(d) then 2 else 1) * indexMul(d) * eventMul("cash") * (if hasPass(d, "x2Cash") then 2 else 1)
	for _, fn in ipairs(GameService.CashBonus) do -- v23: friends here, boss trophies
		m *= fn(d)
	end
	return m
end

local function rangeMul(d): number
	return (if boostOn(d) then 2 else 1) * (if train2xOn(d) then 2 else 1) * (if hasPass(d, "x2Range") then 2 else 1)
end

local function baseIncome(d): number
	local sum = 0
	for i = 1, d.cap do
		local p = d.pen[i]
		if p then
			sum += Config.PetIncome(p)
		end
	end
	return sum
end

local function unlockedCount(range: number): number
	local n = 0
	for _, biome in ipairs(Config.Biomes) do
		if range >= biome.range then
			n += 1
		end
	end
	return n
end

-- species of biome b weighted by Config.Rarities[species.rarity].weight
local function pickSpecies(b: number, rng: Random): number
	local total = 0
	local list = {}
	for slot = 1, SPB do
		local s = (b - 1) * SPB + slot
		local sp = Config.Species[s]
		if sp then
			local rar = Config.Rarities[sp.rarity or slot]
			local w = (rar and rar.weight) or 1
			if w > 0 then
				total += w
				table.insert(list, { s, w })
			end
		end
	end
	if #list == 0 then
		return 1
	end
	local x = rng:NextNumber() * total
	for _, e in ipairs(list) do
		x -= e[2]
		if x < 0 then
			return e[1]
		end
	end
	return list[#list][1]
end

-- list of dice type indices for gun g
local function gunDice(g: number): { number }
	if type(Config.GunDice) == "function" then
		local ok, res = pcall(Config.GunDice, g)
		if ok and type(res) == "table" and #res > 0 then
			return res
		end
	end
	local gun = Config.Guns[g]
	if not gun then return { 1 } end
	if type(gun.dice) == "table" and #gun.dice > 0 then
		return gun.dice
	end
	local n = if type(gun.dice) == "number" then math.max(1, math.floor(gun.dice)) else 1
	return table.create(n, gun.diceType or 1)
end

-- gun dice + bought upgrade dice, highest types first, capped at Config.MaxDice
local function diceSet(d): { number }
	local types = table.clone(gunDice(d.gun))
	for t = 1, #Config.Dice do
		local n = (d.diceUp and d.diceUp[t]) or 0
		for _ = 1, n do
			table.insert(types, t)
		end
	end
	table.sort(types, function(a, b) return a > b end)
	while #types > MAX_DICE do
		table.remove(types)
	end
	return types
end

-- mutation table used for rolls (Blizzard divides Frost odds by frostLuck)
local function mutationTable()
	local fl = eventMul("frostLuck")
	if fl <= 1 or not Config.Mutations[FROST] then
		return Config.Mutations
	end
	local t = {}
	for i, mu in ipairs(Config.Mutations) do
		if i == FROST and type(mu.odds) == "number" then
			t[i] = setmetatable({ odds = math.max(1, mu.odds / fl) }, { __index = mu })
		else
			t[i] = mu
		end
	end
	return t
end

local function luckTag(odds: number)
	local best = nil
	for _, t in ipairs(Config.LuckTags or {}) do
		if type(t.odds) == "number" and odds >= t.odds and (best == nil or t.odds > best.odds) then
			best = t
		end
	end
	if best then
		return best.text, best.color
	end
	return nil, nil
end

----------------------------------------------------------------------------
-- Quests (daily bounties)
----------------------------------------------------------------------------
local function questDayNow(): number
	return (os.time() - (QUESTS.resetOffset or 0)) // 86400
end

local function nextQuestReset(): number
	return (questDayNow() + 1) * 86400 + (QUESTS.resetOffset or 0)
end

local function incomeBasis(d): number
	return math.max(baseIncome(d) * indexMul(d), d.bestIncome or 0)
end

local function questParamName(kind: string, p: number?): string
	if not p then return "" end
	local list = if kind == "catchRarity" then Config.Rarities
		elseif kind == "size" then Config.Sizes
		elseif kind == "mutation" then Config.Mutations
		else nil
	local e = list and list[p]
	return if e then string.upper(e.name) else ""
end

local DEFAULT_TEXT = {
	catch = "Catch %d monsters",
	catchRarity = "Catch %d %s or better monsters",
	train = "Hit the dummy %d times",
	earn = "Earn %s",
	mutation = "Catch %d %s or better mutations",
	size = "Catch %d %s or bigger monsters",
}

local function questText(q): string
	local tpl = QUEST_TEMPLATES[q.t]
	if not tpl then return "" end
	local kind = tpl.kind or "catch"
	local text = tpl.text or DEFAULT_TEXT[kind] or "Catch %d monsters"
	local goalStr
	if kind == "earn" then
		goalStr = if string.find(text, "%$%%") then Config.Format(q.goal) else Config.Money(q.goal)
	else
		goalStr = tostring(math.floor(q.goal))
	end
	local paramStr = questParamName(kind, q.p)
	local n = 0
	local out = string.gsub(text, "%%[ds]", function()
		n += 1
		return if n == 1 then goalStr else paramStr
	end)
	return out
end

local function newQuest(st, exclude: { [number]: boolean })
	local d = st.data
	local rng = st.rng
	local pool = {}
	for i in ipairs(QUEST_TEMPLATES) do
		if not exclude[i] then table.insert(pool, i) end
	end
	if #pool == 0 then
		for i in ipairs(QUEST_TEMPLATES) do table.insert(pool, i) end
	end
	if #pool == 0 then return nil end
	local t = pool[rng:NextInteger(1, #pool)]
	local tpl = QUEST_TEMPLATES[t]
	local kind = tpl.kind or "catch"
	local base = tonumber(tpl.base) or tonumber(tpl.goal) or 10
	local goal, p
	if kind == "earn" then
		local secs = tonumber(tpl.seconds) or base
		if secs < 60 then secs *= 60 end -- small numbers are minutes
		goal = math.max(tonumber(tpl.earnMin) or tonumber(tpl.min) or 500, math.floor(incomeBasis(d) * secs))
	else
		goal = math.max(1, math.floor(base * rng:NextNumber(0.8, 1.4) + 0.5))
		if kind == "catchRarity" then
			p = tonumber(tpl.rarity) or tonumber(tpl.min) or tonumber(tpl.param) or 3
			-- scale with progress: best rarity of the highest unlocked biome - 2 (see Config.Quests note)
			local hb = Config.Biomes[math.max(1, unlockedCount(d.range))]
			if hb and type(hb.rarities) == "table" then
				local best = 1
				for _, r in ipairs(hb.rarities) do best = math.max(best, r) end
				p = math.clamp(math.max(p, best - 2), 1, #Config.Rarities)
			end
		elseif kind == "size" then
			p = tonumber(tpl.size) or tonumber(tpl.min) or tonumber(tpl.param) or 4
			-- a starter gun rolls HUGE about once in 60 catches: ask for the biggest size this player's dice give at
			-- least once in 12 catches (BIG at worst)
			local sizes = Odds.Catch(diceSet(d)).sizes
			while p > 2 do
				local chance = 0
				for z = p, #sizes do chance += sizes[z] end
				if chance >= 1 / 12 then break end
				p -= 1
			end
		elseif kind == "mutation" then
			p = tonumber(tpl.mutation) or tonumber(tpl.min) or tonumber(tpl.param) or 2
		end
	end
	return { t = t, goal = goal, progress = 0, rerolled = false, p = p }
end

local function regenQuests(st)
	local d = st.data
	d.quests = {}
	local used = {}
	for _ = 1, 3 do
		local q = newQuest(st, used)
		if not q then break end
		used[q.t] = true
		table.insert(d.quests, q)
	end
	d.questRewards = { false, false, false }
	d.questDay = questDayNow()
end

local function questsDone(d): number
	local n = 0
	for _, q in ipairs(d.quests) do
		if q.progress >= q.goal then n += 1 end
	end
	return n
end

-- returns true if quests were reset. Rewards that were earned but not collected are paid out first, not lost.
local function ensureQuests(st): boolean
	local d = st.data
	if #QUEST_TEMPLATES == 0 then return false end
	if d.questDay ~= questDayNow() or #d.quests ~= 3 then
		if d.questDay >= 0 and #d.quests == 3 and P[st.player] == st then
			local n, paid = questsDone(d), false
			for i = 1, n do
				if not d.questRewards[i] then
					grantQuestReward(st, i)
					paid = true
				end
			end
			if paid then notify(st.player, "YESTERDAY'S QUEST REWARDS WERE ADDED FOR YOU!", GOLD) end
		end
		regenQuests(st)
		return true
	end
	return false
end

-- kind: "catch" (pet) | "train" | "earn" (amount) | ...
local function questProgress(st, kind: string, amount: number, pet)
	local d = st.data
	local changed = false
	for _, q in ipairs(d.quests) do
		local tpl = QUEST_TEMPLATES[q.t]
		if tpl and q.progress < q.goal then
			local qk = tpl.kind or "catch"
			local add = 0
			if kind == "catch" and pet then
				if qk == "catch" then
					add = 1
				elseif qk == "catchRarity" then
					local sp = Config.Species[pet.s]
					if sp and (sp.rarity or 1) >= (q.p or 1) then add = 1 end
				elseif qk == "mutation" then
					if pet.m >= math.max(2, q.p or 2) then add = 1 end
				elseif qk == "size" then
					if pet.z >= (q.p or 4) then add = 1 end
				end
			elseif kind == qk then
				add = amount
			end
			if add > 0 then
				q.progress = math.min(q.goal, q.progress + add)
				changed = true
				if q.progress >= q.goal then
					notify(st.player, "QUEST COMPLETE: " .. string.upper(questText(q)) .. "!", GOLD)
				end
			end
		end
	end
	if changed then st.dirty = true end
end

----------------------------------------------------------------------------
-- v3: dice upgrades, tutorial, Robux pack amounts
----------------------------------------------------------------------------
-- step i done? (auto conditions; step 2 is also completed by the $1 Wood purchase in BuyDummySign)
local function tutorialStepDone(d, step: number): boolean
	if step == 1 then
		return next(d.idx) ~= nil
	elseif step == 2 then
		return d.dum >= 2
	elseif step == 3 then
		return d.range >= (TUTORIAL.range or 25)
	elseif step == 4 then
		return (d.bestGun or d.gun) >= 2
	end
	return true
end

local function tutorialCheck(st)
	local d = st.data
	local changed = false
	while d.tutorial < TUT_DONE and tutorialStepDone(d, d.tutorial) do
		d.tutorial += 1
		changed = true
	end
	if changed then
		st.dirty = true
		fireHook("Tutorial", st.player, d.tutorial)
		if d.tutorial >= TUT_DONE then
			notify(st.player, "HAPPY SNIPING!", GOLD)
		end
	end
end

local function objectiveOf(d)
	local step = TUT_STEPS[d.tutorial]
	if not step then return Guide.Objective(d) end
	return { text = step.text, target = step.target, step = d.tutorial, n = d.tutorial - 1 }
end

-- range gap between the player's highest unlocked biome and the next one
local function rangeGap(d): number
	local u = math.max(1, unlockedCount(d.range))
	local cur = Config.Biomes[u].range
	local nxt = Config.Biomes[u + 1]
	if nxt then
		return nxt.range - cur
	end
	return math.max(d.range, cur) * 0.25
end

-- progress-scaled amount of a product (Money: cash, Range: range, others: static amount)
local function productAmount(d, prod): number
	if prod.section == "Money" then
		local v = incomeBasis(d) * (prod.seconds or 600)
		return nice3(math.max(prod.min or prod.amount or 0, v))
	elseif prod.section == "Range" then
		local v = rangeGap(d) * (prod.k or 1)
		return nice3(math.max(prod.min or prod.amount or 0, v))
	end
	return prod.amount or 1
end

local function productAmounts(d)
	local t = {}
	for _, prod in ipairs(PRODUCTS) do
		t[prod.key] = productAmount(d, prod)
	end
	return t
end

local function nextCapOf(d)
	for _, c in ipairs(Config.Caps) do
		if c[1] > d.cap then
			return c
		end
	end
	return nil
end

-- v14: placed eggs. d.eggs counts every unopened egg; d.eggsPlaced only says which of them stand in the pen.
local EGG_SPOTS = #(Config.EggSpots or {})
local function eggAt(d, slot: number): (string?, number?)
	for i, e in ipairs(d.eggsPlaced) do
		if e.slot == slot then
			return e.k, i
		end
	end
	return nil, nil
end

local function eggSlots(d): { any }
	local t = table.create(EGG_SPOTS, false)
	for _, e in ipairs(d.eggsPlaced) do
		t[e.slot] = e.k
	end
	return t
end

----------------------------------------------------------------------------
-- State snapshot
----------------------------------------------------------------------------
local function snapshot(st)
	local d = st.data
	local pen = table.create(d.cap, false)
	for i = 1, d.cap do
		local p = d.pen[i]
		pen[i] = if p then copyPet(p) else false
	end
	local bag = table.create(#d.bag)
	for i, p in ipairs(d.bag) do
		bag[i] = copyPet(p)
	end
	local idx = {}
	for k, v in pairs(d.idx) do
		idx[k] = v
	end
	local codes = {}
	for k, v in pairs(d.codes) do
		codes[k] = v
	end
	local cm = cashMul(d)
	local quests = {}
	for i, q in ipairs(d.quests) do
		local tpl = QUEST_TEMPLATES[q.t]
		quests[i] = {
			id = (tpl and tpl.id) or q.t,
			text = questText(q),
			kind = (tpl and tpl.kind) or "catch",
			goal = q.goal,
			progress = q.progress,
			done = q.progress >= q.goal,
			rerolled = q.rerolled,
		}
	end
	local ev = false
	if curEvent and os.time() < curEvent.endsAt then
		ev = { id = curEvent.def.id, name = curEvent.def.name, endsAt = curEvent.endsAt, color = curEvent.def.color }
	end
	local nev = false
	if nextEvent then
		nev = { id = nextEvent.def.id, name = nextEvent.def.name, at = nextEvent.at, color = nextEvent.def.color }
	end
	local passes = {}
	for _, gp in ipairs(GAMEPASSES) do
		passes[gp.key] = hasPass(d, gp.key)
	end
	local out = {
		cash = d.cash,
		income = baseIncome(d) * cm,
		range = d.range,
		gun = d.gun,
		dum = d.dum,
		cap = d.cap,
		pen = pen,
		bag = bag,
		idx = idx,
		lucky = d.lucky,
		boostEnd = d.boostEnd,
		chestAt = d.chestAt,
		cashMul = cm,
		rangeMul = rangeMul(d),
		done = completedBiomes(d),
		unlocked = unlockedCount(d.range),
		codes = codes,
		seen = d.seen,
		plot = st.plot,
		serverTime = os.time(),
		train2xEnd = d.train2xEnd,
		train2xReadyAt = d.train2xReadyAt,
		event = ev,
		nextEvent = nev,
		quests = quests,
		questsDone = questsDone(d),
		questsReset = nextQuestReset(),
		questRewards = { d.questRewards[1] == true, d.questRewards[2] == true, d.questRewards[3] == true },
		bestIncome = d.bestIncome,
		ownedGuns = d.bestGun or d.gun,
		-- v3
		luckyCharges = d.luckyCharges,
		luckyOn = d.luckyOn ~= false,
		luckyN = Config.LuckyN,
		diceUp = table.clone(d.diceUp),
		diceSet = diceSet(d),
		passes = passes,
		paidRandom = st.paidRandom == true, -- may buy random items / luck (Roblox policy); false until we know
		productAmounts = productAmounts(d),
		objective = objectiveOf(d),
		tutorial = d.tutorial,
		tutSkip = d.tutSkip == true, -- v21: no moving tutorial for this player (Client/Tutorial)
		eggs = { Scaled = d.eggs.Scaled or 0, Rainbow = d.eggs.Rainbow or 0 }, -- owned, placed ones included
		eggSlots = eggSlots(d), -- [1..3] = kind | false
		bestOdds = d.bestOdds,
		bestCatch = d.bestCatch,
		guns = table.create(math.max(d.bestGun or d.gun, d.gun), true), -- guns[i] == true -> owned (1..bestGun)
	}
	for _, fn in ipairs(GameService.SnapExtra) do -- v23
		fn(st, out)
	end
	return out
end

local function updateLeaderstats(st)
	local d = st.data
	if st.lsCash then
		local t = Config.Money(d.cash)
		if st.lsCash.Value ~= t then
			st.lsCash.Value = t
		end
	end
	if st.lsRange then
		local t = Config.Format(d.range)
		if st.lsRange.Value ~= t then
			st.lsRange.Value = t
		end
	end
end

local function flush(st)
	st.dirty = false
	st.lastFlush = os.clock()
	updateLeaderstats(st)
	if st.player.Parent == Players then
		StateRemote:FireClient(st.player, snapshot(st))
	end
end

local function markDirty(st)
	st.dirty = true
	Hold.Check(st) -- (a held monster that was sold or placed is put away)
end

local function renderPen(st)
	plotCall("RenderPen", st.plot, st.data.pen, st.data.cap)
end

-- PlotService.SetCap is being added in parallel: call it only if present, never error
local function setCapSign(st)
	local fn = PlotService.SetCap
	if type(fn) == "function" then
		local ok, err = pcall(fn, st.plot, st.data.cap)
		if not ok then
			warn("[SFM] PlotService.SetCap error: " .. tostring(err))
		end
	end
end

-- how: what just happened to an egg in `slot` ("place" | "hatch"), so clients can play it
local function renderEggs(st, slot: number?, how: string?)
	plotCall("RenderEggs", st.plot, eggSlots(st.data), slot, how)
end

-- billboard income + sign affordability (PlotService APIs added by WORLD-PLOT; quiet if missing)
local function syncPlot(st)
	local d = st.data
	local cm = cashMul(d)
	local inc = baseIncome(d) * cm
	if inc ~= st.plotInc or cm ~= st.plotMul then
		st.plotInc = inc
		st.plotMul = cm
		plotCallQuiet("SetPlotIncome", st.plot, inc, cm)
	end
	local canDummy
	if d.dum >= #Config.Dummies then
		canDummy = false
	elseif d.tutorial == 2 and d.dum == 1 then
		canDummy = d.cash >= (TUTORIAL.dummyCost or 1)
	else
		canDummy = d.cash >= Config.Dummies[d.dum + 1].cost
	end
	-- tutorial step 2: dummy sign reads "BUY A DUMMY > WOOD $1" (PlotService.SetTutorialSign)
	local tut = d.tutorial == 2
	if tut ~= st.tutSign then
		st.tutSign = tut
		plotCallQuiet("SetTutorialSign", st.plot, tut)
	end
	local nc = nextCapOf(d)
	local canCap = nc ~= nil and d.cash >= nc[2]
	if canDummy ~= st.affDummy or canCap ~= st.affCap then
		st.affDummy = canDummy
		st.affCap = canCap
		plotCallQuiet("SetSignAfford", st.plot, canDummy, canCap)
	end
end

----------------------------------------------------------------------------
-- Blaster tool
----------------------------------------------------------------------------
local function clearBlasters(container: Instance?)
	if not container then return end
	for _, c in ipairs(container:GetChildren()) do
		if c:IsA("Tool") and c.Name == "Blaster" then
			c:Destroy()
		end
	end
end

local function buildBlaster(gun: number): Tool?
	local ok, tool = pcall(ModelKit.BuildBlaster, gun)
	if ok and typeof(tool) == "Instance" and tool:IsA("Tool") then
		tool.Name = "Blaster"
		tool.CanBeDropped = false
		tool:SetAttribute("Gun", gun)
		return tool
	end
	warn("[SFM] ModelKit.BuildBlaster failed: " .. tostring(tool))
	return nil
end

local function giveBlaster(player: Player, gun: number)
	if player.Parent ~= Players then return end
	local backpack = player:FindFirstChildOfClass("Backpack")
	local gear = player:FindFirstChild("StarterGear")
	local char = player.Character
	local wasEquipped = char ~= nil and char:FindFirstChild("Blaster") ~= nil
	clearBlasters(backpack)
	clearBlasters(gear)
	clearBlasters(char)
	local tool = buildBlaster(gun)
	if not tool then return end
	if gear then
		tool:Clone().Parent = gear
	end
	if backpack then
		tool.Parent = backpack
		if wasEquipped and char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				pcall(function()
					hum:EquipTool(tool)
				end)
			end
		end
	else
		tool:Destroy()
	end
end

-- after a respawn StarterGear normally refills the Backpack; make sure exactly one correct Blaster exists
local function ensureBlaster(st)
	local player = st.player
	if P[player] ~= st then return end
	local gun = st.data.gun
	local count, good = 0, 0
	for _, container in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
		if container then
			for _, c in ipairs(container:GetChildren()) do
				if c:IsA("Tool") and c.Name == "Blaster" then
					count += 1
					if c:GetAttribute("Gun") == gun then
						good += 1
					end
				end
			end
		end
	end
	if count ~= 1 or good ~= 1 then
		giveBlaster(player, gun)
	end
end

----------------------------------------------------------------------------
-- Wilds
----------------------------------------------------------------------------
local function wildPayload(w)
	return { id = w.id, s = w.s, b = w.b, seed = w.seed, t0 = w.t0 }
end

-- v7: WildPath puts every wild on TUNNEL ROW k = seed % TunnelRows + 1 of its biome (z = Config.CaveRowZ(b, k)) in
-- lane SLOT (seed // TunnelRows) % 2 (two wilds per row, opposite directions). So code = seed % (2 * TunnelRows)
-- is the (row, slot) pair. Pick a seed whose code no other wild of this biome uses (else the least used one):
-- with WildPerBiome = 2 * TunnelRows every (row, slot) has exactly one wild, and a respawn (the captured wild is
-- removed from the herd first) takes the one that was freed. Wire format unchanged.
local function spreadSeed(b: number): number
	local n = 2 * math.max(1, math.floor(Config.TunnelRows or 4))
	local used = table.create(n, 0)
	for _, o in pairs(herd) do
		if o.b == b then
			local k = (math.floor(o.seed) % n) + 1
			used[k] += 1
		end
	end
	local best, bestN = 1, math.huge
	local start = herdRng:NextInteger(1, n) -- random tie-break among free bands
	for i = 0, n - 1 do
		local k = (start + i - 1) % n + 1
		if used[k] < bestN then
			best, bestN = k, used[k]
		end
	end
	return herdRng:NextInteger(1, 2 ^ 30 // n - 1) * n + (best - 1)
end

-- one new wild in biome b (shared herd). Positions are computed on clients via WildPath.At (tunnel rows).
-- A fresh wild (t0 = now) starts hidden inside its tunnel and walks out. t0Back: seconds to back-date t0
-- (initial herd only, so it starts spread over the whole walk cycle instead of all inside the tunnels)
local function newWild(b: number, t0Back: number?)
	local s
	if Config.EventOn(os.time()) and herdRng:NextNumber() < Config.Event.chance then -- v25
		s = Config.RollEventSpecies(herdRng)
	end
	if not s and type(Config.RollSpecies) == "function" then
		local ok, res = pcall(Config.RollSpecies, b, herdRng)
		if ok and type(res) == "number" and Config.Species[res] then
			s = res
		end
	end
	if not s then
		s = pickSpecies(b, herdRng)
	end
	local id = nextWildId
	nextWildId += 1
	local w = {
		id = id,
		s = s,
		b = b,
		seed = spreadSeed(b),
		t0 = workspace:GetServerTimeNow() - (t0Back or 0),
	}
	herd[id] = w
	return w
end

-- "A Mythic Inferno Rex is spawning in Lava Lands!" to EVERY player (shared herd), at most once per gap
local function maybeAnnounceSpawn(w)
	local sp = Config.Species[w.s]
	if not sp then return end
	local r = sp.rarity or 1
	if r < (SPAWN_ANN.minRarity or 6) then return end
	local biome = Config.Biomes[w.b]
	if not biome then return end
	local top = 1
	for _, br in ipairs(biome.rarities or {}) do
		top = math.max(top, br)
	end
	if r <= top - (SPAWN_ANN.topTiers or 2) then return end
	local nowC = os.clock()
	if nowC - lastSpawnAnn < (SPAWN_ANN.gap or 20) then return end
	lastSpawnAnn = nowC
	local rar = Config.Rarities[r]
	local rname = (rar and rar.name) or "Rare"
	local article = if string.find(string.lower(string.sub(rname, 1, 1)), "[aeiou]") then "An " else "A "
	local text = article .. rname .. " " .. sp.name .. " is spawning in " .. biome.name .. "!"
	AnnounceRemote:FireAllClients(text, (rar and rar.color) or GOLD, "spawn")
end

local function scheduleRespawn(b: number)
	task.delay(Config.WildRespawn, function()
		local w = newWild(b)
		WildSpawnRemote:FireAllClients({ wildPayload(w) })
		maybeAnnounceSpawn(w)
	end)
end

-- initial herd: Config.WildPerBiome per biome (two per tunnel row, 18 x 8 = 144), once at server start
local function spawnInitialHerd()
	for b = 1, #Config.Biomes do
		for _ = 1, (Config.WildPerBiome or 3) do
			-- back-dated by more than one leg (<= 13.5 s) so the WildPath spawn gate is over: the initial herd is
			-- already out walking on the row clocks (fresh respawns wait hidden in a tunnel until their leg ends)
			newWild(b, herdRng:NextNumber(15, 60))
		end
	end
end

local function herdList()
	local list = {}
	for _, w in pairs(herd) do
		table.insert(list, wildPayload(w))
	end
	table.sort(list, function(a, c) return a.id < c.id end)
	return list
end

----------------------------------------------------------------------------
-- Join / leave
----------------------------------------------------------------------------
-- v22: who never appears on the leaderboards (Config.HideOwnerOnBoards / Config.HiddenOnBoards).
-- true / false, or nil while a group's owner could not be read yet (treated as hidden, so the owner never flashes up).
local function boardHidden(player: Player): boolean?
	local uid = player.UserId
	if table.find(Config.HiddenOnBoards, uid) then return true end
	if not Config.HideOwnerOnBoards then return false end
	if game.CreatorId <= 0 then return RunService:IsStudio() end -- a place file opened in Studio: whoever tests it is the owner
	if game.CreatorType ~= Enum.CreatorType.Group then return uid == game.CreatorId end
	for attempt = 1, 3 do
		local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
		if ok and type(rank) == "number" then return rank >= 255 end
		if player.Parent ~= Players then return nil end
		task.wait(2 * attempt)
	end
	return nil
end

local function makeLeaderstats(st)
	local player = st.player
	local old = player:FindFirstChild("leaderstats")
	if old then old:Destroy() end
	if st.onBoards ~= true then return end -- hidden: no Cash / Range in Roblox's player list either
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "Cash"
	cash.Parent = folder
	local range = Instance.new("StringValue")
	range.Name = "Range"
	range.Parent = folder
	st.lsCash = cash
	st.lsRange = range
	updateLeaderstats(st)
	folder.Parent = player
end

local function onJoin(player: Player)
	if P[player] or joining[player] then return end
	joining[player] = true

	local data, status = DataService.Load(player)
	if not data or player.Parent ~= Players or not joining[player] then
		joining[player] = nil
		if data then
			DataService.Forget(player) -- left while loading: don't keep the cached profile around
		end
		return
	end

	local plot = plotCall("Assign", player)
	if player.Parent ~= Players or not joining[player] then
		-- left while assigning
		joining[player] = nil
		if plot then plotCall("Release", player) end
		DataService.Forget(player)
		return
	end
	if type(plot) ~= "number" then
		joining[player] = nil
		DataService.Forget(player) -- don't touch lastOnline: they keep their offline earnings
		player:Kick("Sorry, all monster plots on this server are taken! Please join another server.")
		return
	end
	joining[player] = nil

	local st = {
		player = player,
		data = data,
		plot = plot,
		lastShot = -math.huge,
		lastTrain = -math.huge,
		dirty = true,
		lastFlush = 0,
		rng = Random.new(),
		conns = {},
		chestReady = nil,
		unlocked = unlockedCount(data.range),
		lsCash = nil,
		lsRange = nil,
	}
	P[player] = st

	-- offline earnings (only for returning players)
	local now = os.time()
	if data.seen and data.lastOnline > 0 then
		local secs = math.clamp(now - data.lastOnline, 0, Config.OfflineCapSeconds)
		local earned = baseIncome(data) * indexMul(data) * Config.OfflineRate * secs
		if earned >= 1 then
			addCash(data, earned)
			task.delay(2, function()
				notify(player, "Welcome back! You earned " .. Config.Money(earned) .. " while offline!", GOLD)
			end)
		end
	end
	data.lastOnline = now
	ensureQuests(st)
	passesOf[data] = {}
	tutorialCheck(st)
	task.spawn(checkPasses, st)
	task.spawn(checkPolicy, st)

	if status == "failed" then
		task.delay(3, function()
			notify(player, "Couldn't load your save - progress this visit won't be saved. Please rejoin!", RED)
		end)
	end

	task.spawn(function() -- own thread: asking for a group rank can take a moment
		st.onBoards = boardHidden(player) == false
		if P[player] ~= st then return end
		makeLeaderstats(st)
		lbDueAt = math.min(lbDueAt, os.time() + 3)
	end)

	-- blaster now and after every respawn
	giveBlaster(player, data.gun)
	table.insert(st.conns, player.CharacterAdded:Connect(function()
		task.delay(0.3, ensureBlaster, st)
	end))
	Hold.Watch(st)

	nameOldEggs(data)
	keepUp(data)
	-- plot visuals (eggs first: pets start clear of them)
	renderEggs(st)
	renderPen(st)
	plotCall("SetDummy", plot, data.dum)
	setCapSign(st)
	plotCall("SetRange", plot, data.range)
	st.chestReady, st.chestWait = now >= data.chestAt, chestWait(data, now)
	plotCall("SetChestReady", plot, st.chestReady, st.chestWait)
	syncPlot(st)
	lbDueAt = math.min(lbDueAt, os.time() + 3)

	-- character to the plot
	local char = player.Character
	if char then
		local cf = plotCall("SpawnCFrame", plot)
		if typeof(cf) == "CFrame" then
			pcall(function()
				char:PivotTo(cf + Vector3.new(0, 4, 0))
			end)
		end
	else
		task.delay(1, function()
			if P[player] == st and player.Parent == Players and not player.Character then
				pcall(function()
					player:LoadCharacter()
				end)
			end
		end)
	end

	-- the shared wild herd (positions come from WildPath on the client)
	WildSpawnRemote:FireClient(player, herdList())

	flush(st)
	fireHook("Loaded", player)
end

local function onLeave(player: Player)
	joining[player] = nil
	local st = P[player]
	if not st then
		-- not fully joined; DataService only holds data if load finished (Forget is a no-op otherwise)
		DataService.Forget(player)
		return
	end
	P[player] = nil
	for _, c in ipairs(st.conns) do
		c:Disconnect()
	end
	table.clear(st.conns)
	st.data.lastOnline = os.time()
	fireHook("Leaving", player, st.data)
	plotCall("Release", player)
	lbDueAt = math.min(lbDueAt, os.time() + 3)
	DataService.Release(player) -- yields while saving
end

----------------------------------------------------------------------------
-- Pet placement helpers
----------------------------------------------------------------------------
local function firstEmptySlot(d): number?
	for i = 1, d.cap do
		if not d.pen[i] then
			return i
		end
	end
	return nil
end

local function findBag(d, petId: number): number?
	for i, p in ipairs(d.bag) do
		if p.id == petId then
			return i
		end
	end
	return nil
end

----------------------------------------------------------------------------
-- Catch delivery (shared by Shoot and the egg reward)
----------------------------------------------------------------------------
-- longest time from the answer of the server to the hatch on the catcher's screen: bullet camera, dice tray, egg show.
-- EGG_SHOW[z] = plop + growth + cracks, the same times as EggShow.GrowPlan (Client; tests/egggrow compares them)
local EGG_SHOW = { 3.2, 4.25, 5.05, 5.75, 6.41, 7.07, 7.77, 9.42 }
local function showSeconds(s: number, z: number, m: number, shot: boolean, dice: number): number
	local sp = Config.Species[s]
	-- a rare or huge one is a ball of light first (EggShow.HatchTiming)
	local t = (EGG_SHOW[z] or 9.42) + (if m > 1 then 0.45 else 0) + 0.4 + (if z >= 5 or (sp and sp.rarity >= 5) then 1.15 else 0)
	return if shot then t + 1.5 + 1.4 + 0.67 * dice else t
end

deliverCatch = function(st, s: number, b: number, luck: number, isLucky: boolean, source: string, force: { z: number?, m: number?, minZ: number?, beat: number?, pct: number?, dice: number? }?)
	local d = st.data
	local player = st.player
	-- v10: admin server luck stacks multiplicatively with dice / Lucky Snipe / x2 Luck (skipped when size AND
	-- mutation are forced, e.g. the Rainbow Egg, where luck changes nothing)
	if not (force and force.z and force.m) then
		luck *= serverLuckMul()
	end
	local z = (force and force.z) or Config.RollTier(Config.Sizes, luck, st.rng)
	if isLucky and z < 2 then
		z = 2
	end
	if force and force.minZ and z < force.minZ then
		z = force.minZ
	end
	local m = (force and force.m) or Config.RollTier(mutationTable(), luck, st.rng)

	local pet = { id = d.nid, s = s, z = z, m = m } :: any
	d.nid += 1
	if (Config.Species[s] :: any).event then pet.x = math.floor(Config.EventX(s, b) * 1000 + 0.5) / 1000 end -- v25: worth its zone
	-- v9 Monster Egg: guarantee at least `force.beat` income (boost via pet.x when the roll falls short)
	if force and type(force.beat) == "number" and force.beat > 0 then
		local base = Config.PetIncome(pet)
		if base > 0 and base < force.beat then
			pet.x = math.floor((force.beat / base) * 1000 + 0.999) / 1000
		end
		pet.b = force.pct -- "+250%" over the monster and in the lists
	end

	-- index
	local key = Config.IdxKey(s)
	local first = d.idx[key] == nil
	local doneBefore = completedBiomes(d)
	d.idx[key] = bit32.bor(d.idx[key] or 0, bit32.lshift(1, m - 1))
	if completedBiomes(d) > doneBefore then
		local bName = string.upper(Config.Biomes[b].name)
		task.delay(4, function()
			notify(player, bName .. " INDEX COMPLETE! +" .. math.floor(Config.IndexBonus * 100 + 0.5) .. "% CASH!", GOLD)
		end)
	end

	-- placement
	local where, soldFor
	local slot = firstEmptySlot(d)
	if slot then
		d.pen[slot] = pet
		where = "pen"
		renderPen(st)
	elseif #d.bag < Config.BagMax then
		table.insert(d.bag, pet)
		where = "bag"
	else
		-- everything full: the WEAKEST monster of the backpack is sold, never a better new catch
		local weak, weakInc = nil, Config.PetIncome(pet)
		for i, p in ipairs(d.bag) do
			local inc = Config.PetIncome(p)
			if inc < weakInc then weak, weakInc = i, inc end
		end
		local out = pet
		if weak then
			out = table.remove(d.bag, weak)
			table.insert(d.bag, pet)
			where = "bag"
			notify(player, "BACKPACK FULL! Sold " .. Config.FullName(out) .. " to make room.", GOLD)
		else
			where = "sold"
		end
		local price = Config.SellPrice(out)
		addCash(d, price)
		if where == "sold" then soldFor = price end
	end
	if keepUp(d) then -- a new best monster: the egg monsters grow with it
		renderPen(st)
		task.delay(showSeconds(s, z, m, source == "shoot", force and force.dice or 0) + 1, function()
			if P[player] == st then notify(player, "YOUR EGG MONSTERS GOT STRONGER!", GOLD) end
		end)
	end
	-- a catch that waits in the backpack although it earns more than something in the pen (the card tells the player)
	local better = false
	if where == "bag" then
		local inc = Config.PetIncome(pet)
		for i = 1, d.cap do
			local p = d.pen[i]
			if p and Config.PetIncome(p) < inc then better = true end
		end
	end

	if source == "shoot" then
		questProgress(st, "catch", 1, pet)
	end

	local odds = Config.Odds(pet)
	local tag, tagColor = luckTag(odds)
	if odds > (d.bestOdds or 0) then
		d.bestOdds = odds
		d.bestCatch = string.upper(Config.FullName(pet))
	end
	tutorialCheck(st)
	if odds >= ANNOUNCE_MIN then
		local sp = Config.Species[s]
		local rar = sp and Config.Rarities[sp.rarity]
		-- "hamishdown5 caught RUBY COSMIC MAMMOTH (1 in 231,347)"
		local text = player.DisplayName .. " caught " .. string.upper(Config.FullName(pet)) .. " (1 in " .. commas(odds) .. ")"
		local color = (rar and rar.color) or GOLD
		-- not before the catcher has seen the egg reach its size (it would give the result away)
		task.delay(showSeconds(s, z, m, source == "shoot", force and force.dice or 0), function()
			AnnounceRemote:FireAllClients(text, color, "catch")
		end)
	end

	markDirty(st)
	return {
		ok = true,
		s = s,
		b = b,
		dice = {},
		luck = luck,
		lucky = isLucky,
		pet = copyPet(pet),
		first = first,
		where = where,
		better = better,
		soldFor = soldFor,
		odds = odds,
		tag = tag,
		tagColor = tagColor,
	}
end

----------------------------------------------------------------------------
-- Remote: Shoot
----------------------------------------------------------------------------
local function onShoot(player: Player, wildId: any)
	local st = P[player]
	if not st then
		return { ok = false, reason = "GONE" }
	end
	if type(wildId) ~= "number" or wildId ~= wildId then
		return { ok = false, reason = "GONE" }
	end
	local w = herd[wildId]
	if not w then
		return { ok = false, reason = "GONE" }
	end
	local nowC = os.clock()
	if nowC - st.lastShot < Config.ShotCooldown - SHOT_SLACK then
		return { ok = false, reason = "COOLDOWN" }
	end
	local d = st.data
	local need = Config.Biomes[w.b].range
	if d.range < need then
		return { ok = false, reason = "MAX_RANGE", need = need }
	end
	if nowC - (st.lastCatch or -math.huge) < (Config.CatchMinGap or 0) then
		return { ok = false, reason = "COOLDOWN" }
	end
	st.lastShot = nowC
	st.lastCatch = nowC
	Hold.Drop(st)

	-- capture: first valid request wins (no yields above this point); tell everyone, replacement later
	herd[wildId] = nil
	WildRemoveRemote:FireAllClients(wildId)
	scheduleRespawn(w.b)

	-- lucky snipe: a stored charge is consumed by this catch (x3 luck); every LuckyN catches earns a free charge
	-- v9e: only when the player has Lucky Snipes switched ON (scope toggle); OFF = charges are saved for later
	local isLucky = d.luckyCharges > 0 and d.luckyOn ~= false
	if isLucky then
		d.luckyCharges -= 1
	end
	d.lucky += 1
	if d.lucky >= Config.LuckyN then
		d.lucky = 0
		d.luckyCharges += 1
		task.delay(if isLucky then 6 else 4, function()
			notify(player, "LUCKY SNIPE READY! Your next catch has x3 luck!", GREEN)
		end)
	end

	-- dice set: gun dice + upgrade dice (best Config.MaxDice)
	local types = diceSet(d)
	local dice = {}
	local luck = 1
	for i, ty in ipairs(types) do
		local def = Config.Dice[ty] or Config.Dice[1]
		local lo = def.min or 1
		local hi = math.max(lo, def.max or 6)
		local v = st.rng:NextInteger(lo, hi)
		dice[i] = { type = ty, value = v }
		luck *= v
	end
	if isLucky then
		luck *= 3
	end
	if hasPass(d, "x2Luck") then
		luck *= 2
	end

	local res = deliverCatch(st, w.s, w.b, luck, isLucky, "shoot", { dice = #types })
	res.wildId = wildId
	res.dice = dice
	res.diceType = types[1]
	res.luckyCharges = d.luckyCharges
	fireHook("Caught", player, w.s, w.b)
	return res
end

----------------------------------------------------------------------------
-- Remote: TrainHit
----------------------------------------------------------------------------
function applyRange(st, newRange: number)
	local d = st.data
	local before = unlockedCount(d.range)
	d.range = math.clamp(newRange, 0, MAX_NUMBER)
	local after = unlockedCount(d.range)
	if after ~= before then
		st.unlocked = after
		plotCall("SetRange", st.plot, d.range)
		if after > before then
			for b = before + 1, after do fireHook("Zone", st.player, b) end
			notify(st.player, "NEW BIOME UNLOCKED: " .. string.upper(Config.Biomes[after].name) .. "!", GOLD)
		end
	end
	if d.tutorial == 3 then
		tutorialCheck(st)
	end
end

local function onTrainHit(player: Player)
	local st = P[player]
	if not st then return end
	local nowC = os.clock()
	if nowC - st.lastTrain < Config.TrainMinGap - TRAIN_SLACK then
		return
	end
	st.lastTrain = nowC
	Hold.Drop(st)
	local d = st.data
	applyRange(st, d.range + Config.Dummies[d.dum].gain * rangeMul(d))
	questProgress(st, "train", 1, nil)
	markDirty(st)
end

----------------------------------------------------------------------------
-- Remote: Action
----------------------------------------------------------------------------
local Actions = {}

function Actions.EquipGun(st, i)
	local d = st.data
	if not isInt(i, 1, #Config.Guns) then return false, "Invalid blaster." end
	if i > (d.bestGun or d.gun) then return false, "You don't own that blaster yet!" end
	if i == d.gun then return false, "Already equipped!" end
	d.gun = i
	giveBlaster(st.player, i)
	return true, "Equipped " .. Config.Guns[i].name .. "!"
end

function Actions.BuyGun(st, i)
	local d = st.data
	if not isInt(i, 1, #Config.Guns) then return false, "Invalid blaster." end
	-- already owned (e.g. "NEW GUN UNLOCKED!" popup after equipping a lower gun): just equip it
	if i <= (d.bestGun or d.gun) then
		if i == d.gun then return false, "You already own that!" end
		return Actions.EquipGun(st, i)
	end
	local g = Config.Guns[i]
	if d.cash < g.cost then return false, "Not enough cash!" end
	addCash(d, -g.cost)
	d.bestGun = i
	d.gun = i
	giveBlaster(st.player, i)
	fireHook("Gun", st.player, i)
	return true, "Equipped " .. g.name .. "!"
end

function Actions.BuyDummy(st, i)
	local d = st.data
	if not isInt(i, 1, #Config.Dummies) then return false, "Invalid dummy." end
	if i <= d.dum then return false, "You already own that!" end
	local dm = Config.Dummies[i]
	if d.cash < dm.cost then return false, "Not enough cash!" end
	addCash(d, -dm.cost)
	d.dum = i
	plotCall("SetDummy", st.plot, i)
	return true, "Upgraded to the " .. dm.name .. " Dummy!"
end

function Actions.BuyCap(st)
	local d = st.data
	local nextCap = nil
	for _, c in ipairs(Config.Caps) do
		if c[1] > d.cap then
			nextCap = c
			break
		end
	end
	if not nextCap then return false, "Your pen is already maxed!" end
	if d.cash < nextCap[2] then return false, "Not enough cash!" end
	addCash(d, -nextCap[2])
	for i = d.cap + 1, nextCap[1] do
		d.pen[i] = false
	end
	d.cap = nextCap[1]
	renderPen(st)
	setCapSign(st)
	return true, "Pen expanded to " .. d.cap .. " slots!"
end

function Actions.Place(st, petId)
	local d = st.data
	if type(petId) ~= "number" or petId ~= petId then return false, "Invalid monster." end
	local bi = findBag(d, petId)
	if not bi then return false, "That monster isn't in your backpack." end
	local pet = d.bag[bi]
	local slot = firstEmptySlot(d)
	if slot then
		table.remove(d.bag, bi)
		d.pen[slot] = pet
		renderPen(st)
		return true, "Placed " .. Config.FullName(pet) .. "!"
	end
	-- pen full: swap with the weakest pen monster
	local weakSlot, weakInc = nil, math.huge
	for i = 1, d.cap do
		local p = d.pen[i]
		if p then
			local inc = Config.PetIncome(p)
			if inc < weakInc then
				weakInc = inc
				weakSlot = i
			end
		end
	end
	if not weakSlot then return false, "Your pen is full!" end
	local old = d.pen[weakSlot]
	d.pen[weakSlot] = pet
	d.bag[bi] = old
	Guide.Did(d, "equip")
	renderPen(st)
	return true, "Swapped " .. Config.FullName(old) .. " for " .. Config.FullName(pet) .. "!"
end

function Actions.PickUp(st, slot)
	local d = st.data
	if not isInt(slot, 1, d.cap) then return false, "Invalid slot." end
	local pet = d.pen[slot]
	if not pet then return false, "That pedestal is empty." end
	if #d.bag >= Config.BagMax then return false, "Your backpack is full!" end
	d.pen[slot] = false
	table.insert(d.bag, pet)
	renderPen(st)
	return true, "Picked up " .. Config.FullName(pet) .. "!"
end

function Actions.Sell(st, petId)
	local d = st.data
	if type(petId) ~= "number" or petId ~= petId then return false, "Invalid monster." end
	local bi = findBag(d, petId)
	if not bi then return false, "That monster isn't in your backpack." end
	local pet = table.remove(d.bag, bi)
	local price = Config.SellPrice(pet)
	addCash(d, price)
	questProgress(st, "earn", price, nil)
	return true, "Sold " .. Config.FullName(pet) .. " for " .. Config.Money(price) .. "!"
end

-- sell a monster straight from the pen (also works with a full backpack). arg = { slot, id }: the id must still be there
function Actions.SellPen(st, arg)
	local d = st.data
	if type(arg) ~= "table" or not isInt(arg.slot, 1, d.cap) then return false, "Invalid slot." end
	local pet = d.pen[arg.slot]
	if not pet or pet.id ~= arg.id then return false, "That monster moved. Try again." end
	d.pen[arg.slot] = false
	local price = Config.SellPrice(pet)
	addCash(d, price)
	questProgress(st, "earn", price, nil)
	renderPen(st)
	return true, "Sold " .. Config.FullName(pet) .. " for " .. Config.Money(price) .. "!"
end

function Actions.SellAll(st)
	local d = st.data
	if #d.bag == 0 then return false, "Nothing to sell!" end
	local total = 0
	for _, p in ipairs(d.bag) do
		total += Config.SellPrice(p)
	end
	local n = #d.bag
	d.bag = {}
	addCash(d, total)
	questProgress(st, "earn", total, nil)
	return true, "Sold " .. n .. " monster" .. (if n == 1 then "" else "s") .. " for " .. Config.Money(total) .. "!"
end

function Actions.EquipBest(st)
	local d = st.data
	local all = {}
	for i = 1, d.cap do
		local p = d.pen[i]
		if p then table.insert(all, { pet = p, inc = Config.PetIncome(p) }) end
	end
	for _, p in ipairs(d.bag) do
		table.insert(all, { pet = p, inc = Config.PetIncome(p) })
	end
	if #all == 0 then return false, "You have no monsters yet!" end
	table.sort(all, function(a, b)
		if a.inc ~= b.inc then return a.inc > b.inc end
		return a.pet.id < b.pet.id
	end)
	local pen = table.create(d.cap, false)
	local bag = {}
	local sold = 0
	for i, e in ipairs(all) do
		if i <= d.cap then
			pen[i] = e.pet
		elseif #bag < Config.BagMax then
			table.insert(bag, e.pet)
		else
			sold += Config.SellPrice(e.pet)
		end
	end
	d.pen = pen
	d.bag = bag
	if sold > 0 then addCash(d, sold) end
	renderPen(st)
	Guide.Did(d, "equip")
	return true, "Equipped your best monsters!"
end

-- "5h 12m" / "12m" until the daily chest opens again, nil when it is ready
function chestWait(d, now: number): string?
	local left = d.chestAt - now
	if left <= 0 then return nil end
	local m = math.ceil(left / 60)
	return if m >= 60 then string.format("%dh %02dm", m // 60, m % 60) else m .. "m"
end

function Actions.Chest(st)
	local d = st.data
	local now = os.time()
	if now < d.chestAt then
		return false, "Daily chest opened! Next one in " .. chestWait(d, now) .. "."
	end
	d.boostEnd = math.max(now, d.boostEnd) + Config.ChestBoostSeconds
	d.luckyCharges += Config.ChestLucky
	d.chestAt = nextQuestReset() -- once a day, new together with the daily quests
	st.chestReady, st.chestWait = false, chestWait(d, now)
	Guide.Did(d, "chest")
	plotCall("SetChestReady", st.plot, false, st.chestWait)
	return true, "DAILY CHEST! 2X CASH & RANGE for " .. math.floor(Config.ChestBoostSeconds / 60) .. " minutes + " .. Config.ChestLucky
		.. " LUCKY SNIPE" .. (if Config.ChestLucky == 1 then "" else "S") .. "!"
end

function Actions.Code(st, text)
	local d = st.data
	if type(text) ~= "string" or #text > 40 then return false, "Invalid code!" end
	local code = string.upper((string.gsub(text, "^%s*(.-)%s*$", "%1")))
	if code == "" or not Config.Codes[code] then return false, "Invalid code!" end
	if d.codes[code] then return false, "Code already redeemed!" end
	if Config.Codes[code].ends and os.time() >= Config.Codes[code].ends then return false, "This code has ended!" end
	d.codes[code] = true
	local c = Config.Codes[code]
	if c.cash then addCash(d, math.max(c.cash, math.floor(baseIncome(d) * cashMul(d) * (c.seconds or 0)))) end
	if c.lucky then d.luckyCharges += c.lucky end
	if c.boost then d.boostEnd = math.max(os.time(), d.boostEnd) + c.boost end
	if c.candy then fireHook("Candy", st.player, c.candy) end -- v25.2: EventService
	return true, "Code redeemed: " .. Config.Codes[code].desc .. "!"
end

function Actions.BuyDummySign(st)
	local d = st.data
	-- tutorial step 2 "BUY A TRAINING DUMMY!": the first (Wood) dummy costs $1
	if d.tutorial == 2 and d.dum == 1 then
		local cost = TUTORIAL.dummyCost or 1
		if d.cash < cost then return false, "Not enough cash!" end
		addCash(d, -cost)
		d.tutorial = 3
		plotCall("SetDummy", st.plot, d.dum)
		tutorialCheck(st)
		return true, "Bought the " .. Config.Dummies[1].name .. " Dummy! Train your range!"
	end
	if d.dum >= #Config.Dummies then return false, "Your dummy is maxed!" end
	return Actions.BuyDummy(st, d.dum + 1)
end

function Actions.BuyCapSign(st)
	return Actions.BuyCap(st)
end

-- v9e: scope toggle - use Lucky Snipe charges on the next catches (ON) or keep them (OFF)
function Actions.ToggleLucky(st, on)
	local d = st.data
	if type(on) == "boolean" then
		d.luckyOn = on
	else
		d.luckyOn = d.luckyOn == false
	end
	return true, if d.luckyOn then "LUCKY SNIPES ON" else "LUCKY SNIPES OFF - saved for later"
end

function Actions.Train2x(st)
	-- short pop-up bonus while training: x2 range for TRAIN2X.seconds (refreshes, never stacks past that)
	local d = st.data
	local now = os.time()
	local cd = TRAIN2X.cooldown or 8
	if d.train2xReadyAt > now + cd then
		d.train2xReadyAt = 0 -- stale v4 30-min cooldown from an old save: treat as ready
	end
	if now < d.train2xReadyAt then
		return false, nil -- quiet: claimed too recently
	end
	if os.clock() - st.lastTrain > TRAIN2X_ACTIVE_GAP then
		return false, "Train to claim!"
	end
	local secs = TRAIN2X.seconds or 15
	d.train2xEnd = math.max(d.train2xEnd, now + secs)
	d.train2xReadyAt = now + cd
	return true, "2X TRAIN for " .. secs .. "s!"
end

function Actions.QuestReroll(st, i)
	local d = st.data
	ensureQuests(st)
	if not isInt(i, 1, #d.quests) then return false, "Invalid quest." end
	local q = d.quests[i]
	if q.rerolled then return false, "Already rerolled today!" end
	if q.progress >= q.goal then return false, "That quest is already complete!" end
	local used = {}
	for _, o in ipairs(d.quests) do
		used[o.t] = true
	end
	local nq = newQuest(st, used)
	if not nq then return false, "No other quests available." end
	nq.rerolled = true
	d.quests[i] = nq
	return true, "New quest: " .. questText(nq) .. "!"
end

-- pays quest reward n (1..3) and marks it claimed; returns the toast text and, for the egg, its roll
function grantQuestReward(st, n: number): (string, any)
	local d = st.data
	local rw = QUEST_REWARDS[n] or { kind = if n == 1 then "cash" elseif n == 2 then "boost" else "egg" }
	d.questRewards[n] = true
	local now = os.time()
	if rw.kind == "cash" then
		local amount = math.max(250, incomeBasis(d) * (rw.seconds or 600))
		addCash(d, amount)
		return "Hunter reward: +" .. Config.Money(amount) .. "!"
	elseif rw.kind == "boost" then
		local secs = rw.seconds or 600
		d.boostEnd = math.max(now, d.boostEnd) + secs
		return "Hunter reward: 2X CASH & RANGE for " .. math.floor(secs / 60) .. " minutes!"
	else
		local b = math.max(1, unlockedCount(d.range))
		local s = pickSpecies(b, st.rng)
		local res = deliverCatch(st, s, b, 1, false, "egg")
		res.egg = true
		res.wildId = 0
		return "Mystery Egg!", res
	end
end

function Actions.QuestClaim(st, n)
	local d = st.data
	ensureQuests(st)
	if not isInt(n, 1, 3) then return false, "Invalid reward." end
	if d.questRewards[n] then return false, "Already claimed!" end
	if questsDone(d) < n then return false, "Finish " .. n .. (if n == 1 then " quest" else " quests") .. " first!" end
	return true, grantQuestReward(st, n)
end

-- hatch one bought egg: kind "Scaled" | "Rainbow"; returns a roll like the quest egg
local function hatchEgg(st, kind: string)
	local d = st.data
	local egg = EGGS[kind]
	if not egg then return nil end
	local b = math.max(1, unlockedCount(d.range))
	local s, force, luck
	if kind == "Rainbow" then
		s = pickSpecies(b, st.rng)
		force = { z = egg.size or 5, m = egg.mutation or 5 }
		luck = 1
	else
		local slots = egg.slots or { 1 }
		local chances = egg.chances or {}
		local total = 0
		for i = 1, #slots do total += chances[i] or 1 end
		local x = st.rng:NextNumber() * total
		local slot = slots[#slots]
		for i = 1, #slots do
			x -= chances[i] or 1
			if x < 0 then
				slot = slots[i]
				break
			end
		end
		s = (b - 1) * SPB + slot
		if not Config.Species[s] then s = pickSpecies(b, st.rng) end
		force = { minZ = egg.minSize }
		-- v9: beat the player's best monster by egg.beat[tier] percent
		local tier = 1
		for i = 1, #slots do
			if slots[i] == slot then tier = i break end
		end
		local pct = (egg.beat and egg.beat[tier]) or 0
		if pct > 0 then
			local best = 0
			for _, p in pairs(d.pen) do
				if type(p) == "table" then best = math.max(best, Config.PetIncome(p)) end
			end
			for _, p in ipairs(d.bag) do
				best = math.max(best, Config.PetIncome(p))
			end
			if best > 0 then
				force.beat = best * (1 + pct / 100)
				force.pct = pct
			end
		end
		luck = egg.luck or 1
	end
	local res = deliverCatch(st, s, b, luck, false, "egg", force)
	res.egg = true
	res.eggKind = kind
	res.wildId = 0
	return res
end

-- put one owned egg into the first free spot of the pen
function Actions.PlaceEgg(st, kind)
	local d = st.data
	if type(kind) ~= "string" or not EGGS[kind] then return false, "Invalid egg." end
	local name = EGGS[kind].name or kind
	local placed = 0
	for _, e in ipairs(d.eggsPlaced) do
		if e.k == kind then placed += 1 end
	end
	local owned = d.eggs[kind] or 0
	if owned <= 0 then return false, "You have no " .. name .. "s!" end
	if owned <= placed then return false, "Your " .. name .. "s are already in your pen!" end
	for slot = 1, EGG_SPOTS do
		if not eggAt(d, slot) then
			table.insert(d.eggsPlaced, { k = kind, slot = slot })
			renderEggs(st, slot, "place")
			return true, name .. " placed! Walk up to it to open."
		end
	end
	return false, "Open an egg first!"
end

function Actions.PickUpEgg(st, slot)
	local d = st.data
	if not isInt(slot, 1, EGG_SPOTS) then return false, "Invalid spot." end
	local kind, i = eggAt(d, slot)
	if not kind or not i then return false, "There is no egg there." end
	table.remove(d.eggsPlaced, i)
	renderEggs(st)
	return true, "Picked up the " .. (EGGS[kind].name or kind) .. "!"
end

-- open the egg standing in one of the player's own spots. arg = { plot = plotIndex, slot = 1..3 } from the prompt.
-- Nothing here yields between taking the egg and storing the monster, so a save never sees one without the other.
local EGG_GAP = 1.5 -- s between two openings (the client is still playing the last one)
function Actions.OpenEgg(st, arg)
	local d = st.data
	if type(arg) ~= "table" then return false, "Place the egg in your pen first!" end
	if arg.plot ~= st.plot then return false, "That's not your egg!" end
	if not isInt(arg.slot, 1, EGG_SPOTS) then return false, "Invalid spot." end
	local kind, i = eggAt(d, arg.slot)
	if not kind or not i or (d.eggs[kind] or 0) <= 0 then return false, "There is no egg there." end
	if os.clock() - (st.lastEgg or -math.huge) < EGG_GAP then return false, "Wait for your egg to hatch!" end
	if not firstEmptySlot(d) and #d.bag >= Config.BagMax then
		return false, "Your pen and backpack are full! Sell a monster first."
	end
	st.lastEgg = os.clock()
	local entry = table.remove(d.eggsPlaced, i)
	d.eggs[kind] -= 1
	local nid = d.nid
	local ok, res = pcall(hatchEgg, st, kind)
	if not ok or not res then
		-- undo: a monster that was already stored goes, the egg comes back to its spot
		warn("[SFM] egg hatch failed: " .. tostring(res))
		for s = 1, d.cap do
			if d.pen[s] and d.pen[s].id >= nid then d.pen[s] = false end
		end
		for b = #d.bag, 1, -1 do
			if d.bag[b].id >= nid then table.remove(d.bag, b) end
		end
		d.eggs[kind] += 1
		table.insert(d.eggsPlaced, entry)
		renderPen(st)
		return false, "Couldn't open that egg. It is still yours!"
	end
	res.eggSlot = arg.slot
	res.eggPlot = st.plot
	renderEggs(st, arg.slot, "hatch")
	return true, nil, res
end

-- the quest window was opened (client): the "talk to the Monster Hunter" step is done
function Actions.QuestsSeen(st)
	Guide.Did(st.data, "hunter")
	return true, nil
end

-- v20: hold a monster in the hands to show it (petId), or put it away (false). Only for show, see HoldService
function Actions.HoldPet(st, petId)
	return Hold.Set(st, petId)
end

-- v21: SKIP on the moving tutorial, for good
function Actions.SkipTutorial(st)
	if not st.data.tutSkip then fireHook("SkipTutorial", st.player) end
	st.data.tutSkip = true
	st.dirty = true
	return true, nil
end

-- v23: the player pressed INVITE FRIENDS (Roblox's own window opens on the client; only counted here)
function Actions.Invite(st)
	if not st.invited then
		st.invited = true
		fireHook("Invite", st.player)
	end
	return true, nil
end

function Actions.Seen(st)
	st.data.seen = true
	return true, nil
end

local function onAction(player: Player, name: any, arg: any)
	local st = P[player]
	if not st then return { ok = false, msg = "Still loading..." } end
	if type(name) ~= "string" then return { ok = false, msg = "Invalid request." } end
	local fn = Actions[name]
	if not fn then return { ok = false, msg = "Invalid request." } end
	local nowC = os.clock()
	st.tokens = math.min(ACTION_BURST, (st.tokens or ACTION_BURST) + (nowC - (st.tokensAt or nowC)) * ACTION_RATE)
	st.tokensAt = nowC
	if st.tokens < 1 then return { ok = false, msg = "Slow down a little!" } end
	st.tokens -= 1
	local ok, msg, roll = fn(st, arg)
	if ok then
		tutorialCheck(st)
		syncPlot(st)
		markDirty(st)
	end
	return { ok = ok == true, msg = msg, roll = roll }
end

----------------------------------------------------------------------------
-- Robux: developer products + game passes
----------------------------------------------------------------------------
local productById = {} -- [productId] = product (only real ids, built in Init)
local passById = {}    -- [gamePassId] = gamepass

-- grants a product to a loaded player; returns the toast text
local function grantProduct(st, prod): string
	local d = st.data
	local sec = prod.section
	if sec == "Money" then
		local amount = productAmount(d, prod)
		addCash(d, amount)
		return "+" .. Config.Money(amount) .. " CASH!"
	elseif sec == "Range" then
		local amount = productAmount(d, prod)
		applyRange(st, d.range + amount)
		return "+" .. Config.Format(amount) .. " RANGE!"
	elseif sec == "Dice" then
		local t = math.clamp(math.floor(tonumber(prod.dice) or 2), 1, #Config.Dice)
		local have = d.diceUp[t] or 0
		local add = math.min(prod.amount or 1, DICE_UP_MAX - have)
		local dname = (Config.Dice[t] and Config.Dice[t].name) or "Dice"
		if add <= 0 then
			-- already maxed (client should have blocked the purchase): compensate with lucky charges
			d.luckyCharges += 3
			return string.upper(dname) .. " DICE ARE MAXED - HERE ARE 3 LUCKY SNIPES INSTEAD!"
		end
		d.diceUp[t] = have + add
		return "+" .. add .. " " .. string.upper(dname) .. " DIE! (" .. d.diceUp[t] .. "/" .. DICE_UP_MAX .. ")"
	elseif sec == "Lucky" then
		local n = math.max(1, math.floor(prod.amount or 1))
		d.luckyCharges += n
		return "+" .. n .. " LUCKY SNIPE" .. (if n == 1 then "" else "S") .. "!"
	elseif sec == "Egg" then
		local kind = if EGGS[prod.egg] then prod.egg else "Scaled"
		local n = math.max(1, math.floor(prod.amount or 1))
		d.eggs[kind] = (d.eggs[kind] or 0) + n
		local ename = (EGGS[kind] and EGGS[kind].name) or "Egg"
		return if n == 1 then ename .. " added! Place it in your pen to open."
			else n .. " " .. ename .. "s added! Place them in your pen to open."
	end
	error("unknown product section " .. tostring(sec))
end

local function hasReceipt(d, pid: string): boolean
	for _, r in ipairs(d.receipts) do
		if r == pid then return true end
	end
	return false
end

local function addReceipt(d, pid: string)
	table.insert(d.receipts, pid)
	while #d.receipts > MAX_RECEIPTS do
		table.remove(d.receipts, 1)
	end
end

local function processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local st = player and P[player]
	if not st then
		-- not in this server / still loading: Roblox retries later
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local d = st.data
	local pid = tostring(info.PurchaseId)
	if hasReceipt(d, pid) then
		-- granted before: only confirm it once that grant is really saved (an earlier save may have failed)
		if st.unsaved and st.unsaved[pid] then
			if not DataService.Save(player) then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			st.unsaved[pid] = nil
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	-- live game without a working DataStore: nothing could be saved, so the purchase waits for a later session too
	if not RunService:IsStudio() and DataService.IsPersistent and not DataService.IsPersistent() then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- the save failed to load this session (progress won't be written): don't consume the purchase now,
	-- Roblox re-delivers it on a later session where the grant can be persisted
	if DataService.IsSaveBlocked and DataService.IsSaveBlocked(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local prod = productById[info.ProductId]
	if not prod then
		warn("[SFM] ProcessReceipt: unknown product id " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, msg = pcall(grantProduct, st, prod)
	if not ok then
		warn("[SFM] ProcessReceipt grant error: " .. tostring(msg))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	addReceipt(d, pid)
	st.unsaved = st.unsaved or {}
	st.unsaved[pid] = true
	markDirty(st)
	syncPlot(st)
	notify(player, (if prod.section == "Egg" then "" else "THANK YOU! ") .. tostring(msg), GOLD)
	-- persist before confirming; if the save fails Roblox retries and the stored PurchaseId prevents a double grant
	if not DataService.Save(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	st.unsaved[pid] = nil
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function setPass(st, key: string, owned: boolean)
	local d = st.data
	local t = passesOf[d]
	if not t then
		t = {}
		passesOf[d] = t
	end
	if t[key] ~= owned then
		t[key] = owned
		st.dirty = true
	end
end

function checkPasses(st)
	local player = st.player
	for _, gp in ipairs(GAMEPASSES) do
		local id = tonumber(gp.id) or 0
		if id > 0 then
			local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
			if P[player] ~= st then return end
			if ok then
				setPass(st, gp.key, owned == true)
				if owned == true then
					fireHook("PassOwned", player, gp.key)
				end
			else
				warn("[SFM] UserOwnsGamePassAsync failed: " .. tostring(owned))
			end
		end
	end
	syncPlot(st)
end

-- v20.1: once per server start: do our ids really belong to the item and price the shop shows? Only reports, changes nothing.
local function shopCheck()
	local good, bad = 0, 0
	local function one(item, kind)
		local id = tonumber(item.id) or 0
		if id <= 0 then return end
		local ok, info
		for try = 1, 3 do
			ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, kind)
			if ok then break end
			task.wait(2 * try)
		end
		local why = nil
		if not ok or type(info) ~= "table" then
			why = "Roblox has no answer: " .. tostring(info)
		elseif info.IsForSale == false then
			why = "not for sale on Roblox"
		elseif tonumber(info.PriceInRobux) and info.PriceInRobux ~= item.robux then
			why = "costs " .. tostring(info.PriceInRobux) .. " on Roblox, the shop shows " .. tostring(item.robux)
		end
		if why then
			bad += 1
			warn(("[SHOP CHECK] %s (id %d, '%s'): %s"):format(item.name or item.key, id, tostring(ok and type(info) == "table" and info.Name or "?"), why))
		else
			good += 1
			print(("[SHOP CHECK] %s = '%s' %s Robux"):format(item.name or item.key, tostring(info.Name), tostring(info.PriceInRobux)))
		end
	end
	for _, p in ipairs(Config.Products) do one(p, Enum.InfoType.Product) end
	for _, gp in ipairs(GAMEPASSES) do one(gp, Enum.InfoType.GamePass) end
	print(("[SHOP CHECK] done: %d right, %d to look at"):format(good, bad))
end

-- Roblox: players for whom ArePaidRandomItemsRestricted is true must not be able to buy paid random items or luck
-- (https://create.roblox.com/docs/production/monetization/paid-random-items). The shop hides them unless
-- snapshot.paidRandom is true, so an unknown answer counts as restricted. Retried until Roblox answers.
function checkPolicy(st)
	local player = st.player
	local gap = 2
	while P[player] == st do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if P[player] ~= st then return end
		if ok and type(info) == "table" then
			st.paidRandom = info.ArePaidRandomItemsRestricted == false
			markDirty(st)
			return
		end
		warn("[SFM] GetPolicyInfoForPlayerAsync failed: " .. tostring(info))
		if RunService:IsStudio() then -- nothing costs Robux in Studio: keep the shop testable
			st.paidRandom = true
			markDirty(st)
			return
		end
		task.wait(gap)
		gap = math.min(60, gap * 2)
	end
end

local function onPassPurchaseFinished(player: Player, passId: number, purchased: boolean)
	if not purchased then return end
	local st = P[player]
	local gp = passById[passId]
	if not st or not gp then return end
	setPass(st, gp.key, true)
	fireHook("PassOwned", player, gp.key)
	syncPlot(st)
	notify(player, "THANK YOU! " .. string.upper(gp.name) .. " UNLOCKED!", GOLD)
end

-- Studio-only: grant a product / pass without Robux (ids are 0 until the developer sets them)
function Actions.DevGrant(st, key)
	if not RunService:IsStudio() then return false, "Invalid request." end
	if type(key) ~= "string" then return false, "Invalid product." end
	local prod = Config.ProductByKey and Config.ProductByKey[key]
	if prod then
		local ok, msg = pcall(grantProduct, st, prod)
		return ok, "[STUDIO] " .. tostring(msg)
	end
	for _, gp in ipairs(GAMEPASSES) do
		if gp.key == key then
			setPass(st, key, not hasPass(st.data, key))
			return true, "[STUDIO] " .. gp.name .. (if hasPass(st.data, key) then " ON" else " OFF")
		end
	end
	return false, "Invalid product."
end

----------------------------------------------------------------------------
-- Leaderboards (top players in this server)
----------------------------------------------------------------------------

local function boardRows(getValue, getText)
	local list = {}
	for player, st in pairs(P) do
		if player.Parent == Players and st.onBoards == true then
			local v = getValue(st.data)
			if v > 0 then
				table.insert(list, { player = player, value = v, st = st })
			end
		end
	end
	table.sort(list, function(a, b)
		if a.value ~= b.value then return a.value > b.value end
		return a.player.UserId < b.player.UserId
	end)
	local rows = {}
	for i = 1, math.min(10, #list) do
		local e = list[i]
		local text, sub = getText(e.st.data, e.value)
		-- v11: the player's shown tag (attribute set by TagService; Config.Tags id) for the board's name line
		local tag = e.player:GetAttribute("SFM_TagShown")
		rows[i] = { rank = i, name = e.player.DisplayName, userId = e.player.UserId, value = e.value, text = text, sub = sub,
			tag = if type(tag) == "string" and Config.TagById and Config.TagById[tag] then tag else nil }
	end
	return rows
end

local function pushLeaderboards()
	local luck = {
		key = "luck",
		title = "LUCKIEST CATCH",
		rows = boardRows(function(d) return d.bestOdds or 0 end, function(d, v)
			return "1 in " .. commas(v), d.bestCatch
		end),
	}
	local cash = {
		key = "cash",
		title = "MOST CASH",
		rows = boardRows(function(d) return d.cash end, function(_, v) return Config.Money(v), nil end),
	}
	local range = {
		key = "range",
		title = "MOST RANGE",
		rows = boardRows(function(d) return d.range end, function(_, v) return Config.Format(v), nil end),
	}
	-- array of 3 boards, also reachable by key (rows.luck / rows.cash / rows.range)
	local boards = { luck, cash, range }
	boards.luck = luck
	boards.cash = cash
	boards.range = range
	plotCallQuiet("SetLeaderboards", boards)
end

----------------------------------------------------------------------------
-- Loops
----------------------------------------------------------------------------
local function scheduleNext(at: number)
	local list = EVENTS.list or {}
	if #list == 0 then
		nextEvent = nil
		return
	end
	local every = math.max(60, EVENTS.every or 1800)
	local i = (at // every) % #list + 1
	nextEvent = { def = list[i], at = at }
	warnedNext = false
end

local function markAllDirty()
	for _, st in pairs(P) do
		st.dirty = true
	end
end

-- starts weather event `def` now (the schedule tick, or an admin "start now"); `slotAt` = the scheduled slot it fills
local function startEvent(def, now: number, slotAt: number)
	local secs = def.seconds or 300
	curEvent = { def = def, endsAt = now + secs }
	local every = math.max(60, EVENTS.every or 1800)
	local nextAt = (slotAt // every + 1) * every
	if nextAt <= curEvent.endsAt then
		nextAt = curEvent.endsAt + every
	end
	scheduleNext(nextAt)
	local what
	if def.id == "GoldenSun" then
		what = (def.cash or 2) .. "X CASH"
	elseif def.id == "Blizzard" then
		what = (def.frostLuck or 5) .. "X FROST CHANCE"
	else
		what = "ACTIVE"
	end
	AnnounceRemote:FireAllClients("WEATHER EVENT: " .. string.upper(def.name or def.id) .. "! " .. what
		.. " FOR " .. math.floor(secs / 60) .. " MIN!", def.color, "event")
	markAllDirty()
end

local function eventTick(now: number)
	if curEvent and now >= curEvent.endsAt then
		local def = curEvent.def
		curEvent = nil
		AnnounceRemote:FireAllClients("THE " .. string.upper(def.name or def.id) .. " IS OVER!", def.color, "event")
		markAllDirty()
	end
	if not nextEvent then return end
	if not curEvent and not warnedNext and nextEvent.at - now <= 60 and nextEvent.at > now then
		warnedNext = true
		local def = nextEvent.def
		AnnounceRemote:FireAllClients(string.upper(def.name or def.id) .. " STARTS IN 1 MINUTE!", def.color, "event")
	end
	if now >= nextEvent.at then
		startEvent(nextEvent.def, now, nextEvent.at)
	end
end

local function incomeLoop()
	while true do
		local dt = task.wait(1)
		local now = os.time()
		local ok, err = pcall(eventTick, now)
		if not ok then
			warn("[SFM] event tick error: " .. tostring(err))
		end
		for _, st in pairs(P) do
			local d = st.data
			local base = baseIncome(d)
			local inc = base * cashMul(d)
			if inc > 0 then
				local earned = inc * dt
				addCash(d, earned)
				questProgress(st, "earn", earned, nil)
			end
			local basis = base * indexMul(d)
			if basis > d.bestIncome then
				d.bestIncome = basis
			end
			if ensureQuests(st) then
				notify(st.player, "NEW DAILY QUESTS ARE READY!", GOLD)
			end
			local ready = now >= d.chestAt
			local wait = chestWait(d, now)
			if ready ~= st.chestReady or wait ~= st.chestWait then -- (the text changes once a minute)
				st.chestReady, st.chestWait = ready, wait
				plotCall("SetChestReady", st.plot, ready, wait)
			end
			tutorialCheck(st)
			if d.tutorial >= TUT_DONE then
				local nowC = os.clock()
				Guide.Tick(d, { dt = dt, income = inc, gain = Config.Dummies[d.dum].gain * rangeMul(d), chestReady = ready,
					trained = nowC - st.lastTrain < 3, caught = nowC - (st.lastCatch or -math.huge) < 3 })
			end
			syncPlot(st)
			updateLeaderstats(st)
			markDirty(st)
		end
		if now >= lbDueAt then
			lbDueAt = now + LEADERBOARD_EVERY
			local okLb, errLb = pcall(pushLeaderboards)
			if not okLb then
				warn("[SFM] leaderboards error: " .. tostring(errLb))
			end
		end
	end
end

local function onHeartbeat()
	local nowC = os.clock()
	for _, st in pairs(P) do
		local since = nowC - st.lastFlush
		if (st.dirty and since >= FLUSH_MIN) or since >= FLUSH_MAX then
			flush(st)
		end
	end
end

----------------------------------------------------------------------------
-- Public
----------------------------------------------------------------------------
function GameService.Init()
	if initialized then return end
	initialized = true

	DataService.Init()

	for _, prod in ipairs(PRODUCTS) do
		local id = tonumber(prod.id) or 0
		if id > 0 then productById[id] = prod end
	end
	for _, gp in ipairs(GAMEPASSES) do
		local id = tonumber(gp.id) or 0
		if id > 0 then passById[id] = gp end
	end
	MarketplaceService.ProcessReceipt = processReceipt
	task.delay(5, function()
		local ok, err = pcall(shopCheck)
		if not ok then warn("[SHOP CHECK] failed: " .. tostring(err)) end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPassPurchaseFinished)

	ShootRemote.OnServerInvoke = onShoot
	ActionRemote.OnServerInvoke = onAction
	TrainHitRemote.OnServerEvent:Connect(onTrainHit)

	spawnInitialHerd()

	Players.PlayerAdded:Connect(onJoin)
	Players.PlayerRemoving:Connect(onLeave)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onJoin, player)
	end

	do
		local every = math.max(60, EVENTS.every or 1800)
		scheduleNext((os.time() // every + 1) * every)
	end
	task.spawn(incomeLoop)
	RunService.Heartbeat:Connect(onHeartbeat)
end

function GameService.GetData(player: Player)
	local st = P[player]
	return st and st.data
end

-- v11: pull the next leaderboard refresh forward (e.g. a player's shown tag changed)
function GameService.RefreshLeaderboardsSoon()
	lbDueAt = math.min(lbDueAt, os.time() + 2)
end

-- v23: what the small services around this one may use
GameService.Api = {
	State = function(player: Player): any return P[player] end, -- { data, player, plot ... } once loaded
	AddCash = addCash,
	Dirty = markDirty,
	Notify = notify,
	Income = function(d): number return baseIncome(d) * cashMul(d) end,
	Hook = fireHook,
	Range = function(st, r: number) applyRange(st, r) end, -- v26
	RangeMul = rangeMul,
	Gift = function(st, s: number, b: number, force: any): any -- a monster without a shot (into the pen or the backpack)
		return deliverCatch(st, s, b, 1, false, "gift", force)
	end,
	Day = questDayNow, -- the game day (turns with the daily quests)
}
GameService.Actions = Actions -- v24: services may add their own

----------------------------------------------------------------------------
-- v10 Admin hooks (used ONLY by AdminService, which checks the caller is an admin and validates every argument
-- first). Each function re-clamps its inputs anyway and returns (ok: boolean, msg: string).
----------------------------------------------------------------------------
local Admin = {}
GameService.Admin = Admin

local function adminSt(player: Player)
	local st = P[player]
	if not st or player.Parent ~= Players then
		return nil
	end
	return st
end

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- after any admin change: plot visuals, tutorial, snapshot
local function adminTouched(st)
	tutorialCheck(st)
	syncPlot(st)
	updateLeaderstats(st)
	markDirty(st)
end

function Admin.IsLoaded(player: Player): boolean
	return adminSt(player) ~= nil
end

-- one row per loaded player (server info / player picker)
function Admin.PlayerRows()
	local rows = {}
	for player, st in pairs(P) do
		if player.Parent == Players then
			local d = st.data
			local inPen = 0
			for i = 1, d.cap do
				if d.pen[i] then inPen += 1 end
			end
			table.insert(rows, {
				userId = player.UserId,
				name = player.Name,
				display = player.DisplayName,
				plot = st.plot,
				cash = d.cash,
				range = d.range,
				income = baseIncome(d) * cashMul(d),
				lucky = d.luckyCharges,
				eggs = (d.eggs.Scaled or 0) + (d.eggs.Rainbow or 0),
				pen = inPen,
				cap = d.cap,
				bag = #d.bag,
				gun = d.gun,
				passes = { x2Cash = hasPass(d, "x2Cash"), x2Range = hasPass(d, "x2Range"), x2Luck = hasPass(d, "x2Luck") },
			})
		end
	end
	table.sort(rows, function(a, b) return a.plot < b.plot end)
	return rows
end

function Admin.GiveCash(player: Player, n: number): (boolean, string)
	local st = adminSt(player)
	if not st then return false, "player not loaded" end
	if not finite(n) or n == 0 then return false, "invalid amount" end
	addCash(st.data, math.clamp(n, -MAX_NUMBER, MAX_NUMBER))
	adminTouched(st)
	notify(player, if n > 0 then "ADMIN GIFT: +" .. Config.Money(n) .. " CASH!" else "An admin removed " .. Config.Money(-n) .. " cash.", GOLD)
	return true, (if n > 0 then "+" else "-") .. Config.Money(math.abs(n))
end

function Admin.GiveRange(player: Player, n: number): (boolean, string)
	local st = adminSt(player)
	if not st then return false, "player not loaded" end
	if not finite(n) or n == 0 then return false, "invalid amount" end
	applyRange(st, st.data.range + math.clamp(n, -MAX_NUMBER, MAX_NUMBER))
	adminTouched(st)
	notify(player, if n > 0 then "ADMIN GIFT: +" .. Config.Format(n) .. " RANGE!" else "An admin removed " .. Config.Format(-n) .. " range.", GOLD)
	return true, (if n > 0 then "+" else "-") .. Config.Format(math.abs(n)) .. " range"
end

function Admin.GiveLucky(player: Player, n: number): (boolean, string)
	local st = adminSt(player)
	if not st then return false, "player not loaded" end
	if not isInt(n, -1e6, 1e6) or n == 0 then return false, "invalid amount" end
	local d = st.data
	d.luckyCharges = math.clamp(d.luckyCharges + n, 0, 1e6)
	adminTouched(st)
	if n > 0 then
		notify(player, "ADMIN GIFT: +" .. n .. " LUCKY SNIPE" .. (if n == 1 then "" else "S") .. "!", GREEN)
	end
	return true, (if n > 0 then "+" else "") .. n .. " Lucky Snipes"
end

function Admin.GiveDice(player: Player, t: number, n: number): (boolean, string)
	local st = adminSt(player)
	if not st then return false, "player not loaded" end
	if not isInt(t, 1, #Config.Dice) then return false, "invalid dice type" end
	if not isInt(n, -DICE_UP_MAX, DICE_UP_MAX) or n == 0 then return false, "invalid amount" end
	local d = st.data
	local have = d.diceUp[t] or 0
	local now = math.clamp(have + n, 0, DICE_UP_MAX)
	d.diceUp[t] = now
	adminTouched(st)
	local dname = string.upper((Config.Dice[t] and Config.Dice[t].name) or "Dice")
	if now > have then
		notify(player, "ADMIN GIFT: +" .. (now - have) .. " " .. dname .. " DICE! (" .. now .. "/" .. DICE_UP_MAX .. ")", GOLD)
	end
	if now == have then
		return true, dname .. " dice already " .. now .. "/" .. DICE_UP_MAX
	end
	return true, dname .. " dice " .. have .. " -> " .. now .. "/" .. DICE_UP_MAX
end

function Admin.GiveEggs(player: Player, kind: string, n: number): (boolean, string)
	local st = adminSt(player)
	if not st then return false, "player not loaded" end
	if type(kind) ~= "string" or not EGGS[kind] then return false, "invalid egg" end
	if not isInt(n, 1, 100) then return false, "invalid amount" end
	local d = st.data
	local have = d.eggs[kind] or 0
	d.eggs[kind] = math.clamp(have + n, 0, 1e4)
	local added = d.eggs[kind] - have
	adminTouched(st)
	local ename = string.upper(EGGS[kind].name or kind)
	notify(player, "ADMIN GIFT: +" .. added .. " " .. ename .. (if added == 1 then "" else "S") .. "! Place "
		.. (if added == 1 then "it" else "them") .. " in your pen to open.", GOLD)
	return true, "+" .. added .. " " .. ename .. (if added == 1 then "" else "S")
end

-- a specific monster (species s, size z, mutation m) x n: into the backpack (pen if the backpack is full)
function Admin.GivePet(player: Player, s: number, z: number, m: number, n: number): (boolean, string)
	local st = adminSt(player)
	if not st then return false, "player not loaded" end
	if not isInt(s, 1, #Config.Species) or not isInt(z, 1, #Config.Sizes) or not isInt(m, 1, #Config.Mutations) then
		return false, "invalid monster"
	end
	if not isInt(n, 1, 20) then return false, "invalid amount" end
	local d = st.data
	local given, toPen = 0, false
	local doneBefore = completedBiomes(d)
	local name = Config.FullName({ s = s, z = z, m = m })
	for _ = 1, n do
		local pet = { id = d.nid, s = s, z = z, m = m } :: any
		if (Config.Species[s] :: any).event then pet.x = math.floor(Config.EventX(s, math.max(1, unlockedCount(d.range))) * 1000 + 0.5) / 1000 end
		if #d.bag < Config.BagMax then
			table.insert(d.bag, pet)
		else
			local slot = firstEmptySlot(d)
			if not slot then break end
			d.pen[slot] = pet
			toPen = true
		end
		d.nid += 1
		given += 1
	end
	if given == 0 then
		return false, player.DisplayName .. "'s backpack and pen are full"
	end
	local key = Config.IdxKey(s)
	d.idx[key] = bit32.bor(d.idx[key] or 0, bit32.lshift(1, m - 1))
	local odds = Config.Odds({ s = s, z = z, m = m })
	if odds > (d.bestOdds or 0) then
		d.bestOdds = odds
		d.bestCatch = string.upper(name)
	end
	if keepUp(d) then toPen = true end
	if toPen then renderPen(st) end
	if completedBiomes(d) > doneBefore then
		notify(player, "INDEX COMPLETE! +" .. math.floor(Config.IndexBonus * 100 + 0.5) .. "% CASH!", GOLD)
	end
	adminTouched(st)
	notify(player, "ADMIN GIFT: " .. (if given > 1 then given .. "x " else "") .. string.upper(name) .. "! (check your backpack)", GOLD)
	return true, (if given > 1 then given .. "x " else "") .. name .. (if given < n then " (only " .. given .. " fit)" else "")
end

-- game pass effect for this session only (not saved; a real pass owner keeps theirs on rejoin)
function Admin.SetPass(player: Player, key: string, on: boolean): (boolean, string)
	local st = adminSt(player)
	if not st then return false, "player not loaded" end
	local gp = nil
	for _, g in ipairs(GAMEPASSES) do
		if g.key == key then gp = g end
	end
	if not gp then return false, "invalid pass" end
	if type(on) ~= "boolean" then return false, "invalid state" end
	setPass(st, key, on)
	adminTouched(st)
	notify(player, string.upper(gp.name) .. (if on then " ON (admin gift for this session)!" else " OFF"), GOLD)
	return true, gp.name .. (if on then " ON" else " OFF")
end

-- wipe the player's progress back to a fresh profile (keeps Robux receipts so purchases can't be re-granted)
function Admin.ResetData(player: Player): (boolean, string)
	local st = adminSt(player)
	if not st then return false, "player not loaded" end
	local d = st.data
	local receipts = d.receipts
	local firstJoin = d.firstJoin -- v11: a reset keeps the first-join date (OG); tags live in TagService's own store
	local fresh = DataService.Default()
	table.clear(d)
	for k, v in pairs(fresh) do
		d[k] = v
	end
	d.receipts = receipts
	if type(firstJoin) == "number" then d.firstJoin = firstJoin end
	d.lastOnline = os.time()
	st.unlocked = unlockedCount(d.range)
	st.plotInc, st.plotMul, st.tutSign, st.affDummy, st.affCap = nil, nil, nil, nil, nil
	ensureQuests(st)
	renderEggs(st)
	renderPen(st)
	plotCall("SetDummy", st.plot, d.dum)
	setCapSign(st)
	plotCall("SetRange", st.plot, d.range)
	st.chestReady, st.chestWait = os.time() >= d.chestAt, chestWait(d, os.time())
	plotCall("SetChestReady", st.plot, st.chestReady, st.chestWait)
	giveBlaster(player, d.gun)
	adminTouched(st)
	lbDueAt = math.min(lbDueAt, os.time() + 3)
	notify(player, "Your progress was reset by an admin.", RED)
	task.spawn(function()
		pcall(DataService.Save, player)
	end)
	return true, "data reset"
end

-- weather events
function Admin.EventInfo()
	local list = {}
	for _, def in ipairs(EVENTS.list or {}) do
		table.insert(list, { id = def.id, name = def.name or def.id, seconds = def.seconds or 300 })
	end
	local cur = false
	if curEvent and os.time() < curEvent.endsAt then
		cur = { id = curEvent.def.id, name = curEvent.def.name or curEvent.def.id, endsAt = curEvent.endsAt }
	end
	local nxt = false
	if nextEvent then
		nxt = { id = nextEvent.def.id, name = nextEvent.def.name or nextEvent.def.id, at = nextEvent.at }
	end
	return { list = list, current = cur, nextEvent = nxt }
end

function Admin.StartEvent(id: string): (boolean, string)
	local def = nil
	for _, e in ipairs(EVENTS.list or {}) do
		if e.id == id then def = e end
	end
	if not def then return false, "unknown event" end
	local now = os.time()
	startEvent(def, now, now)
	return true, (def.name or def.id) .. " started"
end

function Admin.EndEvent(): (boolean, string)
	if not curEvent or os.time() >= curEvent.endsAt then return false, "no weather event is running" end
	curEvent.endsAt = os.time() -- the next event tick (<= 1 s) announces "THE ... IS OVER!"
	return true, "event ended"
end

-- server luck (mult <= 1 or endsAt in the past = off)
function Admin.SetServerLuck(mult: number, endsAt: number, global: boolean)
	if not finite(mult) or not finite(endsAt) or mult <= 1 or endsAt <= os.time() then
		serverLuck.mult, serverLuck.endsAt, serverLuck.global = 1, 0, false
	else
		serverLuck.mult = math.clamp(mult, 1, 1e6)
		serverLuck.endsAt = math.floor(endsAt)
		serverLuck.global = global == true
	end
	ReplicatedStorage:SetAttribute("SFM_ServerLuck", serverLuck.mult)
	ReplicatedStorage:SetAttribute("SFM_ServerLuckEnd", serverLuck.endsAt)
	ReplicatedStorage:SetAttribute("SFM_ServerLuckGlobal", serverLuck.global)
end

function Admin.GetServerLuck(): (number, number, boolean)
	if serverLuckMul() > 1 then
		return serverLuck.mult, serverLuck.endsAt, serverLuck.global
	end
	return 1, 0, false
end

GameService._test = { keepUp = keepUp, nameOldEggs = nameOldEggs }

return GameService
