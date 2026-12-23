-- v23: the real BossShow with the real ModeController: the shot, the reload, the flight, win / escape
local pass, fail = 0, 0
local function check(c, what) if c then pass += 1 else fail += 1 print("FAIL: " .. what) end end
local RS = game:GetService("ReplicatedStorage")
local Config = require(SHARED.Config)
local B = Config.Boss
local fake = {}
local sig = {}
local meta = getmetatable(Instance.new("Folder"))
function meta:GetAttributeChangedSignal(k) sig[k] = sig[k] or NEW_SIGNAL() return sig[k] end
FIRE_ATTR = function(_, k) if sig[k] then sig[k]:Fire() end end
local function part(p, size, cf) local x = Instance.new("Part") x.Size = size x.CFrame = cf x.Transparency = 0 x.Parent = p return x end
STUB(SHARED, "MonsterBuilder", { Build = function(s)
	local m = Instance.new("Model")
	part(m, Vector3.new(6, 8, 6), CFrame.new(0, 4, 0))
	m.GetPivot = function() return CFrame.new() end
	m.PivotTo = function(_, cf) fake.cf = cf end
	fake.s = s
	return m
end, Scale = function(m, k) fake.k = k for _, x in ipairs(m:GetDescendants()) do if x:IsA("BasePart") then x.CFrame = CFrame.new(0, x.CFrame.Y * k, 0) x.Size *= k end end end })
local sets = {}
local label = { Holder = {}, Set = function(_, v, t) table.insert(sets, { v, t }) end }
local UIF = Instance.new("ModuleScript") -- (UI already exists as a stub: the sign gets its own Theme / Gloss)
local fixed = os.time()
local St = require(Client.Store) St.Get = function() return { range = 1e12, gun = 1, dum = 1 } end St.ServerNow = function() return os.time() end
local hits, answer = 0, { ok = true, dmg = 100, crit = false, hp = 900 }
INVOKE = function(n) if n == "BossHit" then hits += 1 return answer end return { ok = false, reason = "COOLDOWN" } end
require(Client.WildRenderer).NearRay = function() return nil end
local floats = {}
local U = require(Client.UI) U.Float = function(_, t) table.insert(floats, t) end
MODULE(Client, "BossShow", "BossShow")
local BS = require(Client.BossShow)
local w0 = warn warn = function() end
BS.Init()
MC.Init()
LOCAL_PLAYER:SetAttribute("PlotIndex", 3)
LOCAL_PLAYER.Character = SPAWN("R15", 0, 4)
check(not BS.Active() and BS.Hit(Vector3.new(0, 13, -3), Vector3.new(0, 0, -1)) == nil, "nothing between fights")
check(BS.Parse("") == nil and BS.Parse(nil) == nil and BS.Parse("8:2:100:5000").max == 5000, "parse")
local function begin(n, secs)
	RS:SetAttribute("SFM_BossHp", 1000) FIRE_ATTR(RS, "SFM_BossHp")
	RS:SetAttribute("SFM_Boss", "1:" .. n .. ":" .. (os.time() + (secs or B.seconds)) .. ":1000")
	if FIRE_ATTR then FIRE_ATTR(RS, "SFM_Boss") end
end
local function stop() RS:SetAttribute("SFM_BossHp", 0) RS:SetAttribute("SFM_Boss", "") if FIRE_ATTR then FIRE_ATTR(RS, "SFM_Boss") end end
begin(1)
check(BS.Active(), "a fight starts") check(fake.s == 8, "zone 1's boss") check(math.abs(fake.k - 5) < 0.01, "giant: x" .. fake.k)
check(BS.Hit(Vector3.new(0, 13, -3), Vector3.new(0, 0, -1)) == nil, "cannot be hit while it falls in")
RUN(2)
local top = BS.Place(5)
check(math.abs(top.X) <= B.sway and math.abs(top.Y - B.pos.Y) < 3, "stands on its place")
local low = math.huge for t = 1.7, 60, 0.05 do low = math.min(low, BS.Place(t).Y) end
check(low - 7 > 13, "the rock never dips into the monsters in the lane: " .. low - 7)
check(BS.Place(0).Y > 140, "falls from the sky")
MC.SetMode("snipe") RUN(3)
check(MC.GetMode() == "snipe", "in the scope")
local look = workspace.CurrentCamera.CFrame.LookVector
check(look.Y > 0.15, "the scope looks up at it: " .. look.Y)
binds.Shoot() RUN(0.6)
check(hits == 1 and #floats == 1 and floats[1] == "-100", "a shot hits: " .. hits .. " " .. tostring(floats[1]))
binds.Shoot() check(hits == 1, "reloading")
RUN(B.gap) answer = { ok = true, dmg = 220, crit = true, hp = 1 } binds.Shoot() RUN(0.6)
check(hits == 2 and floats[2] == "CRITICAL! -220", "critical")
answer = { ok = false } RUN(B.gap) binds.Shoot() RUN(0.6)
check(#floats == 2, "no number when the server says no")
check(MC.GetMode() == "snipe", "still in the scope")
-- the shape
RUN(0.1)
local o = Vector3.new(0, 13, -3)
local n, off = 0, 0
for x = -40, 40, 2 do for y = 0, 90, 2 do
	local d = (Vector3.new(x, y, B.pos.Z) - o).Unit
	if BS.Hit(o, d, 0) then n += 1 if math.abs(x) > B.width + B.sway + 4 or y < B.pos.Y - 8 or y > B.pos.Y + B.height + 10 then off += 1 end end
end end
check(n > 30 and off == 0, "hit area is the boss: " .. n .. " " .. off)
check(BS.Hit(o, Vector3.new(0, 0, 1), 0) == nil, "not behind the player")
stop() check(not BS.Active(), "beaten") RUN(3)
local n1 = CONNS and CONNS() or 0
binds.Shoot() RUN(0.6) check(hits == 3, "nobody to shoot after the fight")
begin(2, 2) RUN(1.5) check(BS.Active(), "second fight, joined late") RUN(1) stop() RUN(3) check(not BS.Active(), "gets away when the time is over")
MC.SetMode("base") RUN(1)
check(#TASK_ERRORS == 0, "errors " .. tostring(TASK_ERRORS[1])) check(not BS.Warned, "no error while moving")
print(("boss client test: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end
