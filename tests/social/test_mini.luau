do -- v26 mini games
pass, fail = 0, 0
MODULE(SRV, "MiniService", "ServerScriptService/Server/MiniService.luau")
local MS = require(SRV.MiniService) MS.Init()
local p = joinF("Mini", 71) RUN(1)
local d = GS.GetData(p)
local function wait_(s) for _ = 1, math.floor(s / 0.5) do RUN(0.5) R.TrainHit:FireServer(p) end end
local fire = R.TrainHit.OnServerEvent
local function train(s) for _ = 1, math.floor(s * 2) do RUN(0.5) fire:Fire(p) end end
check(act(p, "MiniStart", "whack").ok == false, "not while not training")
train(1) check(d.range > 0, "training works")
check(act(p, "MiniStart", "nope").ok == false and act(p, "MiniStart", nil).ok == false and act(p, "MiniStart", {}).ok == false, "nonsense")
check(act(p, "MiniEnd", 50).ok == false, "end without start")
local function game_(id, score, secs)
	check(act(p, "MiniStart", id).ok, "start " .. id) train(secs)
	local r0 = d.range local r = act(p, "MiniEnd", score) return r.roll, d.range - r0
end
local per = Config.Dummies[d.dum].gain
local r, got = game_("whack", 36, 31)
check(r.stars == 3 and math.abs(got - per * 60) < 1e-6 and r.gain == got and r.new and d.mini.whack == 36, "three stars = 60 hits, got " .. got)
r, got = game_("whack", 26, 31) check(r.stars == 2 and got == per * 30 and not r.new and r.best == 36, "two stars, best kept")
r, got = game_("whack", 0, 31) check(got == 0, "nothing for nothing")
r, got = game_("run", 3, 10) check(r.stars == 0 and got == per * 5, "a try counts a little")
r, got = game_("run", 1e9, 6) check(r.score <= 9 and got <= per * 12, "cheated score is cut: " .. r.score)
r, got = game_("catch", 1e9, 2) check(got == 0 and r.score == 0, "too short")
r, got = game_("memory", 0/0, 10) check(got == 0, "NaN")
check(act(p, "MiniEnd", 50).ok == false, "only once")
act(p, "MiniStart", "catch") RUN(40) check(act(p, "MiniEnd", 45).ok == false, "left the training: no prize")
-- fastest cheat against plain training
local a = 0 for _, g in ipairs(Config.Mini.games) do for s = 5, 60 do local _, _, h = MS.Judge(g, 1e9, s) a = math.max(a, h / s) end end
check(a <= 2, "never more than 2 hits a second, " .. a)
check(lastState(p).mini.whack == 36, "snapshot")
leave(p) p = joinF("Mini", 71) d = GS.GetData(p) check(d.mini.whack == 36 and d.mini.run ~= nil, "saved")
check(DS.Sanitize({ mini = { whack = -4, run = "x", memory = 7, zzz = 3 } }).mini.memory == 7 and DS.Sanitize({ mini = { zzz = 3, whack = -4 } }).mini.zzz == nil and DS.Sanitize({ mini = 5 }).mini ~= nil, "broken data")
print("mini test: " .. pass .. " passed, " .. fail .. " failed")
end
