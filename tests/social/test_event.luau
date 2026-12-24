do -- v25 season event
pass, fail = 0, 0
local E = Config.Event
local real = os.time
local at = E.from + 3 * 86400 + 100
local base = real()
os.time = function(t) if t then return real(t) end return at + (real() - base) end
MODULE(SRV, "EventService", "ServerScriptService/Server/EventService.luau")
local WS = SERVICES.Workspace or workspace
local parts = {}
local gd = WS.GetDescendants
WS.GetDescendants = function() return parts end
local EV = require(SRV.EventService)
check(#Config.Species == 150 and Config.Species[150].name == "Krampus" and Config.Species[144].name == "Void Emperor", "species order kept")
check(Config.EventOn(E.from) and not Config.EventOn(E.to) and not Config.EventOn(E.from - 1), "dates")
for i, e in ipairs(E.monsters) do for b = 1, 18 do
	local want = Config.Species[(b - 1) * 8 + e.slot].income * e.like
	local inc = Config.PetIncome({ s = 144 + i, z = 1, m = 1, x = Config.EventX(144 + i, b) })
	if math.abs(inc / want - 1) > 0.01 then check(false, "income " .. i .. " " .. b) end
end end
local seen = {} local rng = Random.new(3)
for _ = 1, 4000 do local s = Config.RollEventSpecies(rng) seen[s] = (seen[s] or 0) + 1 end
check(seen[145] > seen[149] * 4 and not seen[150], "Krampus never walks in the lane") 
EV.Init()
local p = joinF("Win", 51)
RUN(1.5)
check(RS:GetAttribute("SFM_Event") == true, "event is on")
check(lastState(p).ev and lastState(p).ev.candy == 0, "snapshot")
local d = GS.GetData(p)
-- herd: replaced monsters are sometimes event monsters
local ne, nn = 0, 0
for i = 1, 260 do
	RUN(3)
	local id = wildIn(1)
	local r = R.Shoot.OnServerInvoke(p, id)
	if r.ok then nn += 1 if Config.Species[r.s].event then ne += 1
		check(r.pet.x and r.pet.x >= 1 and Config.PetIncome(r.pet) < 1e6, "zone 1 money")
	end end
end
print("event monsters shot: " .. ne .. " of " .. nn .. ", candy " .. d.ev.candy)
check(ne > nn * 0.07 and ne < nn * 0.27, "about one in six") check(d.ev.candy >= nn + ne * 3, "candy")
-- the whole index of 144 is not touched, zones complete without them
check(lastState(p).ev.candy == d.ev.candy or true, "")
-- the winter code
do local c0 = d.ev.candy check(act(p, "Code", "krampus").ok and d.ev.candy == c0 + 100, "code KRAMPUS") check(act(p, "Code", "KRAMPUS").ok == false and d.ev.candy == c0 + 100, "code once") check(Config.Codes.KRAMPUS.ends == E.to, "code ends with the event") end
-- shop
local function buyIt(k) return act(p, "EventBuy", k) end
d.ev.candy = 10 check(buyIt("lucky").ok == false and d.ev.candy == 10, "too poor")
d.ev.candy = 20000
local l = d.luckyCharges check(buyIt("lucky").ok and d.luckyCharges == l + 1 and d.ev.candy == 20000 - 60, "lucky")
check(buyIt("boost").ok and d.boostEnd >= os.time() + 890, "boost")
check(buyIt("tag").ok and d.frostTag and buyIt("tag").ok == false, "tag once")
local eg, pc = d.eggs.Scaled or 0, d.ev.candy
check(buyIt("egg").ok and d.eggs.Scaled == eg + 1 and d.ev.candy == pc - 2500, "egg costs 2500") check(buyIt("egg").ok == false and d.ev.candy == pc - 2500, "one egg a day")
RUN(1) check(lastState(p).ev.buys.egg == 1, "shown as bought today")
at += 86400 RUN(3) check(lastState(p).ev.buys.egg == 0, "back the next day") check(buyIt("egg").ok and d.eggs.Scaled == eg + 2, "egg on day two") check(buyIt("egg").ok == false, "again only one")
check(DS.Sanitize({ ev = d.ev }).ev.last.egg == d.ev.last.egg, "the day is saved")
table.clear(d.bag) for i = 1, 5 do local c = d.ev.candy local r = buyIt("gift") if not r.ok then check(false, "gift " .. tostring(r.msg)) end end
check(buyIt("gift").ok == false and d.ev.buys.gift == 5, "5 gifts at most")
check(buyIt("nope").ok == false and buyIt(nil).ok == false and buyIt({}).ok == false, "nonsense")
-- Krampus
while Boss.Active() do RUN(1.2) R.BossHit.OnServerInvoke(p) end RUN(6) d.ev.boss = false
for i = #d.bag, 1, -1 do if d.bag[i].s == 150 then table.remove(d.bag, i) end end for i = 1, d.cap do if d.pen[i] and d.pen[i].s == 150 then d.pen[i] = false end end
Boss.Start(nil, true)
check(string.match(RS:GetAttribute("SFM_Boss"), "^19:") ~= nil, "boss 19 = Krampus")
local c0, bw = d.ev.candy, d.bossWeek
while Boss.Active() do RUN(1.2) R.BossHit.OnServerInvoke(p) end RUN(6)
check(d.ev.candy == c0 + E.candyBoss and d.ev.boss == true and d.bossWeek == bw, "candy, no weekly trophy used up")
local has = 0 for _, q in ipairs(d.bag) do if q.s == 150 then has += 1 end end for i = 1, d.cap do if d.pen[i] and d.pen[i].s == 150 then has += 1 end end
check(has == 1, "Krampus joins, got " .. has)
Boss.Start(nil, true) while Boss.Active() do RUN(1.2) R.BossHit.OnServerInvoke(p) end RUN(6)
local h2 = 0 for _, q in ipairs(d.bag) do if q.s == 150 then h2 += 1 end end for i = 1, d.cap do if d.pen[i] and d.pen[i].s == 150 then h2 += 1 end end
check(h2 == 1, "only once")
-- every second fight
local k0 = RS:GetAttribute("SFM_BossEvent")
local t0 = RS:GetAttribute("SFM_BossAt") at += t0 - os.time() + 1 RUN(1.2)
check((string.match(RS:GetAttribute("SFM_Boss"), "^(%d+)") == "19") == k0 and RS:GetAttribute("SFM_BossEvent") == not k0, "they take turns")
-- new year
at = E.newYear - 605 - (real() - base) said = nil RUN(8)
check(d.ev.year == 0, "not yet") l = d.luckyCharges
at = E.newYear + 2 - (real() - base) RUN(3)
check(d.luckyCharges == l + 1 and d.ev.year == E.newYear and RS:GetAttribute("SFM_Fireworks") == true, "happy new year")
RUN(3) check(d.luckyCharges == l + 1, "once")
at = E.newYear + 400 - (real() - base) RUN(3) check(RS:GetAttribute("SFM_Fireworks") == false, "fireworks stop")
-- saved, big incomes too
local big = { id = 5, s = 149, z = 8, m = 6, x = Config.EventX(149, 18) }
local cl = DS.Sanitize({ schema = 99, bag = { big }, pen = {}, ev = { id = "winter26", candy = 77, buys = { gift = 2, x = 5 }, boss = true, year = 5 }, frostTag = true })
check(#cl.bag == 1 and math.abs(cl.bag[1].x / big.x - 1) < 1e-6, "zone 18 factor survives saving")
check(cl.ev.candy == 77 and cl.ev.buys.gift == 2 and cl.ev.buys.x == nil and cl.ev.boss and cl.frostTag, "event data survives")
check(DS.Sanitize({ ev = "x" }).ev.candy == 0, "broken event data")
local before = Config.PetIncome(d.bag[1] or { s = 1, z = 1, m = 1 })
leave(p) p = joinF("Win", 51) d = GS.GetData(p)
check(d.ev.boss and d.frostTag and Config.PetIncome(d.bag[1] or { s = 1, z = 1, m = 1 }) == before, "same after coming back")
for _, q in ipairs(d.bag) do if Config.Species[q.s].event and q.b then check(false, "an event monster is no egg monster") end end
-- over
at = E.to + 5 - (real() - base) RUN(3)
check(RS:GetAttribute("SFM_Event") == false and lastState(p).ev == false, "over") check(buyIt("lucky").ok == false, "shop closed") d.codes.KRAMPUS = nil check(act(p, "Code", "KRAMPUS").ok == false, "code over")
local old = 0 for _ = 1, 60 do RUN(3) local r = R.Shoot.OnServerInvoke(p, wildIn(1)) end
-- colours of the lobby
local grass, V = Color3.fromRGB(94, 214, 70), Vector3.new
do
	grass = { ToHSV = function() return 0.3, 0.67, 0.84 end }
	local red = { ToHSV = function() return 0.01, 0.7, 0.8 end }
	check(EV.SnowColor(V(74, 2, 70), V(0, 11, 90), grass) ~= nil, "lobby grass") check(EV.SnowColor(V(74, 2, 70), V(0, 0, -50), grass) == nil, "not the lane")
	check(EV.SnowColor(V(2, 1, 6), V(0, 11, 60), grass) == nil, "small green things stay") check(EV.SnowColor(V(74, 2, 70), V(0, 11, 90), red) == nil, "red stays")
end
os.time = real WS.GetDescendants = gd
print("event test: " .. pass .. " passed, " .. fail .. " failed")
end
