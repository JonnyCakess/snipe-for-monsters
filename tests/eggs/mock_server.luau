-- minimal Roblox server mock for SFM admin tests
FAKE_T = 0
local realClock = os.clock
local BASE_TIME = 1765700000
local fakeOs = setmetatable({ time = function() return BASE_TIME + math.floor(FAKE_T) end, clock = function() return FAKE_T end,
	date = os.date }, { __index = os })
os = fakeOs

-- scheduler
local waiting = {}
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then print("TASK ERROR: " .. tostring(err)) end
end
task = {
	spawn = function(f, ...)
		local co = if type(f) == "thread" then f else coroutine.create(f)
		resume(co, ...)
		return co
	end,
	defer = function(f, ...) local a = table.pack(...); table.insert(waiting, { t = FAKE_T, co = coroutine.create(function() f(table.unpack(a, 1, a.n)) end) }) end,
	delay = function(d, f, ...) local a = table.pack(...); table.insert(waiting, { t = FAKE_T + (d or 0), co = coroutine.create(function() f(table.unpack(a, 1, a.n)) end) }) end,
	wait = function(d)
		local co = coroutine.running()
		table.insert(waiting, { t = FAKE_T + (d or 0.03), co = co, from = FAKE_T })
		return coroutine.yield()
	end,
}
function RUN(seconds)
	local stop = FAKE_T + seconds
	while true do
		table.sort(waiting, function(a, b) return a.t < b.t end)
		local w = waiting[1]
		if not w or w.t > stop then break end
		table.remove(waiting, 1)
		FAKE_T = math.max(FAKE_T, w.t)
		resume(w.co, if w.from then FAKE_T - w.from else 0.03) -- like Roblox: task.wait returns the time waited
	end
	FAKE_T = stop
end
wait = task.wait
warn = function(...) local t = {} for i, v in ipairs({ ... }) do t[i] = tostring(v) end print("WARN " .. table.concat(t, " ")) end
typeof = function(v)
	if type(v) == "table" and rawget(v, "__t") then return rawget(v, "__t") end
	return type(v)
end
tick = function() return FAKE_T end
time = function() return FAKE_T end

-- signals
local function signal()
	local s = { fns = {} }
	function s:Connect(fn) table.insert(self.fns, fn) return { Disconnect = function() end } end
	function s:Fire(...) for _, fn in ipairs(self.fns) do task.spawn(fn, ...) end end
	function s:Wait() return coroutine.yield() end
	return s
end
NEW_SIGNAL = signal

-- datatypes
local C3 = {}
C3.__index = C3
Color3 = {}
function Color3.new(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0, __t = "Color3" }, C3) end
function Color3.fromRGB(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end
function Color3.fromHex(h)
	h = string.gsub(h, "#", "")
	return Color3.fromRGB(tonumber(string.sub(h, 1, 2), 16), tonumber(string.sub(h, 3, 4), 16), tonumber(string.sub(h, 5, 6), 16))
end
function Color3.fromHSV(h, s, v) return Color3.new(v, v, v) end
function C3:ToHSV() local mx = math.max(self.R, self.G, self.B) return 0, 0.5, mx end
function C3:Lerp(o, t) return Color3.new(self.R + (o.R - self.R) * t, self.G + (o.G - self.G) * t, self.B + (o.B - self.B) * t) end
function C3:ToHex() return "ffffff" end
Vector3 = { new = function(x, y, z) return { X = x, Y = y, Z = z, __t = "Vector3" } end }
Vector2 = { new = function(x, y) return { X = x, Y = y, __t = "Vector2" } end }
CFrame = setmetatable({ new = function() return { __t = "CFrame" } end, Angles = function() return { __t = "CFrame" } end }, {})
Random = { new = function(seed)
	local r = {}
	function r:NextNumber(a, b) a = a or 0; b = b or 1; return a + math.random() * (b - a) end
	function r:NextInteger(a, b) return math.random(a, b) end
	return r
end }
Enum = setmetatable({}, { __index = function(_, k)
	return setmetatable({}, { __index = function(_, k2) return "Enum." .. k .. "." .. k2 end })
end })

-- instances
local Inst = {}
Inst.__index = function(t, k)
	local v = rawget(Inst, k)
	if v then return v end
	local props = rawget(t, "_p")
	if props[k] ~= nil then return props[k] end
	if k == "Parent" then return nil end
	local kids = rawget(t, "_c")
	for _, c in ipairs(kids) do if c.Name == k then return c end end
	if string.match(k, "^On") or k == "PlayerAdded" or k == "PlayerRemoving" or k == "CharacterAdded" or k == "Changed" or k == "PromptGamePassPurchaseFinished" or k == "Heartbeat" then
		local s = signal()
		props[k] = s
		return s
	end
	return nil
end
Inst.__newindex = function(t, k, v)
	if k == "Parent" then
		local old = rawget(t, "_p").Parent
		if old then
			local kids = rawget(old, "_c")
			local i = table.find(kids, t)
			if i then table.remove(kids, i) end
		end
		rawget(t, "_p").Parent = v
		if v then table.insert(rawget(v, "_c"), t) end
		return
	end
	rawget(t, "_p")[k] = v
end
function Inst:FindFirstChild(n) for _, c in ipairs(rawget(self, "_c")) do if c.Name == n then return c end end return nil end
function Inst:WaitForChild(n) local c = self:FindFirstChild(n) assert(c, "WaitForChild: missing " .. tostring(n) .. " in " .. tostring(self.Name)) return c end
function Inst:FindFirstChildOfClass(cn) for _, c in ipairs(rawget(self, "_c")) do if c.ClassName == cn then return c end end return nil end
function Inst:GetChildren() return table.clone(rawget(self, "_c")) end
function Inst:IsA(cn) return self.ClassName == cn end
function Inst:Destroy() self.Parent = nil end
function Inst:Clone() return Instance.new(self.ClassName) end
function Inst:SetAttribute(k, v) rawget(self, "_a")[k] = v end
function Inst:GetAttribute(k) return rawget(self, "_a")[k] end
function Inst:FireClient(p, ...) table.insert(FIRED, { name = self.Name, to = p, args = { ... } }) end
function Inst:FireAllClients(...) table.insert(FIRED, { name = self.Name, to = "ALL", args = { ... } }) end
function Inst:Kick(msg) KICKED[self.Name] = msg; self.Parent = nil end
function Inst:GetRankInGroup(gid) return self._rank or 0 end
function Inst:LoadCharacter() end
function Inst:PivotTo() end
FIRED = {}
KICKED = {}
Instance = { new = function(cn)
	local o = setmetatable({ _p = { ClassName = cn, Name = cn }, _c = {}, _a = {}, __t = "Instance" }, Inst)
	return o
end }

-- services
local Players = Instance.new("Players")
Players.Name = "Players"
Players.MaxPlayers = 6
function Players:GetPlayers() local o = {} for _, c in ipairs(rawget(self, "_c")) do if c.ClassName == "Player" then table.insert(o, c) end end return o end
function Players:GetPlayerByUserId(id) for _, p in ipairs(self:GetPlayers()) do if p.UserId == id then return p end end return nil end
local ReplicatedStorage = Instance.new("ReplicatedStorage")
ReplicatedStorage.Name = "ReplicatedStorage"
local ServerScriptService = Instance.new("ServerScriptService")
IS_STUDIO = false
local RunService = { IsStudio = function() return IS_STUDIO end, IsServer = function() return true end, Heartbeat = signal() }
local MarketplaceService = { PromptGamePassPurchaseFinished = signal(), UserOwnsGamePassAsync = function() return false end }
local DataStoreService = { GetDataStore = function() error("no API access (mock)") end }
PUBLISHED = {}
POLICY = { restricted = {}, fail = false } -- [userId] = true: ArePaidRandomItemsRestricted
local PolicyService = { GetPolicyInfoForPlayerAsync = function(_, p)
	if POLICY.fail then error("policy down") end
	return { ArePaidRandomItemsRestricted = POLICY.restricted[p.UserId] == true }
end }
SUBS = {}
local MessagingService = {
	PublishAsync = function(_, topic, data) table.insert(PUBLISHED, { topic = topic, data = data }) end,
	SubscribeAsync = function(_, topic, fn) SUBS[topic] = fn return { Disconnect = function() end } end,
}
FILTER_FAIL = false
local TextService = { FilterStringAsync = function(_, text, uid, ctx)
	if FILTER_FAIL then error("filter down") end
	return { GetNonChatStringForBroadcastAsync = function() return (string.gsub(text, "badword", "#######")) end }
end }
local services = { Players = Players, PolicyService = PolicyService, ReplicatedStorage = ReplicatedStorage, RunService = RunService, MarketplaceService = MarketplaceService,
	DataStoreService = DataStoreService, MessagingService = MessagingService, TextService = TextService, ServerScriptService = ServerScriptService }
game = { JobId = "job-AAAA", PlaceVersion = 7, CreatorType = Enum.CreatorType.User, CreatorId = 1001, PlaceId = 1 }
function game:GetService(n) return assert(services[n], "service " .. n) end
function game:BindToClose() end
workspace = { GetServerTimeNow = function() return FAKE_T end }

-- module loader
local SRC = ""
local function readFile(p) return assert(SOURCES[p], p) end
local cache = {}
function MODULE(parent, name, path)
	local m = Instance.new("ModuleScript")
	m.Name = name
	m._path = path
	m.Parent = parent
	return m
end
function STUB(parent, name, value)
	local m = Instance.new("ModuleScript")
	m.Name = name
	m._stub = value
	m.Parent = parent
	return m
end
require = function(m)
	if cache[m] ~= nil then return cache[m] end
	if m._stub then cache[m] = m._stub return m._stub end
	local src = readFile(SRC .. m._path)
	local f, err = loadstring(src, "=" .. m._path)
	assert(f, err)
	setfenv(f, setmetatable({ script = m }, { __index = getfenv(1) }))
	local r = f()
	cache[m] = r
	return r
end
SERVICES = services
