-- holding a monster, server rules: real GameService + DataService + HoldService
local S = SERVICES
local Players, RS, SSS = S.Players, S.ReplicatedStorage, S.ServerScriptService
local function deep(t) if type(t) ~= "table" then return t end local o = {} for k, v in pairs(t) do o[k] = deep(v) end return o end
STORE = {}
S.DataStoreService.GetDataStore = function() return {
	GetAsync = function(_, k) return deep(STORE[k]) end,
	UpdateAsync = function(_, k, fn) local r = fn(deep(STORE[k])) if r then STORE[k] = deep(r) end return r end,
} end
local Shared = Instance.new("Folder"); Shared.Name = "Shared"; Shared.Parent = RS
for _, n in ipairs({ "Config", "Net", "Odds" }) do MODULE(Shared, n, "ReplicatedStorage/Shared/" .. n .. ".luau") end
STUB(Shared, "ModelKit", { BuildBlaster = function() return nil end })
local Server = Instance.new("Folder"); Server.Name = "Server"; Server.Parent = SSS
local plots = 0
STUB(Server, "PlotService", setmetatable({ Assign = function() plots += 1 return plots end, SpawnCFrame = function() return nil end }, { __index = function() return function() end end }))
for _, n in ipairs({ "Guide", "DataService", "HoldService", "GameService" }) do MODULE(Server, n, "ServerScriptService/Server/" .. n .. ".luau") end
local pass, fail = 0, 0
local function check(c, what) if c then pass += 1 else fail += 1 print("FAIL: " .. what) end end
require(Shared.Net)
local Config = require(Shared.Config)
local GS = require(Server.GameService)
GS.Init()

local function spawnChar(p)
	local char = Instance.new("Model")
	char.ChildAdded = NEW_SIGNAL()
	local hum = Instance.new("Humanoid")
	hum.Health, hum.Died, hum.Parent = 100, NEW_SIGNAL(), char
	rawset(hum, "UnequipTools", function(self)
		for _, c in ipairs(char:GetChildren()) do if c.ClassName == "Tool" then c.Parent = p:FindFirstChildOfClass("Backpack") end end
	end)
	p.Character = char
	p.CharacterAdded:Fire(char)
	return char, hum
end
local function join(name, uid)
	local p = Instance.new("Player")
	p.Name, p.DisplayName, p.UserId = name, name, uid
	Instance.new("Backpack").Parent = p
	p.Parent = Players
	Players.PlayerAdded:Fire(p)
	RUN(3)
	local char, hum = spawnChar(p)
	RUN(1)
	return p, char, hum
end
local a, char, hum = join("Ann", 11)
local b = join("Ben", 22)
local function act(p, name, arg) return RS.Remotes.Action.OnServerInvoke(p, name, arg) end
local function data(p) return GS.GetData(p) end
local function held(p) return p:GetAttribute("SFM_Hold") end
local nid = 1000
local function give(p, s, z, m) nid += 1 table.insert(data(p).bag, { id = nid, s = s, z = z or 1, m = m or 1 }) return nid end
local function hold(p, id) RUN(0.5) return act(p, "HoldPet", id) end
local function money(p) local d = data(p) return d.cash, #d.bag end

-- ownership
local x = give(a, 3, 4, 5)
local cash0, n0 = money(a)
local r = hold(a, x)
check(r.ok and held(a) == x .. ":3:4:5", "hold: " .. tostring(held(a)))
check(select(1, money(a)) == cash0 and select(2, money(a)) == n0, "holding changes nothing")
check(hold(b, x).ok == false and held(b) == nil, "somebody else's monster is refused")
for _, bad in ipairs({ "x", {}, 0 / 0, math.huge, -1, 1.5, true }) do
	check(not hold(b, bad).ok and held(b) == nil, "bad id " .. tostring(bad))
end
check(hold(a, x).ok and held(a), "the same one again changes nothing")
check(hold(a, false).ok and held(a) == nil, "put away")
check(hold(a, false).ok, "put away twice is fine")

-- spam: at most one pick-up per 0.35 s, putting away always works
local y = give(a, 4)
hold(a, x)
local changes = 0
for i = 1, 20 do
	local before = held(a)
	act(a, "HoldPet", if i % 2 == 0 then x else y)
	if held(a) ~= before then changes += 1 end
	RUN(0.05)
end
check(changes >= 1 and changes <= 3, "20 swaps in a second -> " .. changes)
local got = 0
for _ = 1, 60 do if act(a, "HoldPet", x).ok then got += 1 end end
check(got <= 30, "the shared action limit holds: " .. got)
RUN(5)
act(a, "HoldPet", y) act(a, "HoldPet", false)
check(held(a) == nil, "put away right after a pick-up")

-- every way to lose it
local function again(id) check(hold(a, id).ok and held(a) ~= nil, "hold before the next case") end
again(x) act(a, "Sell", y) check(held(a) ~= nil, "selling another one keeps it")
act(a, "Sell", x) check(held(a) == nil, "sold")
x = give(a, 3) again(x) act(a, "Place", x) check(held(a) == nil, "placed in the pen")
check(hold(a, x).ok and held(a) ~= nil, "one from the pen can be held")
local slot for i = 1, data(a).cap do local p = data(a).pen[i] if p and p.id == x then slot = i end end
act(a, "PickUp", slot) check(held(a) ~= nil, "picked up from the pen: stays in the hands")
act(a, "Place", x) check(held(a) == nil, "placed again")
hold(a, x)
for i = 1, data(a).cap do local p = data(a).pen[i] if p and p.id == x then slot = i end end
act(a, "SellPen", { slot = slot, id = x }) check(held(a) == nil, "sold from the pen")
x = give(a, 3) again(x) act(a, "SellAll") check(held(a) == nil, "sell all")
x = give(a, 60, 8, 5) again(x) act(a, "EquipBest") check(held(a) == nil, "equip best puts it in the pen")
x = give(a, 1) again(x) RS.Remotes.TrainHit.OnServerEvent:Fire(a) check(held(a) == nil, "training")
again(x)
local wild for _, f in ipairs(FIRED) do if f.name == "WildSpawn" and f.to == a then for _, w in ipairs(f.args[1]) do if w.b == 1 then wild = w.id end end end end
r = RS.Remotes.Shoot.OnServerInvoke(a, wild) check(r.ok and held(a) == nil, "sniping: " .. tostring(r.reason))
x = data(a).bag[1] and data(a).bag[1].id or give(a, 1)
again(x)
local tool = Instance.new("Tool") tool.Name = "Blaster" tool.Parent = char char.ChildAdded:Fire(tool)
check(held(a) == nil, "blaster in hand")
again(x) check(tool.Parent ~= char, "the blaster is put down for it")
hum.Health = 0 hum.Died:Fire() check(held(a) == nil, "dead")
check(not hold(a, x).ok and held(a) == nil, "a dead player cannot hold")
char, hum = spawnChar(a) RUN(1) again(x)
char = spawnChar(a) check(held(a) == nil, "respawn")
RUN(1) again(x)
data(a).bag = {} GS.Admin.GiveCash(a, 1) check(held(a) == nil, "left the inventory in some other way")
check(held(b) == nil, "Ben never held anything")

-- not saved; gone after leaving
x = give(a, 2) again(x)
a.Parent = nil Players.PlayerRemoving:Fire(a) RUN(5)
local found = false
local function scan(t) for k, v in pairs(t) do if tostring(k):lower():find("hold") then found = true end if type(v) == "table" then scan(v) end end end
scan(STORE) check(next(STORE) ~= nil and not found, "nothing about holding in the save")
print(("hold server test: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end
