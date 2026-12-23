-- Server fixes of the playtest review, on the real GameService + DataService (mock from tests/eggs, in-memory DataStore).
local S = SERVICES
local Players, RS, SSS = S.Players, S.ReplicatedStorage, S.ServerScriptService
local function deep(t) if type(t) ~= "table" then return t end local o = {} for k, v in pairs(t) do o[k] = deep(v) end return o end
STORE = {}
STORE_DOWN = false
S.DataStoreService.GetDataStore = function() return {
	GetAsync = function(_, k) return deep(STORE[k]) end,
	UpdateAsync = function(_, k, fn) if STORE_DOWN then error("store down") end local r = fn(deep(STORE[k])) if r then STORE[k] = deep(r) end return r end,
} end
Enum.ProductPurchaseDecision = nil
local Shared = Instance.new("Folder"); Shared.Name = "Shared"; Shared.Parent = RS
for _, n in ipairs({ "Config", "Net", "Odds" }) do MODULE(Shared, n, "ReplicatedStorage/Shared/" .. n .. ".luau") end
STUB(Shared, "ModelKit", { BuildBlaster = function() return nil end })
local Server = Instance.new("Folder"); Server.Name = "Server"; Server.Parent = SSS
local owner = {}
RENDERS = 0
STUB(Server, "PlotService", setmetatable({
	Assign = function(p) for i = 1, 6 do if not owner[i] then owner[i] = p return i end end end,
	Release = function(p) for i = 1, 6 do if owner[i] == p then owner[i] = nil end end end,
	RenderPen = function() RENDERS += 1 end,
	SetLeaderboards = function(b) BOARDS = b end,
}, { __index = function() return function() end end }))
MODULE(Server, "Guide", "ServerScriptService/Server/Guide.luau")
MODULE(Server, "HoldService", "ServerScriptService/Server/HoldService.luau")
MODULE(Server, "DataService", "ServerScriptService/Server/DataService.luau")
local gsMod = MODULE(Server, "GameService", "ServerScriptService/Server/GameService.luau")
local pass, fail = 0, 0
local function check(c, what) if c then pass += 1 else fail += 1 print("FAIL: " .. what) end end
local realWarn = warn
warn = function() end
require(Shared.Net)
local Config = require(Shared.Config)
local Odds = require(Shared.Odds)
for i, p in ipairs(Config.Products) do p.id = 100 + i end
local GS = require(gsMod)
GS.Init()
local function join(name, uid, wait)
	local p = Instance.new("Player")
	p.Name = name p.DisplayName = name p.UserId = uid p.Parent = Players
	Players.PlayerAdded:Fire(p)
	RUN(wait or 3)
	return p
end
local function leave(p) p.Parent = nil Players.PlayerRemoving:Fire(p) RUN(3) end
local R = RS.Remotes
local function act(p, n, a) return R.Action.OnServerInvoke(p, n, a) end
local function lastState(p) S.RunService.Heartbeat:Fire() for i = #FIRED, 1, -1 do if FIRED[i].name == "State" and FIRED[i].to == p then return FIRED[i].args[1] end end end
local function notes(p) local o = {} for _, f in ipairs(FIRED) do if f.name == "Notify" and f.to == p then table.insert(o, f.args[1]) end end return table.concat(o, "|") end
local function wildIn(b) local gone = {} local id
	for _, f in ipairs(FIRED) do
		if f.name == "WildRemove" then gone[f.args[1]] = true end
	end
	for _, f in ipairs(FIRED) do
		if f.name == "WildSpawn" then for _, w in ipairs(f.args[1]) do if w.b == b and not gone[w.id] then id = w.id end end end
	end
	return id
end

-- 1 policy -----------------------------------------------------------------------------------------------------------
POLICY.restricted[2] = true
local a = join("Ann", 1)
local b = join("Bob", 2)
RUN(1.2)
check(lastState(a).paidRandom == true, "allowed player may buy random items")
check(lastState(b).paidRandom == false, "restricted player may not")
POLICY.fail = true
local c = join("Cat", 3)
RUN(1.2)
check(lastState(c).paidRandom == false, "unknown policy counts as restricted")
POLICY.fail = false
RUN(70)
check(lastState(c).paidRandom == true, "policy is asked again until it answers")

-- 2 catches: at most one per CatchMinGap, whatever the client sends -----------------------------------------------------
local ok1 = R.Shoot.OnServerInvoke(a, wildIn(1))
check(ok1.ok == true, "first catch works")
local got = 0
for _ = 1, 40 do RUN(0.4) local r = R.Shoot.OnServerInvoke(a, wildIn(1)) if r.ok then got += 1 end end
check(got <= 8 and got >= 7, "auto-shoot cheat: 16 s give at most 8 catches, got " .. got)
check(R.Shoot.OnServerInvoke(b, wildIn(5)).reason == "MAX_RANGE", "locked zone refused")
check(R.Shoot.OnServerInvoke(b, 0 / 0).ok == false and R.Shoot.OnServerInvoke(b, "x").ok == false, "junk ids refused")

-- 3 action spam -------------------------------------------------------------------------------------------------------
RUN(5)
local r0, okN = RENDERS, 0
for _ = 1, 500 do if act(a, "EquipBest").ok then okN += 1 end end
check(okN == 25 and RENDERS - r0 == 25, "500 calls at once: 25 pen redraws, got " .. okN)
RUN(3)
check(act(a, "EquipBest").ok, "and the player can go on after a moment")

-- 4 full bag keeps the best ---------------------------------------------------------------------------------------------
local d = GS.GetData(a)
local function fill(s)
	d.bag = {}
	for i = 1, d.cap do d.pen[i] = { id = d.nid, s = s, z = 1, m = 1 } d.nid += 1 end
	for _ = 1, Config.BagMax do table.insert(d.bag, { id = d.nid, s = s, z = 1, m = 1 }) d.nid += 1 end
end
fill(1)
d.range = Config.Biomes[5].range
local before = d.nid
RUN(3)
local r = R.Shoot.OnServerInvoke(a, wildIn(5))
check(r.ok and r.where == "bag" and r.better == true and #d.bag == Config.BagMax, "full: the better catch is kept")
check(d.bag[#d.bag].id == before, "full: it is the new one")
check(string.find(notes(a), "BACKPACK FULL! Sold Blobbit", 1, true) ~= nil, "full: the player is told what was sold")
fill(40)
RUN(3)
r = R.Shoot.OnServerInvoke(a, wildIn(1))
check(r.where == "sold" and r.soldFor == Config.SellPrice(r.pet), "full: a weak catch is sold itself")

-- 5 sell from the pen with a full bag --------------------------------------------------------------------------------------
local pet = d.pen[2]
local cash = d.cash
check(act(a, "SellPen", { slot = 2, id = pet.id + 999 }).ok == false and d.pen[2] == pet, "SellPen: wrong id refused")
check(act(a, "SellPen", { slot = 2, id = pet.id }).ok and d.pen[2] == false and d.cash == cash + Config.SellPrice(pet), "SellPen pays once")
check(act(a, "SellPen", { slot = 2, id = pet.id }).ok == false, "SellPen: not twice")
check(act(a, "SellPen", { slot = 0 / 0 }).ok == false and act(a, "SellPen").ok == false and act(a, "SellPen", { slot = 99 }).ok == false, "SellPen: junk refused")

-- 6 quests: reachable size, rewards not lost overnight -------------------------------------------------------------------------
local n = Instance.new("Player")
local function hugeQuest(gun)
	local seen = {}
	for uid = 100, 160 do
		local p = join("N" .. uid, uid, 0.5)
		if GS.GetData(p) then
			for _, q in ipairs(GS.GetData(p).quests) do if Config.Quests.templates[q.t].kind == "size" then seen[q.p] = (seen[q.p] or 0) + 1 end end
		end
		leave(p)
	end
	return seen
end
local seen = hugeQuest()
check(seen[2] and not seen[4] and not seen[3], "new players are asked for BIG, not HUGE")
local db = GS.GetData(b)
for i = 1, 3 do db.quests[i].progress = db.quests[i].goal end
db.questRewards = { true, false, false }
db.boostEnd = 0
RUN(86400 - os.time() % 86400 + 2)
check(db.boostEnd > os.time(), "midnight: the unclaimed boost was given")
local pets = 0 for i = 1, db.cap do if db.pen[i] then pets += 1 end end
check(pets == 1, "midnight: the unclaimed egg was hatched")
check(db.questRewards[2] == false and db.questDay == os.time() // 86400 and db.quests[1].progress < db.quests[1].goal, "midnight: new quests")
RUN(3)
pets = 0 for i = 1, db.cap do if db.pen[i] then pets += 1 end end
check(pets == 1, "midnight: paid once")
check(act(b, "QuestClaim", 1).ok == false, "nothing to claim twice")

-- 7 receipts --------------------------------------------------------------------------------------------------------------------
local MP = S.MarketplaceService
Enum.ProductPurchaseDecision = { PurchaseGranted = "yes", NotProcessedYet = "no" }
local function buy(p, key, id) return MP.ProcessReceipt({ PlayerId = p.UserId, ProductId = Config.ProductByKey[key].id, PurchaseId = id }) end
local function slow(fn) local out task.spawn(function() out = fn() end) RUN(20) return out end
local before3 = db.luckyCharges
STORE_DOWN = true
check(slow(function() return buy(b, "Lucky3", "P1") end) == "no", "save failed: not confirmed")
check(slow(function() return buy(b, "Lucky3", "P1") end) == "no", "retry while the save still fails: still not confirmed")
check(db.luckyCharges == before3 + 3, "granted once")
STORE_DOWN = false
check(slow(function() return buy(b, "Lucky3", "P1") end) == "yes" and db.luckyCharges == before3 + 3, "confirmed once it is saved")
check(table.find(STORE["u_2"].receipts, "P1") ~= nil, "and it is in the store")

-- 8 fast server hop: the new server waits for the old one's last save ----------------------------------------------------------------
STORE["u_50"] = { schema = 2, cash = 5, range = 1, session = "job-OLD", sessionAt = os.time(), tutorial = 5, seen = true }
local hop = join("Hop", 50, 1)
check(GS.GetData(hop) == nil, "hop: waits while the old server holds the profile")
STORE["u_50"] = { schema = 2, cash = 777, range = 1, tutorial = 5, seen = true }
RUN(5)
check(GS.GetData(hop) and GS.GetData(hop).cash == 777, "hop: loads the final save")
RUN(65)
check(STORE["u_50"].session == game.JobId, "autosave stamps this server")
leave(hop)
check(STORE["u_50"].session == nil, "the final save clears the stamp")
STORE["u_51"] = { schema = 2, cash = 9, range = 1, session = "job-DEAD", sessionAt = os.time(), tutorial = 5, seen = true }
local dead = join("Dead", 51, 20)
check(GS.GetData(dead) and GS.GetData(dead).cash == 9, "crashed server: nobody is locked out")

-- 9 numbers ----------------------------------------------------------------------------------------------------------------------------
check(Config.Format(999999) == "1M" and Config.Format(999.6e9) == "1T" and Config.Format(999400) == "999K" and Config.Format(1000) == "1K", "no 1000K")
check(Config.Format(1e300) == "1.0e300", "admin numbers stay short")
for e = 3, 44 do for _, m in ipairs({ 1, 9.996, 99.96, 999.4, 999.9 }) do
	local f = Config.Format(m * 10 ^ e)
	check(#f <= 7 and not string.find(f, "1000"), "format " .. m .. "e" .. e .. " = " .. f)
end end
local P = Config.ProductByKey
local function kPer(k) return P[k].k / P[k].robux end
local function sPer(k) return P[k].seconds / P[k].robux end
check(kPer("Range2") > kPer("Range1") and kPer("Range3") > kPer("Range2"), "bigger range packs are better value (tags say so)")
check(sPer("Money2") > sPer("Money1") and sPer("Money3") > sPer("Money2") and sPer("Money4") > sPer("Money3"), "bigger cash packs too")
for _, sec in ipairs({ { "Lucky1", "Lucky3", "Lucky10" }, { "Scaled1", "Scaled3", "Scaled10" }, { "Rainbow1", "Rainbow3" } }) do
	for i = 2, #sec do check(P[sec[i]].amount / P[sec[i]].robux > P[sec[i - 1]].amount / P[sec[i - 1]].robux, sec[i] .. " is better value") end
end

-- 10 shown odds == real rolls -------------------------------------------------------------------------------------------------------------
local function sum(t) local x = 0 for _, v in ipairs(t) do x += v end return x end
local rng = Random.new()
for _, case in ipairs({ { dice = { 1 }, mult = 1 }, { dice = { 2, 2, 1 }, mult = 3, lucky = true }, { dice = { 5, 5, 5, 5, 5, 5, 5, 5 }, mult = 6 } }) do
	local o = Odds.Catch(case.dice, if case.lucky then case.mult / 3 else case.mult, case.lucky)
	check(math.abs(sum(o.sizes) - 1) < 1e-9 and math.abs(sum(o.mutations) - 1) < 1e-9, "odds sum to 100%")
	local N, cs, cm = 60000, table.create(8, 0), table.create(6, 0)
	for _ = 1, N do
		local luck = case.mult
		for _, t in ipairs(case.dice) do luck *= rng:NextInteger(Config.Dice[t].min, 6) end
		local z = Config.RollTier(Config.Sizes, luck, rng)
		if case.lucky and z < 2 then z = 2 end
		cs[z] += 1
		cm[Config.RollTier(Config.Mutations, luck, rng)] += 1
	end
	for i = 1, 8 do check(math.abs(cs[i] / N - o.sizes[i]) < 0.012, "size tier " .. i .. " matches") end
	for i = 1, 6 do check(math.abs(cm[i] / N - o.mutations[i]) < 0.012, "mutation tier " .. i .. " matches") end
end
for _, kind in ipairs({ "Scaled", "Rainbow" }) do for bi = 1, 18 do
	local o = Odds.Egg(kind, bi, 1, 1)
	local t = 0 for _, e in ipairs(o.species) do t += e.chance end
	check(math.abs(t - 1) < 1e-9 and math.abs(sum(o.sizes) - 1) < 1e-9 and math.abs(sum(o.mutations) - 1) < 1e-9, kind .. " egg odds sum to 100%")
end end
check(Odds.Egg("Scaled", 1).sizes[1] == 0, "eggs are at least BIG")
check(Odds.Percent(0.123) == "12.3%" and Odds.Percent(1) == "100%" and Odds.Percent(0.01) == "1%" and Odds.Percent(0.0000093) == "0.00093%", "percent text")
check(Odds.DieHelps({ 2, 2, 2, 2, 2, 2, 2, 2 }, 2) == false and Odds.DieHelps({ 2, 2, 2, 2, 2, 2, 2, 2 }, 3) and Odds.DieHelps({ 1 }, 2), "useless dice are not sold")
-- v22: the owner is not on the leaderboards --------------------------------------------------------------------------
do
	for _, p in ipairs(Players:GetPlayers()) do leave(p) end
	local function onBoard(p)
		local n = 0
		for _, b in ipairs(BOARDS) do for _, r in ipairs(b.rows) do if r.userId == p.UserId then n += 1 end end end
		return n
	end
	local function rich(name, uid, rank)
		local p = Instance.new("Player")
		p.Name = name p.DisplayName = name p.UserId = uid p._rank = rank p.Parent = Players
		Players.PlayerAdded:Fire(p) RUN(3)
		local d = GS.GetData(p) d.cash = 5e6 d.range = 500 d.bestOdds = 900 d.bestCatch = "Blobbit"
		RUN(40)
		return p
	end
	local boss, fan = rich("Boss", 1001), rich("Fan", 61)
	check(onBoard(boss) == 0 and boss:FindFirstChild("leaderstats") == nil, "boards: the owner is on none, no player list numbers")
	check(onBoard(fan) == 3 and fan:FindFirstChild("leaderstats") ~= nil, "boards: other players are on all 3")
	check(BOARDS[1].rows[1].rank == 1 and BOARDS[1].rows[1].userId == 61, "boards: no gap where the owner would be")
	Config.HiddenOnBoards = { 62 }
	local shy = rich("Shy", 62)
	check(onBoard(shy) == 0, "boards: a listed player is hidden")
	leave(boss) leave(fan) leave(shy)
	Config.HiddenOnBoards = {}
	game.CreatorType, game.CreatorId = Enum.CreatorType.Group, 77
	local gBoss, member = rich("GBoss", 63, 255), rich("Member", 64, 10)
	check(onBoard(gBoss) == 0 and gBoss:FindFirstChild("leaderstats") == nil and onBoard(member) == 3, "boards: group owner hidden, members not")
	leave(gBoss) leave(member)
	local down = Instance.new("Player")
	down.Name = "Down" down.DisplayName = "Down" down.UserId = 65 down._rank = "no answer" down.Parent = Players
	Players.PlayerAdded:Fire(down) RUN(3) GS.GetData(down).cash = 5e6 RUN(60)
	check(onBoard(down) == 0, "boards: unknown group rank stays hidden")
	leave(down)
	game.CreatorType, game.CreatorId = Enum.CreatorType.User, 1001
	Config.HideOwnerOnBoards = false
	boss = rich("Boss", 1001)
	check(onBoard(boss) == 3, "boards: can be switched off in Config")
	leave(boss) Config.HideOwnerOnBoards = true
end
print(("playtest fixes test: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end

-- 12 the steps after the tutorial ------------------------------------------------------------------------------------------------------
do
	local G = Config.Guide
	local p = join("Gus", 70, 3)
	local d = GS.GetData(p)
	local function obj() RUN(1.1) return lastState(p).objective end
	local function text() local o = obj() return o and o.text end
	check(text() == "SHOOT A MONSTER!", "guide: the tutorial comes first")
	d.tutorial = 5
	d.range = 25 d.bestGun = 2 d.gun = 2
	local o = obj()
	check(o.text == G.steps.chest.text and o.target == "chest", "guide: chest first, with an arrow")
	-- a full pen with something better waiting does not interrupt the shown step
	local function pet(s) d.nid += 1 return { id = d.nid, s = s, z = 1, m = 1 } end
	for i = 1, d.cap do d.pen[i] = pet(1) end
	d.bag = { pet(8) }
	check(text() == G.steps.chest.text, "guide: one step at a time")
	local n0 = obj().n
	local lucky0 = d.luckyCharges
	check(act(p, "Chest").ok, "chest opens")
	check(d.luckyCharges == lucky0 + 1, "chest: one lucky snipe")
	check(d.boostEnd >= os.time() + 1795 and d.boostEnd <= os.time() + 1800, "chest: 30 minutes of 2x")
	do -- v20.2: once a day, together with the daily quests
		local r = act(p, "Chest")
		check(not r.ok and string.find(r.msg, "Next one in ", 1, true) ~= nil, "chest: only once, says when: " .. tostring(r.msg))
		check(d.chestAt % 86400 == (Config.Quests and Config.Quests.resetOffset or 0) % 86400, "chest: opens again at the daily reset")
		check(d.chestAt > os.time() and d.chestAt <= os.time() + 86400, "chest: within a day")
		local boost = d.boostEnd
		act(p, "Chest")
		check(d.boostEnd == boost and d.luckyCharges == lucky0 + 1, "chest: no second boost or snipe")
		local at = d.chestAt
		d.chestAt = os.time() - 1 -- the next day
		check(act(p, "Chest").ok, "chest: opens the next day")
		check(d.chestAt == at, "chest: again until the reset")
	end
	o = obj()
	check(o.text == G.steps.equip.text and o.target == "pets" and o.n == n0 + 1, "guide: then EQUIP BEST")
	act(p, "EquipBest")
	check(text() == G.steps.hunter.text and obj().target == "hunter", "guide: then the Monster Hunter")
	-- the pen fills again: never asked twice
	table.insert(d.bag, pet(16))
	check(text() == G.steps.hunter.text, "guide: EQUIP BEST is only taught once")
	check(act(p, "QuestsSeen").ok, "quest window opened")
	d.cash = 0
	d.boostEnd = 0
	o = obj()
	check(o.step == "goal" and (string.find(o.text, "NEXT GUN: BOOMBLOB", 1, true) or string.find(o.text, "TRAIN TO 750 RANGE: JELLY JUNGLE!", 1, true)), "guide: then a goal: " .. o.text)
	-- goal: gun, affordable, reached
	d.guide.goal = { k = "gun", i = 3 } d.guide.step = "goal" d.guide.t = 0
	for i = 1, d.cap do d.pen[i] = false end
	d.cash = 5
	o = obj()
	check(o.text == "NEXT GUN: BOOMBLOB ($2K)" and o.target == nil, "guide: saving up: line without arrow")
	d.cash = 2500
	o = obj()
	check(o.text == "BUY THE BOOMBLOB!" and o.target == "gunShop", "guide: affordable: arrow to the shop")
	act(p, "BuyGun", 3)
	o = obj()
	check(o.step == "goal" and d.guide.goal.i ~= 3 or d.guide.goal.k == "zone", "guide: the next goal follows")
	-- zone goal: the arrow only shows at first, training keeps it alive, ignoring makes it quiet
	d.cash = 0 d.guide.goal = { k = "zone", i = 3 } d.guide.t = 0
	o = obj()
	check(o.text == "TRAIN TO 750 RANGE: JELLY JUNGLE!" and o.target == "train", "guide: zone goal")
	RUN(G.arrow + 2)
	o = obj()
	check(o and o.target == nil, "guide: the goal arrow goes away, the line stays")
	for _ = 1, 200 do R.TrainHit.OnServerEvent:Fire(p) d.range = 30 RUN(2) end
	check(obj() ~= nil, "guide: a player who trains keeps the goal")
	d.range = 30
	RUN(G.ignoreGoal + 5)
	check(obj() == nil, "guide: an ignored goal goes quiet")
	-- rejoin: nothing comes back
	leave(p)
	p = join("Gus", 70, 3)
	d = GS.GetData(p)
	check(obj() == nil and d.guide.chest == 1 and d.guide.equip == 1 and d.guide.hunter == 1, "guide: still quiet and done after a rejoin")
	d.range = 800
	check(obj() ~= nil, "guide: a new zone wakes the goals")
	-- everything owned: no goal
	d.range, d.bestGun, d.gun = 1e13, #Config.Guns, #Config.Guns
	RUN(1.1)
	check(obj() == nil, "guide: nothing left to reach")
	leave(p)

	-- ignored steps
	local q = join("Ida", 71, 3)
	p, d = q, GS.GetData(q)
	d.tutorial = 5 d.range = 25 d.bestGun = 2 d.gun = 2
	check(text() == G.steps.chest.text, "ignored: chest shown")
	local nn = obj().n
	RUN(100)
	leave(q)
	q = join("Ida", 71, 3)
	p, d = q, GS.GetData(q)
	check(text() == G.steps.chest.text and d.guide.t > 95, "ignored: the time goes on after a rejoin")
	RUN(G.ignore - 90)
	o = obj()
	check(o.text == G.steps.hunter.text and o.n == nn and d.guide.chest == 2, "ignored: gone, and it does not count as done")
	RUN(G.ignore + 5)
	check(d.guide.hunter == 2 and obj().step == "goal", "ignored: the hunter too")
	leave(q)
	q = join("Ida", 71, 3)
	p = q
	check(obj().step == "goal", "ignored: not asked again after a rejoin")
	leave(q)

	-- steps done before / old saves / junk
	STORE["u_72"] = { schema = 2, tutorial = 5, seen = true, range = 1e5, gun = 8, bestGun = 8, cash = 1 }
	p = join("Old", 72, 3)
	check(obj().step == "goal", "old save that is far along: only goals")
	leave(p)
	STORE["u_73"] = { schema = 2, tutorial = 5, seen = true, range = 30, gun = 2, bestGun = 2, chestAt = 5, questRewards = { true }, questDay = os.time() // 86400,
		quests = { { t = 1, goal = 9, progress = 0 }, { t = 2, goal = 9, progress = 0 }, { t = 3, goal = 9, progress = 0 } } }
	p = join("Done", 73, 3)
	check(obj().step == "goal", "chest opened and reward collected before: both skipped")
	leave(p)
	STORE["u_74"] = { schema = 2, tutorial = 5, seen = true, guide = { chest = "x", n = -5, t = 0 / 0, step = "boom", goal = { k = "gun", i = 1e9 } } }
	p = join("Junk", 74, 3)
	check(obj() ~= nil and GS.GetData(p).guide.n >= 0, "junk guide data is repaired")
	leave(p)
end

-- 13 the v16 ladder: nobody loses anything ------------------------------------------------------------------------------------------------
do
	local DS = require(Server.DataService)
	local function zonesOf(list, r) local n = 0 for _, v in ipairs(list) do if r >= v then n += 1 end end return n end
	local now = {}
	for i, z in ipairs(Config.Biomes) do now[i] = z.range check(i == 1 or z.range > now[i - 1], "zone ranges rise") end
	for i = 2, #Config.Guns do check(Config.Guns[i].cost > Config.Guns[i - 1].cost, "gun prices rise") end
	for i = 2, #Config.Dummies do check(Config.Dummies[i].cost > Config.Dummies[i - 1].cost, "dummy prices rise") end
	for i = 2, #Config.Caps do check(Config.Caps[i][2] > Config.Caps[i - 1][2], "pen prices rise") end
	for i, r in ipairs(Config.OldRanges) do
		for _, k in ipairs({ 1, 1.01, 1.9, 5 }) do
			local range = r * k
			local d = DS.Sanitize({ schema = 2, range = range, gun = i, bestGun = i + 1, dum = i + 2, cap = 14, tutorial = 5, cash = 7,
				pen = { { id = 1, s = i * 8, z = 2, m = 2 } }, idx = { s1 = 1 } })
			check(zonesOf(now, d.range) >= zonesOf(Config.OldRanges, range) and d.range >= range, "old save keeps zone " .. i)
			check(d.gun == i and d.bestGun == i + 1 and d.dum == i + 2 and d.cap == 14 and d.cash == 7 and d.pen[1].s == i * 8 and d.idx.s1 == 1, "old save keeps everything else")
			local again = DS.Sanitize(d)
			check(again.range == d.range and again.ladder == Config.Ladder, "lifted only once")
		end
	end
	check(DS.Sanitize({ schema = 2, range = 2.6e6, ladder = Config.Ladder }).range == 2.6e6, "a new save is left alone")
	local v1 = DS.Sanitize({ range = 100, gun = 7, dum = 10, cash = 0 }) -- first save format
	check(v1.gun == 14 - 1 or v1.gun >= 13, "v1 save: gun tier as before, got " .. v1.gun)
	check(v1.dum == 22, "v1 save: dummy tier as before, got " .. v1.dum)
	-- in the game: loaded and saved again
	STORE["u_90"] = { schema = 2, tutorial = 5, seen = true, range = 2e12, gun = 21, bestGun = 21, dum = 23, cap = 18, cash = 1 }
	local p = join("Vet", 90, 3)
	RUN(1.1)
	check(lastState(p).unlocked == 18, "a finished player still has all 18 zones")
	leave(p)
	check(STORE["u_90"].range == Config.Biomes[18].range and STORE["u_90"].ladder == Config.Ladder, "saved with the new range")
	for _, z in ipairs(Config.Biomes) do check(#Config.Format(z.range) <= 5, "range fits: " .. Config.Format(z.range)) end
	for _, e in ipairs(Config.Guns) do check(#Config.Money(e.cost) <= 7, "price fits: " .. Config.Money(e.cost)) end
	for _, e in ipairs(Config.Dummies) do check(#Config.Money(e.cost) <= 7, "price fits: " .. Config.Money(e.cost)) end
	-- one paid range pack never opens a zone by itself late in the game, a full gap is never sold
	for _, pr in ipairs(Config.Products) do if pr.section == "Range" then check(pr.k < 1, pr.key .. " is part of the way") end end
end

-- 11 gamepad at the upgrade signs (client module on the same mock) --------------------------------------------------------------------------
do
	local base = getmetatable(Instance.new("Folder"))
	local old = base.__index
	base.__index = function(t, k)
		if k == "GetDescendants" then return function(self) local o = {} local function walk(i) for _, c in ipairs(i:GetChildren()) do table.insert(o, c) walk(c) end end walk(self) return o end end
		return old(t, k)
	end
	local VM = {}
	VM.__index = VM
	VM.__sub = function(x, y) return setmetatable({ Magnitude = math.sqrt((x.X - y.X) ^ 2 + (x.Y - y.Y) ^ 2 + (x.Z - y.Z) ^ 2) }, VM) end
	local function v(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, VM) end
	Vector3.new = v
	UDim2, UDim = { fromOffset = function() end, fromScale = function() end }, { new = function() end }
	local ps, uis = { PromptShown = NEW_SIGNAL(), PromptHidden = NEW_SIGNAL() }, { InputBegan = NEW_SIGNAL(), kind = "Gamepad1" }
	function uis:GetLastInputType() return { Name = self.kind } end
	S.ProximityPromptService, S.UserInputService = ps, uis
	S.GuiService = {}
	function uis:GetFocusedTextBox() return nil end
	local panel = false
	local client = Instance.new("Folder")
	local sent, mode = {}, "base"
	STUB(client, "UI", { GetMode = function() return mode end, IsBusy = function() return false end, Action = function(n) table.insert(sent, n) end,
		OpenPanel = function(n) panel = not panel and n end, ClosePanel = function() panel = false end, IsPanelOpen = function() return panel ~= false end })
	local me = Instance.new("Player")
	me:SetAttribute("PlotIndex", 2)
	local gui = Instance.new("Folder") gui.Name = "PlayerGui" gui.Parent = me
	local char = Instance.new("Model")
	local hrp = Instance.new("BasePart") hrp.Name = "HumanoidRootPart" hrp.Position = v(0, 0, 0) hrp.Parent = char
	me.Character = char
	rawset(S.Players, "_p", setmetatable({ LocalPlayer = me }, { __index = rawget(S.Players, "_p") }))
	local plots = Instance.new("Folder")
	workspace.FindFirstChild = function() return plots end
	local plot = Instance.new("Model") plot.Name = "Plot2" plot.Parent = plots
	local function sign(action, x, idx)
		local part = Instance.new("BasePart") part.Position = v(x, 0, 0) part.Parent = plot
		local cd = Instance.new("ClickDetector") cd.MaxActivationDistance = 40
		cd:SetAttribute("Action", action) cd:SetAttribute("PlotIndex", idx) cd.Parent = part
		return cd
	end
	local dummy = sign("BuyDummySign", 6, 2)
	sign("BuyCapSign", 12, 2)
	sign("BuyCapSign", 1, 3)
	local PS = require(MODULE(client, "PadSigns", "StarterPlayer/StarterPlayerScripts/Client/PadSigns.luau"))
	PS.Init()
	local function press() S.RunService.Heartbeat:Fire(0.3) uis.InputBegan:Fire({ KeyCode = Enum.KeyCode.ButtonX }, false) end
	press()
	check(#sent == 1 and sent[1] == "BuyDummySign", "pad: X buys at the nearest own sign")
	uis.kind = "Keyboard" press()
	check(#sent == 1, "pad: keyboard players are not affected")
	uis.kind = "Gamepad1" ps.PromptShown:Fire() press()
	check(#sent == 1, "pad: a prompt on screen wins")
	ps.PromptHidden:Fire() mode = "snipe" press()
	check(#sent == 1, "pad: nothing while sniping")
	mode = "base" dummy.MaxActivationDistance = 0 press()
	check(sent[2] == "BuyCapSign", "pad: maxed sign is skipped")
	hrp.Position = v(100, 0, 0) press()
	check(#sent == 2, "pad: out of reach")
	local function key(k) uis.InputBegan:Fire({ KeyCode = Enum.KeyCode[k] }, false) end
	key("ButtonY") check(panel == "Animals", "pad: Y opens Pets")
	key("ButtonY") check(panel == false, "pad: Y closes it again")
	panel = "Help" key("ButtonB") check(panel == false, "pad: B closes a window (the help window at the first spawn)")
	mode = "snipe" key("ButtonY") check(panel == false, "pad: no window while sniping") mode = "base"
end
print(("with gamepad: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end
