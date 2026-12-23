-- (after the head of tests/hold/test_server.luau) the real server: steps in order and out of order, the $1 dummy, SKIP saved, rejoin
local function snap(p) for i = #FIRED, 1, -1 do local f = FIRED[i] if f.name == "State" and f.to == p then return f.args[1] end end return nil end
local function now(p) RUN(1.5) S.RunService.Heartbeat:Fire(0.1) RUN(0.1) return snap(p) end
local s = now(a)
check(s.objective.target == "snipe" and s.tutorial == 1 and s.tutSkip == false and s.seen == false, "new player: shoot")
check(act(a, "Seen").ok and now(a).seen == true, "Seen")
local d = data(a)
d.idx["1"] = 1 s = now(a) check(s.objective.target == "dummySign", "caught: buy the dummy")
d.cash = 0 check(act(a, "BuyDummySign").ok == false, "no money, no dummy") RUN(0.6)
d.cash = 5 check(act(a, "BuyDummySign").ok and d.cash >= 4 and d.cash < 5 and d.dum == 1, "the first dummy costs $1") s = now(a) check(s.objective.target == "train", "then train")
-- leaves in the middle
a.Parent = nil Players.PlayerRemoving:Fire(a) RUN(2)
local a2 = join("Ann", 11) s = now(a2) check(s.objective.target == "train" and s.seen == true and s.tutSkip == false, "rejoin: same step")
d = data(a2) d.range = 25 s = now(a2) check(s.objective.target == "gunShop", "then the gun")
RUN(0.6) check(act(a2, "SkipTutorial").ok, "SKIP") s = now(a2) check(s.tutSkip == true and s.objective.target == "gunShop" and s.tutorial == 4, "SKIP hides the pictures only: steps and line stay")
d.cash = 30 check(act(a2, "BuyGun", 2).ok, "gun") s = now(a2) check(s.tutorial == 5 and s.objective.target == "chest", "tutorial done, the guide goes on")
a2.Parent = nil Players.PlayerRemoving:Fire(a2) RUN(2)
local a3 = join("Ann", 11) check(now(a3).tutSkip == true, "SKIP is remembered")
-- another order: gun and range before the dummy; an old save and rubbish
d = data(b) d.idx["1"] = 1 d.range = 40 d.bestGun, d.gun = 2, 2 s = now(b) check(s.objective.target == "dummySign", "other order: the dummy is still missing")
d.cash = 1 RUN(0.6) act(b, "BuyDummySign") s = now(b) check(s.tutorial == 5, "all at once")
check(d.tutSkip == false, "not skipped") local DS = require(Server.DataService)
check(#game.JobId > 0 and DS ~= nil, "data service")
print(("tutorial server test: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end
