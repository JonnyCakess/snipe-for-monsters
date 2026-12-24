-- v14 exclusive eggs: headless server test (real GameService + DataService + AdminService, recorded PlotService, in-memory
-- DataStore). python3 bundle.py test_eggs.luau && luau bundle.luau
local S = SERVICES
local Players, RS, SSS = S.Players, S.ReplicatedStorage, S.ServerScriptService
local function deep(t) if type(t) ~= "table" then return t end local o = {} for k, v in pairs(t) do o[k] = deep(v) end return o end
STORE = {}
S.DataStoreService.GetDataStore = function() return {
	GetAsync = function(_, k) return deep(STORE[k]) end,
	UpdateAsync = function(_, k, fn) local r = fn(deep(STORE[k])) if r then STORE[k] = deep(r) end return r end,
} end
Enum.ProductPurchaseDecision = nil
local Shared = Instance.new("Folder"); Shared.Name = "Shared"; Shared.Parent = RS
MODULE(Shared, "Config", "ReplicatedStorage/Shared/Config.luau")
MODULE(Shared, "Net", "ReplicatedStorage/Shared/Net.luau")
MODULE(Shared, "Odds", "ReplicatedStorage/Shared/Odds.luau")
STUB(Shared, "ModelKit", { BuildBlaster = function() return nil end })
local Server = Instance.new("Folder"); Server.Name = "Server"; Server.Parent = SSS
PLOT = { owner = {}, eggs = {}, how = {} }
HATCH_FAIL = false
STUB(Server, "PlotService", setmetatable({
	Assign = function(p) for i = 1, 6 do if not PLOT.owner[i] then PLOT.owner[i] = p PLOT.eggs[i] = {} return i end end end,
	Release = function(p) for i = 1, 6 do if PLOT.owner[i] == p then PLOT.owner[i] = nil PLOT.eggs[i] = {} end end end,
	RenderEggs = function(i, slots, changed, how) PLOT.eggs[i] = slots PLOT.how[i] = how end,
	SpawnCFrame = function() return nil end,
}, { __index = function() return function() end end }))
MODULE(Server, "Guide", "ServerScriptService/Server/Guide.luau")
MODULE(Server, "HoldService", "ServerScriptService/Server/HoldService.luau")
MODULE(Server, "DataService", "ServerScriptService/Server/DataService.luau")
local gsMod = MODULE(Server, "GameService", "ServerScriptService/Server/GameService.luau")
MODULE(Server, "TagService", "ServerScriptService/Server/TagService.luau")
local adMod = MODULE(Server, "AdminService", "ServerScriptService/Server/AdminService.luau")
local pass, fail = 0, 0
local function check(c, what) if c then pass += 1 else fail += 1 print("FAIL: " .. what) end end

require(Shared.Net)
local Config = require(Shared.Config)
for i, p in ipairs(Config.Products) do p.id = 100 + i end
local DS = require(Server.DataService)
local GS = require(gsMod)
GS.Init()
local function join(name, uid, rank)
	local p = Instance.new("Player")
	p.Name = name p.DisplayName = name p.UserId = uid p._rank = rank or 0 p.Parent = Players
	Players.PlayerAdded:Fire(p)
	RUN(3)
	return p
end
local function leave(p) p.Parent = nil Players.PlayerRemoving:Fire(p) RUN(3) end
local Action = RS.Remotes.Action
local function act(p, name, arg) return Action.OnServerInvoke(p, name, arg) end
local function data(p) return GS.GetData(p) end
local pid = 0
local function buy(p, key, again)
	if not again then pid += 1 end
	return S.MarketplaceService.ProcessReceipt({ PlayerId = p.UserId, ProductId = Config.ProductByKey[key].id, PurchaseId = "R" .. pid })
end
local function plotOf(p) for i = 1, 6 do if PLOT.owner[i] == p then return i end end end
local function open(p, slot, plot) RUN(1.6) return act(p, "OpenEgg", { plot = plot or plotOf(p), slot = slot }) end
local function pets(d) local n = #d.bag for i = 1, d.cap do if d.pen[i] then n += 1 end end return n end
local function clearPets(d) d.bag = {} for i = 1, d.cap do d.pen[i] = false end end
local function lastNote(p) for i = #FIRED, 1, -1 do if FIRED[i].name == "Notify" and FIRED[i].to == p then return FIRED[i].args[1] end end end
local function lastState(p) for i = #FIRED, 1, -1 do if FIRED[i].name == "State" and FIRED[i].to == p then return FIRED[i].args[1] end end end
-- invariants: never more placed than owned, slots unique, the plot shows exactly the placed eggs
local function sane(p, what)
	local d, per, seen = data(p), {}, {}
	for _, e in ipairs(d.eggsPlaced) do
		per[e.k] = (per[e.k] or 0) + 1
		check(not seen[e.slot] and e.slot >= 1 and e.slot <= 3, what .. ": slot " .. tostring(e.slot))
		seen[e.slot] = e.k
	end
	for k, n in pairs(per) do check(n <= d.eggs[k], what .. ": placed <= owned " .. k) end
	for k, n in pairs(d.eggs) do check(n >= 0, what .. ": count >= 0") end
	for s = 1, 3 do check((PLOT.eggs[plotOf(p)][s] or false) == (seen[s] or false), what .. ": plot spot " .. s) end
end

-- 1. several bought at once; nothing opens by itself; receipts are not granted twice
local a = join("Ann", 11)
local b = join("Ben", 22)
check(lastState(a).eggSlots[1] == false and #lastState(a).eggSlots == 3, "snapshot eggSlots")
buy(a, "Scaled3")
check(string.find(lastNote(a), "3 Monster Eggs added! Place them in your pen to open.", 1, true), "toast x3: " .. tostring(lastNote(a)))
buy(a, "Scaled3", true)
check(data(a).eggs.Scaled == 3, "receipt replay is not granted twice")
buy(a, "Rainbow1")
check(lastNote(a) == "Rainbow Egg added! Place it in your pen to open.", "toast x1")
RUN(30)
check(data(a).eggs.Scaled == 3 and data(a).eggs.Rainbow == 1 and pets(data(a)) == 0, "nothing opens on its own")
check(STORE["u_11"] ~= nil or next(STORE) ~= nil, "saved")

-- 2. placing
local r = act(a, "OpenEgg", "Scaled")
check(not r.ok and data(a).eggs.Scaled == 3, "old style OpenEgg(kind) refused")
r = act(a, "PlaceEgg", "Scaled") check(r.ok, "place 1") sane(a, "place 1")
r = act(a, "PlaceEgg", "Rainbow") check(r.ok, "place 2")
r = act(a, "PlaceEgg", "Rainbow") check(not r.ok and data(a).eggs.Rainbow == 1, "no second rainbow to place")
r = act(a, "PlaceEgg", "Scaled") check(r.ok, "place 3")
r = act(a, "PlaceEgg", "Scaled") check(not r.ok and r.msg == "Open an egg first!", "4th refused: " .. tostring(r.msg))
for _, bad in ipairs({ "Nope", 5, {}, true }) do check(not act(a, "PlaceEgg", bad).ok, "bad kind") end
check(not act(b, "PlaceEgg", "Scaled").ok, "Ben has none")
sane(a, "placed")
RUN(1) S.RunService.Heartbeat:Fire(0.03) check(lastState(a).eggSlots[1] == "Scaled" and lastState(a).eggSlots[2] == "Rainbow", "snapshot shows placed")

-- 3. a second player's prompt
r = open(b, 1, plotOf(a)) check(not r.ok and data(a).eggs.Scaled == 3 and pets(data(b)) == 0, "Ben can't open Ann's egg")
for _, bad in ipairs({ 0, 4, 1.5, "1", 0 / 0, math.huge }) do
	check(not act(a, "OpenEgg", { plot = plotOf(a), slot = bad }).ok, "bad slot")
end
check(not act(a, "OpenEgg", nil).ok and not act(a, "OpenEgg", {}).ok, "bad arg")
check(data(a).eggs.Scaled == 3, "untouched")

-- 4. pick up
r = act(a, "PickUpEgg", 1) check(r.ok and data(a).eggs.Scaled == 3 and #data(a).eggsPlaced == 2, "pick up keeps the egg") sane(a, "pick up")
check(not act(a, "PickUpEgg", 1).ok, "pick up twice")
r = open(a, 1) check(not r.ok and data(a).eggs.Scaled == 3, "empty spot")

-- 5. opening: exactly one, double click, too fast on another one
r = open(a, 2)
check(r.ok and r.roll.eggKind == "Rainbow" and r.roll.eggSlot == 2 and r.roll.eggPlot == plotOf(a) and r.roll.pet.m == 5, "rainbow hatches")
check(PLOT.how[plotOf(a)] == "hatch", "plot told: hatch")
local r2 = act(a, "OpenEgg", { plot = plotOf(a), slot = 2 })
check(not r2.ok and data(a).eggs.Rainbow == 0 and pets(data(a)) == 1, "double click opens one")
r2 = act(a, "OpenEgg", { plot = plotOf(a), slot = 3 })
check(not r2.ok and data(a).eggs.Scaled == 3 and pets(data(a)) == 1, "second egg waits for the first roll")
sane(a, "opened")
-- "better than your best monster"
local best = 0
for i = 1, data(a).cap do if data(a).pen[i] then best = math.max(best, Config.PetIncome(data(a).pen[i])) end end
r = open(a, 3) check(r.ok and Config.PetIncome(r.roll.pet) > best, "beats the best monster")
do -- v20.4: the percent is kept on the monster and shown
	local pet = r.roll.pet
	local ok = false
	for _, v in ipairs(Config.Eggs.Scaled.beat) do ok = ok or pet.b == v end
	check(ok and Config.EggBonus(pet) == "+" .. pet.b .. "%", "egg percent on the monster: " .. tostring(pet.b))
	check(Config.PetIncome(pet) >= best * (1 + pet.b / 100) * 0.999, "it really is that much better")
	check(Config.EggBonus({ s = 1, z = 1, m = 1 }) == nil and Config.EggBonus({ b = "x" }) == nil, "no percent on other monsters")
end

do -- v20.5: egg monsters keep up with the best caught one
	local K = GS._test
	local function inv(bag, pen) return { cap = 3, bag = bag, pen = pen or { false, false, false } } end
	local weak, mid, top = { id = 1, s = 1, z = 1, m = 1 }, { id = 2, s = 20, z = 1, m = 1 }, { id = 3, s = 60, z = 3, m = 2 }
	local I = Config.PetIncome
	local egg, egg2 = { id = 9, s = 1, z = 2, m = 1, b = 50 }, { id = 10, s = 2, z = 2, m = 1, b = 500 }
	local dd = inv({ weak, egg }, { egg2, false, false })
	K.keepUp(dd)
	dd.pen[2] = mid
	check(K.keepUp(dd), "keepUp: changes for a better catch")
	check(math.abs(I(egg) / I(mid) - 1.5) < 0.002 and math.abs(I(egg2) / I(mid) - 6) < 0.01, "keepUp: +50% and +500% of the best catch")
	check(not K.keepUp(dd), "keepUp: settles, egg monsters do not push each other")
	local before = I(egg)
	table.insert(dd.bag, top) K.keepUp(dd)
	check(math.abs(I(egg) / I(top) - 1.5) < 0.002 and I(egg) > before, "keepUp: grows again")
	before = I(egg) table.remove(dd.bag) K.keepUp(dd)
	check(I(egg) == before, "keepUp: never shrinks when the best one is sold")
	check(I(mid) == I({ s = 20, z = 1, m = 1 }) and mid.x == nil, "keepUp: caught monsters untouched")
	local only = inv({ { id = 1, s = 1, z = 2, m = 1, b = 10 } }) K.keepUp(only)
	check(only.bag[1].x == nil, "keepUp: nothing to compare with")
	-- an egg monster from before v20.4: 10 % above the best catch
	local old = { id = 5, s = 1, z = 2, m = 1 } old.x = I(mid) * 1.1 / I(old)
	local dd2 = inv({ mid, old }) K.nameOldEggs(dd2)
	check(old.b == Config.Eggs.Scaled.beat[1], "old egg monster gets its percent: " .. tostring(old.b))
	local old2 = { id = 6, s = 1, z = 2, m = 1 } old2.x = I(mid) * 3.6 / I(old2)
	K.nameOldEggs(inv({ mid, old2 })) check(old2.b == 250, "old +250%: " .. tostring(old2.b))
	-- through the real game: a better monster arrives, saves and lists agree
	local rd = data(a)
	local e0 for i = 1, rd.cap do if rd.pen[i] and rd.pen[i].b then e0 = rd.pen[i] end end
	if e0 then
		local was = I(e0)
		local best = 1 for i in ipairs(Config.Species) do if I({ id = 0, s = i, z = 1, m = 1 }) > I({ id = 0, s = best, z = 1, m = 1 }) then best = i end end -- (the last ones in the list are egg and event monsters)
		table.insert(rd.bag, { id = 99999, s = best, z = 1, m = 1 })
		check(K.keepUp(rd) and I(e0) > was, "real inventory grows")
		table.remove(rd.bag)
	end
end

-- 6. full pen + backpack: refused before the egg is used
local d = data(a)
act(a, "PlaceEgg", "Scaled")
local nid = d.nid
for i = 1, d.cap do d.pen[i] = d.pen[i] or { id = 5000 + i, s = 1, z = 1, m = 1 } end
while #d.bag < Config.BagMax do table.insert(d.bag, { id = 6000 + #d.bag, s = 1, z = 1, m = 1 }) end
r = open(a, 1) check(not r.ok and string.find(r.msg, "full") and d.eggs.Scaled == 2 and d.nid == nid, "full refused: " .. tostring(r.msg)) sane(a, "full")
table.remove(d.bag)
r = open(a, 1) check(r.ok and r.roll.where == "bag" and d.eggs.Scaled == 1 and #d.bag == Config.BagMax, "last bag place used")
clearPets(d)

-- 7. a failing hatch gives the egg back and leaves no monster behind (before and after the monster was stored)
act(a, "PlaceEgg", "Scaled")
local real = Config.RollTier
Config.RollTier = function() error("boom") end
r = open(a, 1) check(not r.ok and d.eggs.Scaled == 1 and #d.eggsPlaced == 1 and pets(d) == 0, "error before storing")
Config.RollTier = real
local realOdds = Config.Odds
Config.Odds = function() error("boom2") end
r = open(a, 1) check(not r.ok and d.eggs.Scaled == 1 and #d.eggsPlaced == 1 and pets(d) == 0, "error after storing")
Config.Odds = realOdds
sane(a, "failure")

-- 8. leaving with eggs placed, rejoining on another plot
buy(a, "Rainbow3")
act(a, "PlaceEgg", "Rainbow")
local was = plotOf(a)
leave(a)
check(PLOT.eggs[was][1] == nil, "plot released: no eggs")
local c = join("Cat", 33) check(plotOf(c) == was, "someone else has the plot now")
r = open(c, 1) check(not r.ok, "Cat finds no egg")
a = join("Ann", 11)
check(plotOf(a) ~= was, "another plot")
check(data(a).eggs.Scaled == 1 and data(a).eggs.Rainbow == 3 and #data(a).eggsPlaced == 2, "eggs came back") sane(a, "rejoin")
check(not act(a, "OpenEgg", { plot = was, slot = 1 }).ok, "old plot number refused")
r = open(a, 1) check(r.ok and data(a).eggs.Scaled == 0, "opens on the new plot")
-- leaving right after opening (client still in the scene / dead): the monster is saved, the egg is gone
local n = pets(data(a))
r = open(a, 2) leave(a) a = join("Ann", 11)
check(pets(data(a)) == n + 1 and data(a).eggs.Rainbow == 2 and #data(a).eggsPlaced == 0, "opened then left")

-- 9. admin reset
act(a, "PlaceEgg", "Rainbow")
GS.Admin.ResetData(a) sane(a, "reset")
check(data(a).eggs.Rainbow == 0 and #data(a).eggsPlaced == 0 and not PLOT.eggs[plotOf(a)][1], "reset clears eggs and plot")
check(GS.Admin.GiveEggs(a, "Scaled", 4) and data(a).eggs.Scaled == 4 and pets(data(a)) == 0, "admin gift goes to the inventory")
check(string.find(lastNote(a), "Place them in your pen", 1, true), "gift toast")

-- 10. saves: old ones, broken ones, and a new save read by the old rules (eggs only)
local old = DS.Default() old.eggs = { Scaled = 4, Rainbow = 2 } old.eggsPlaced = nil
local x = DS.Sanitize(old) check(x.eggs.Scaled == 4 and x.eggs.Rainbow == 2 and #x.eggsPlaced == 0, "old save keeps its eggs")
old.eggsPlaced = { { k = "Scaled", slot = 1 }, { k = "Scaled", slot = 1 }, { k = "Rainbow", slot = 3 }, { k = "X", slot = 2 }, { k = "Scaled", slot = 9 }, "junk", { slot = 2 }, { k = "Scaled", slot = 0 / 0 } }
old.eggs.Scaled = 1
x = DS.Sanitize(old) check(x.eggs.Scaled == 1 and x.eggs.Rainbow == 2 and #x.eggsPlaced == 2, "broken placement cleaned, count kept: " .. #x.eggsPlaced)
old.eggs = { Scaled = 0, Rainbow = 0 } x = DS.Sanitize(old) check(#x.eggsPlaced == 0, "placement alone never makes an egg")
old.eggsPlaced = "x" check(#DS.Sanitize(old).eggsPlaced == 0, "junk placement")
STORE["veteran"] = nil

-- 11. conservation: owned = bought - opened under random actions of three players, with leaves and rejoins
math.randomseed(7)
local who = { { name = "P1", uid = 101 }, { name = "P2", uid = 102 }, { name = "P3", uid = 103 } }
leave(a) leave(b) leave(c)
for _, w in ipairs(who) do w.p = join(w.name, w.uid) w.bought, w.opened, w.hatched = 0, 0, {} end
local KEYS = { Scaled1 = 1, Scaled3 = 3, Rainbow1 = 1, Rainbow3 = 3, Scaled10 = 10 }
local KL = { "Scaled1", "Scaled3", "Rainbow1", "Rainbow3", "Scaled10" }
local steps, opens = 0, 0
for step = 1, 6000 do
	local w = who[math.random(1, 3)]
	local p, k = w.p, math.random(1, 100)
	if k <= 8 then
		local key = KL[math.random(1, 5)]
		buy(p, key) w.bought += KEYS[key]
		if math.random() < 0.3 then buy(p, key, true) end
	elseif k <= 45 then
		act(p, "PlaceEgg", ({ "Scaled", "Rainbow" })[math.random(1, 2)])
	elseif k <= 55 then
		act(p, "PickUpEgg", math.random(0, 4))
	elseif k <= 88 then
		local o = who[math.random(1, 3)].p
		local n0 = pets(data(p))
		if math.random() < 0.8 then RUN(1.6) end
		Config.RollTier = if math.random() < 0.05 then function() error("x") end else real
		local res = act(p, "OpenEgg", { plot = plotOf(if math.random() < 0.7 then p else o), slot = math.random(1, 3) })
		Config.RollTier = real
		if res.ok then w.opened += 1 opens += 1 check(pets(data(p)) == n0 + 1, "one monster per egg") else check(pets(data(p)) == n0, "no monster without an egg") end
	elseif k <= 92 then
		if math.random() < 0.5 then clearPets(data(p)) else act(p, "SellAll") end
	elseif k <= 95 then
		leave(p) w.p = join(w.name, w.uid)
	else
		RUN(1.6) -- two openings at once: at most one goes through
		local ok = 0
		for i = 1, 3 do if act(p, "OpenEgg", { plot = plotOf(p), slot = i }).ok then ok += 1 end end
		check(ok <= 1, "burst of requests") w.opened += ok opens += ok
	end
	for _, v in ipairs(who) do
		local e = data(v.p).eggs
		if e.Scaled + e.Rainbow ~= v.bought - v.opened then check(false, "conservation at step " .. step) error("stop") end
	end
	sane(w.p, "step " .. step)
	steps += 1
end
print(("%d random steps, %d opened, bought %d"):format(steps, opens, who[1].bought + who[2].bought + who[3].bought))
print(("eggs server test: %d passed, %d failed"):format(pass, fail))
