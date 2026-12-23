do -- v24 rewards
pass, fail = 0, 0
MODULE(SRV, "RewardService", "ServerScriptService/Server/RewardService.luau")
for i, b in ipairs(Config.Badges) do b.id = 900 + i end
Config.GroupId = 0
local RW = require(SRV.RewardService)
RW.Init()
local realTime = os.time
local shift = 0
os.time = function(t) if t then return realTime(t) end return realTime() + shift end
local DAY = 86400
-- the rule itself
local N = #Config.Streak
check(N == 7, "seven days")
local function sState(s, d, t) local day, ready = RW.StreakState({ streak = s, streakDay = d }, t) return day .. tostring(ready) end
check(sState(0, -1, 100) == "1true", "new player: day 1")
check(sState(1, 100, 100) == "1false", "claimed today")
check(sState(1, 99, 100) == "2true", "next day")
check(sState(3, 97, 100) == "1true", "a missed day starts again")
check(sState(7, 99, 100) == "1true", "after day 7 comes day 1")
check(sState(4, 101, 100) == "4false", "clock went back: nothing twice")
-- a week for real
local p = joinF("Eve", 31)
p.IsInGroup = function(_, g) return INGROUP[31] == g end
RUN(1.2)
local d = GS.GetData(p)
check(lastState(p).streak.day == 1 and lastState(p).streak.ready == true, "snapshot: ready")
check(lastState(p).group == false, "no group: the gift is hidden")
local c0, l0 = d.cash, d.luckyCharges
local r = act(p, "StreakClaim")
check(r.ok and d.cash >= c0 + Config.Streak[1].min and string.find(r.msg, "DAY 1", 1, true) ~= nil, "day 1: cash, " .. tostring(r.msg))
check(act(p, "StreakClaim").ok == false, "only once a day")
RUN(1.2)
check(lastState(p).streak.ready == false, "snapshot: claimed")
for day = 2, 7 do
	shift += DAY
	RUN(1.2)
	check(lastState(p).streak.day == day and lastState(p).streak.ready, "day " .. day .. " ready")
	local boost, lucky, egg = d.boostEnd, d.luckyCharges, d.eggs.Rainbow or 0
	check(act(p, "StreakClaim").ok, "claim day " .. day)
	local rw = Config.Streak[day]
	if rw.kind == "boost" then check(d.boostEnd >= os.time() + rw.seconds - 5, "boost " .. day)
	elseif rw.kind == "lucky" then check(d.luckyCharges == lucky + rw.n, "lucky " .. day)
	elseif rw.kind == "egg" then check(d.eggs.Rainbow == egg + 1, "a Rainbow Egg on day 7") end
end
check(d.streakBest == 7, "best streak")
RUN(12)
check(BADGES["31:905"] == 1, "badge: 7 days") check(BADGES["31:901"] == nil, "no badge for nothing")
shift += DAY RUN(1.2)
check(lastState(p).streak.day == 1, "week two starts at day 1")
act(p, "StreakClaim") shift += 3 * DAY RUN(1.2)
check(lastState(p).streak.day == 1 and lastState(p).streak.ready, "missed two days: day 1")
-- group
check(act(p, "GroupClaim").ok == false, "no group set")
Config.GroupId = 777
RUN(1.2)
check(lastState(p).group.id == 777 and lastState(p).group.done == false, "group shown")
check(act(p, "GroupClaim").msg == "Join the group first!", "not a member")
GROUPS[31] = "down"
check(act(p, "GroupClaim").ok == false and d.groupGift == false, "Roblox down: nothing lost")
GROUPS[31] = { { Id = 5 }, { Id = 777, Name = "x" } } -- joined while playing: IsInGroup still says no
l0 = d.luckyCharges
r = act(p, "GroupClaim")
check(r.ok and d.luckyCharges == l0 + 3 and d.groupGift, "gift: " .. tostring(r.msg))
check(act(p, "GroupClaim").ok == false and d.luckyCharges == l0 + 3, "only once")
-- badges
R.Shoot.OnServerInvoke(p, wildIn(1)) RUN(8)
check(BADGES["31:901"] == 1, "badge: first catch")
d.bossWins = 1 for s = 9, 16 do d.idx[Config.IdxKey(s)] = 1 end RUN(8)
check(BADGES["31:902"] == 1 and BADGES["31:903"] == 1, "badges: boss, zone")
check(BADGES["31:904"] == nil, "not the last zone yet")
RUN(30) check(BADGES["31:901"] == 1, "never twice")
BADGE_DOWN = true d.range = Config.Biomes[18].range RUN(11) BADGE_DOWN = false RUN(8)
check(BADGES["31:904"] == 1, "tried again after Roblox was down")
-- codes
local function code(x) return act(p, "Code", x) end
l0 = d.luckyCharges
check(code("bossfight ").ok and d.luckyCharges == l0 + 2, "BOSSFIGHT")
check(code("BOSSFIGHT").ok == false, "once")
c0 = d.cash check(code("SNIPER").ok and d.cash >= c0 + 2500, "SNIPER")
local b0 = math.max(os.time(), d.boostEnd) check(code("SPOOKY").ok and d.boostEnd >= b0 + 895, "SPOOKY")
l0 = d.luckyCharges check(code("WELCOME").ok and d.luckyCharges == l0 + 1, "WELCOME")
check(code("MONSTERS").ok and code("LUCKY").ok and code("BOOST").ok, "the old codes still work")
Config.Codes.OLD = { desc = "x", cash = 5, ends = os.time() - 1 }
check(code("OLD").msg == "This code has ended!", "an ended code")
check(code("NOPE").ok == false, "wrong code")
-- like card flag + save
check(lastState(p).likeAsked == false, "not asked yet") act(p, "LikeAsked") RUN(1.2) check(lastState(p).likeAsked == true, "asked")
leave(p) p = joinF("Eve", 31) d = GS.GetData(p)
check(d.groupGift and d.likeAsked and d.streakBest == 7 and d.streak == 1 and d.codes.SNIPER == true, "all of it is saved")
check(DS.Sanitize({ streak = 99, streakDay = "x", groupGift = 1 }).streak <= 7 and DS.Sanitize({ groupGift = 1 }).groupGift == false, "broken saves")
os.time = realTime
print("rewards test: " .. pass .. " passed, " .. fail .. " failed")
end
