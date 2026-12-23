local SRV = SERVICES.ServerScriptService.Server
for _, n in ipairs({ "FriendService", "FunnelService", "BossService" }) do MODULE(SRV, n, "ServerScriptService/Server/" .. n .. ".luau") end
local RUNS = SERVICES.RunService
RUNS.IsStudio = function() return false end
Enum.AnalyticsCustomFieldKeys = { CustomField01 = { Name = "CustomField01" } }
local Friends, Funnel, Boss = require(SRV.FriendService), require(SRV.FunnelService), require(SRV.BossService)
Friends.Init() Funnel.Init() Boss.Init()
local B = Config.Boss
local function befriend(p) p.IsFriendsWith = function(_, id) local a, b = math.min(p.UserId, id), math.max(p.UserId, id) return FRIENDS[a .. ":" .. b] == true end end
local add = Players.PlayerAdded
local function joinF(name, uid)
	local p = Instance.new("Player")
	p.Name = name p.DisplayName = name p.UserId = uid
	befriend(p)
	p.Parent = Players
	add:Fire(p)
	RUN(3)
	return p
end
-- friends ---------------------------------------------------------------------------------------
FRIENDS["11:12"] = true
local a = joinF("Ann", 11)
check(lastState(a).friends == 0, "alone: no friends")
local m0 = lastState(a).cashMul
local b = joinF("Bob", 12)
RUN(1.2)
check(lastState(a).friends == 1 and lastState(b).friends == 1, "both friends count")
check(math.abs(lastState(a).cashMul / m0 - 1.1) < 1e-6, "+10% cash, got " .. lastState(a).cashMul / m0)
check(string.find(notes(a), "FRIEND BONUS! +10% CASH!", 1, true) ~= nil, "told about it")
local c = joinF("Cat", 13)
RUN(1.2)
check(lastState(c).friends == 0 and lastState(a).friends == 1, "a stranger does not count")
FRIENDS["11:13"] = true
RUN(125)
check(lastState(a).friends == 2 and lastState(c).friends == 1, "a new friendship counts within two minutes")
leave(b)
RUN(1.2)
check(lastState(a).friends == 1, "leaving takes it away")
check(Friends.Mul(9) == 1.5 and Friends.Mul(0) == 1, "capped at +50%")
-- funnel ----------------------------------------------------------------------------------------
local function sent(p, m) local o = {} for _, s in ipairs(SENT) do if s.p == p and s.m == m then table.insert(o, s.a) end end return o end
local f = sent(a, "LogOnboardingFunnelStepEvent")
check(#f == 1 and f[1][1] == 1 and f[1][2] == "Joined", "new player: step 1 once")
RUN(3)
R.Shoot.OnServerInvoke(a, wildIn(1)) RUN(3)
local d = GS.GetData(a)
check(#sent(a, "LogOnboardingFunnelStepEvent") == 2, "first monster = step 2")
d.cash = 1e6
act(a, "BuyDummySign") RUN(3.5)
check(#sent(a, "LogOnboardingFunnelStepEvent") == 3, "dummy = step 3")
GS.Admin.GiveRange(a, 30) RUN(1.2)
check(#sent(a, "LogOnboardingFunnelStepEvent") == 4, "range 25 = step 4, got " .. #sent(a, "LogOnboardingFunnelStepEvent"))
check(#sent(a, "LogProgressionCompleteEvent") == 1, "zone 2 reached")
act(a, "BuyGun", 2) RUN(1.2)
check(#sent(a, "LogOnboardingFunnelStepEvent") == 5, "gun = step 5")
GS.Admin.GiveRange(a, Config.Biomes[5].range) RUN(1.2)
f = sent(a, "LogOnboardingFunnelStepEvent")
check(#f == 7, "zone 5 sends both steps, got " .. #f)
local inOrder = true
for i, x in ipairs(f) do if x[1] ~= i or x[2] ~= Config.Funnel[i] then inOrder = false end end
check(inOrder, "steps in order, names from Config")
act(a, "SkipTutorial") act(a, "SkipTutorial") act(a, "Invite") act(a, "Invite") RUN(0.1)
check(#sent(a, "LogCustomEvent") >= 2, "skip + invite counted")
local n = 0
for _, x in ipairs(sent(a, "LogCustomEvent")) do if x[1] == "Skip Tutorial" or x[1] == "Invite" then n += 1 end end
check(n == 2, "each once")
STORE["probe"] = nil
local cd = GS.GetData(c)
leave(c)
local left = sent(c, "LogCustomEvent")
local lg = left[#left]
check(lg and lg[1] == "Left Game" and lg[2] >= 2 and lg[3].CustomField01 == "Step: Joined", "left game says where")
c = joinF("Cat", 13)
check(#sent(c, "LogOnboardingFunnelStepEvent") == 0, "coming back sends nothing twice")
local DS = require(SRV.DataService)
check(DS.Sanitize({ schema = 99, seen = true, tutorial = 5 }).fun == #Config.Funnel, "a save from before v23 is not a new player")
check(DS.Sanitize(nil).fun == 0, "new profile starts at 0")
-- boss ------------------------------------------------------------------------------------------
local function attr(k) return RS:GetAttribute(k) end
local hit = function(p) return R.BossHit.OnServerInvoke(p) end
local at = attr("SFM_BossAt")
check(at > os.time() and at - os.time() <= B.every and (at - B.offset) % B.every == 0, "next fight on the timetable")
check((at % 1800) ~= 0, "never together with the weather")
if Boss.Active() then RUN(B.seconds + 2) at = attr("SFM_BossAt") end
check(hit(a).ok == false, "no fight, no hit")
RUN(at - os.time() + 1.2)
check(Boss.Active() and attr("SFM_Boss") ~= "", "it comes by itself")
local bo, num, ends, full = string.match(attr("SFM_Boss"), "^(%d+):(%d+):(%d+):(%d+)$")
local week = Config.BossWeek(os.time())
check(tonumber(bo) == Config.BossOfWeek(week), "boss of this week")
check(tonumber(full) == B.hp * #Players:GetPlayers(), "health for " .. #Players:GetPlayers() .. " players")
check(Boss.Start() == false, "not two at once")
RUN(1.2)
local r = hit(a)
check(r.ok and r.dmg >= 90 and attr("SFM_BossHp") == tonumber(full) - r.dmg, "a hit takes health")
check(hit(a).ok == false, "not twice in the same moment (auto-click cheat)")
RUN(1.2) hit(c) -- one hit only: no reward
local cashA, cashC, lucky = GS.GetData(a).cash, GS.GetData(c).cash, GS.GetData(a).luckyCharges
local inc = lastState(a).income
local mul = lastState(a).cashMul
local shots = 1
while Boss.Active() and shots < 400 do RUN(1.2) if hit(a).ok then shots += 1 end end
check(not Boss.Active() and attr("SFM_Boss") == "" and attr("SFM_BossHp") == 0, "beaten after " .. shots .. " shots")
check(shots <= B.seconds / B.gap, "one good player can beat it alone within the time, shots " .. shots)
local da = GS.GetData(a)
check(da.trophies[tonumber(bo)] == true and da.bossWins == 1 and da.bossWeek == week, "trophy")
check(da.luckyCharges == lucky + 1, "+1 lucky snipe")
check(da.cash >= cashA + B.weekMin, "cash")
check(GS.GetData(c).bossWins == 0, "one hit is not enough for the reward")
RUN(3)
check(math.abs(lastState(a).cashMul / mul - (1 + B.trophy)) < 1e-6, "+2% cash")
check(lastState(a).bossDone == true and lastState(c).bossDone == false, "snapshot")
check(string.find(notes(a), "BOSS REWARD", 1, true) ~= nil and string.find(notes(a), "TROPHY", 1, true) ~= nil, "told")
-- second win in the same week: only the small reward
local before = da.luckyCharges
Boss.Start()
while Boss.Active() do RUN(1.2) hit(a) end
check(da.bossWins == 2 and da.luckyCharges == before and Config.TrophyCount(da.trophies) == 1, "second win: cash only")
-- time runs out
Boss.Start()
RUN(1.2) hit(a)
RUN(B.seconds + 2)
check(not Boss.Active() and da.bossWins == 2, "gets away, nothing given")
-- saved
leave(a)
a = joinF("Ann", 11)
local d2 = GS.GetData(a)
check(d2.bossWins == 2 and Config.TrophyCount(d2.trophies) == 1 and d2.bossWeek == week, "trophies are saved")
-- reward maths + the 18 weeks
local seen, cnt = {}, 0
for w = 0, 17 do local x = Config.BossOfWeek(w) if not seen[x] then seen[x] = true cnt += 1 end end
check(cnt == 18 and Config.BossOfWeek(18) == Config.BossOfWeek(0), "18 weeks, 18 bosses")
check(Config.BossWeek(1797811200) == 0 and Config.BossWeek(1797811199) == -1 and Config.BossWeek(1797811200 + 604800) == 1, "a week starts on Monday 00:00 UTC")
for x = 1, 18 do check(Config.Species[Config.BossSpecies(x)] ~= nil, "boss species " .. x) end
local p = { bossWeek = 3, bossWins = 0, luckyCharges = 0, trophies = {} }
local cash, first, trophy = Boss.Reward(p, 2, 4, 1000)
check(cash == 1000 * B.weekSeconds and first and trophy, "first win of the week")
cash, first, trophy = Boss.Reward(p, 2, 4, 1000)
check(cash == 1000 * B.cashSeconds and not first and not trophy, "later wins")
cash, first, trophy = Boss.Reward(p, 2, 22, 0)
check(cash == B.weekMin and first and not trophy, "18 weeks later: no second trophy of the same boss")
-- nobody here
for _, q in ipairs(Players:GetPlayers()) do leave(q) end
check(Boss.Start() == false, "no fight on an empty server")
print("social test: " .. pass .. " passed, " .. fail .. " failed")
