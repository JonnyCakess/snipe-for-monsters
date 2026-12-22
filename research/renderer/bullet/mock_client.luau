-- headless Roblox CLIENT mock for the v12 bullet cam test (fake clock + scheduler + render steps + real vector maths)
FAKE_T = 100
local fakeOs = setmetatable({ clock = function() return FAKE_T end, time = function() return 1765700000 + math.floor(FAKE_T) end, date = os.date }, { __index = os })
os = fakeOs

-- scheduler ------------------------------------------------------------------
local waiting = {}
TASK_ERRORS = {}
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(TASK_ERRORS, tostring(err))
		print("TASK ERROR: " .. tostring(err))
	end
end
task = {
	spawn = function(f, ...)
		local co = if type(f) == "thread" then f else coroutine.create(f)
		resume(co, ...)
		return co
	end,
	defer = function(f, ...)
		local a = table.pack(...)
		table.insert(waiting, { t = FAKE_T, co = coroutine.create(function() f(table.unpack(a, 1, a.n)) end) })
	end,
	delay = function(d, f, ...)
		local a = table.pack(...)
		table.insert(waiting, { t = FAKE_T + (d or 0), co = coroutine.create(function() f(table.unpack(a, 1, a.n)) end) })
	end,
	wait = function(d)
		local co = coroutine.running()
		-- task.wait() / task.wait(0) resume on the NEXT frame (like Roblox), never in the same scheduler pass
		table.insert(waiting, { t = FAKE_T + math.max(d or 0, 1e-6), co = co })
		return coroutine.yield()
	end,
}
local function runDue()
	local guard = 0
	while true do
		guard += 1
		assert(guard < 100000, "scheduler runaway")
		local best, bi = nil, nil
		for i, w in ipairs(waiting) do
			if w.t <= FAKE_T and (not best or w.t < best.t) then
				best, bi = w, i
			end
		end
		if not best then break end
		table.remove(waiting, bi)
		resume(best.co, 0.016)
	end
end
warn = function(...)
	local t = {}
	for i, v in ipairs({ ... }) do t[i] = tostring(v) end
	print("WARN " .. table.concat(t, " "))
	WARNS = (WARNS or 0) + 1
end
local realtypeof = typeof
typeof = function(v)
	if type(v) == "table" and rawget(v, "__t") then return rawget(v, "__t") end
	return realtypeof(v)
end

-- signals ----------------------------------------------------------------------
local function signal()
	local s = { fns = {} }
	function s:Connect(fn)
		local rec = { fn = fn, on = true }
		table.insert(self.fns, rec)
		return { Disconnect = function() rec.on = false end, Connected = true }
	end
	function s:Fire(...)
		for _, r in ipairs(table.clone(self.fns)) do
			if r.on then task.spawn(r.fn, ...) end
		end
	end
	function s:Wait()
		local co = coroutine.running()
		local c
		c = self:Connect(function(...) c.Disconnect() task.spawn(co, ...) end)
		return coroutine.yield()
	end
	function s:Count() local n = 0 for _, r in ipairs(self.fns) do if r.on then n += 1 end end return n end
	return s
end
NEW_SIGNAL = signal

-- vectors ----------------------------------------------------------------------
local V = {}
V.__index = function(t, k)
	if k == "Magnitude" then return math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z) end
	if k == "Unit" then
		local m = math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z)
		return Vector3.new(t.X / m, t.Y / m, t.Z / m)
	end
	return V[k]
end
V.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__mul = function(a, b)
	if type(a) == "number" then a, b = b, a end
	if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V.__div = function(a, b) return Vector3.new(a.X / b, a.Y / b, a.Z / b) end
V.__unm = function(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
V.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V.__tostring = function(a) return string.format("(%.2f, %.2f, %.2f)", a.X, a.Y, a.Z) end
function V.Cross(a, b) return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function V.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function V.Lerp(a, b, t) return a + (b - a) * t end
Vector3 = { new = function(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0, __t = "Vector3" }, V) end }
Vector3.zero = Vector3.new(0, 0, 0)
Vector3.one = Vector3.new(1, 1, 1)
Vector3.xAxis = Vector3.new(1, 0, 0)
Vector3.yAxis = Vector3.new(0, 1, 0)
Vector3.zAxis = Vector3.new(0, 0, 1)
local V2 = {}
V2.__index = function(t, k)
	if k == "Magnitude" then return math.sqrt(t.X * t.X + t.Y * t.Y) end
	return V2[k]
end
V2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
V2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
Vector2 = { new = function(x, y) return setmetatable({ X = x or 0, Y = y or 0, __t = "Vector2" }, V2) end }
Vector2.zero = Vector2.new(0, 0)

-- CFrame: p + columns x, y, z
local C = {}
local function mkC(p, x, y, z) return setmetatable({ p = p, x = x, y = y, z = z, __t = "CFrame" }, C) end
C.__index = function(t, k)
	if k == "Position" then return t.p end
	if k == "X" then return t.p.X end
	if k == "Y" then return t.p.Y end
	if k == "Z" then return t.p.Z end
	if k == "LookVector" then return -t.z end
	if k == "RightVector" then return t.x end
	if k == "UpVector" then return t.y end
	if k == "Rotation" then return mkC(Vector3.zero, t.x, t.y, t.z) end
	return C[k]
end
local function rot(c, v) return c.x * v.X + c.y * v.Y + c.z * v.Z end
C.__mul = function(a, b)
	if getmetatable(b) == V then return a.p + rot(a, b) end
	return mkC(a.p + rot(a, b.p), rot(a, b.x), rot(a, b.y), rot(a, b.z))
end
C.__add = function(a, v) return mkC(a.p + v, a.x, a.y, a.z) end
C.__sub = function(a, v) return mkC(a.p - v, a.x, a.y, a.z) end
function C.Inverse(c)
	local nx = Vector3.new(c.x.X, c.y.X, c.z.X)
	local ny = Vector3.new(c.x.Y, c.y.Y, c.z.Y)
	local nz = Vector3.new(c.x.Z, c.y.Z, c.z.Z)
	local np = -(nx * c.p.X + ny * c.p.Y + nz * c.p.Z)
	return mkC(np, nx, ny, nz)
end
function C.ToObjectSpace(a, b) return a:Inverse() * b end
function C.ToWorldSpace(a, b) return a * b end
function C.PointToObjectSpace(a, v) return a:Inverse() * v end
function C.PointToWorldSpace(a, v) return a * v end
function C.VectorToWorldSpace(a, v) return rot(a, v) end
function C.VectorToObjectSpace(a, v) return Vector3.new(a.x:Dot(v), a.y:Dot(v), a.z:Dot(v)) end
function C.Lerp(a, b, t)
	local p = a.p:Lerp(b.p, t)
	local z = a.z:Lerp(b.z, t).Unit
	local y = a.y:Lerp(b.y, t)
	local x = y:Cross(z).Unit
	y = z:Cross(x).Unit
	return mkC(p, x, y, z)
end
CFrame = {}
CFrame.new = function(x, y, z)
	if type(x) == "table" then return mkC(x, Vector3.xAxis, Vector3.yAxis, Vector3.zAxis) end
	return mkC(Vector3.new(x or 0, y or 0, z or 0), Vector3.xAxis, Vector3.yAxis, Vector3.zAxis)
end
CFrame.identity = CFrame.new()
CFrame.fromMatrix = function(p, x, y, z) z = z or x:Cross(y).Unit return mkC(p, x, y, z) end
CFrame.lookAt = function(p, t, up)
	local f = (t - p).Unit
	local x = f:Cross(up or Vector3.yAxis).Unit
	local y = x:Cross(f)
	return mkC(p, x, y, -f)
end
CFrame.Angles = function(a, b, c)
	local function rx(t) return mkC(Vector3.zero, Vector3.new(1, 0, 0), Vector3.new(0, math.cos(t), math.sin(t)), Vector3.new(0, -math.sin(t), math.cos(t))) end
	local function ry(t) return mkC(Vector3.zero, Vector3.new(math.cos(t), 0, -math.sin(t)), Vector3.new(0, 1, 0), Vector3.new(math.sin(t), 0, math.cos(t))) end
	local function rz(t) return mkC(Vector3.zero, Vector3.new(math.cos(t), math.sin(t), 0), Vector3.new(-math.sin(t), math.cos(t), 0), Vector3.new(0, 0, 1)) end
	return rx(a) * ry(b) * rz(c)
end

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
ColorSequence = { new = function(...) return { __t = "ColorSequence", ... } end }
ColorSequenceKeypoint = { new = function(...) return { ... } end }
NumberSequence = { new = function(...) return { __t = "NumberSequence", ... } end }
NumberSequenceKeypoint = { new = function(t, v) return { Time = t, Value = v } end }
NumberRange = { new = function(...) return { ... } end }
UDim2 = {
	new = function(a, b, c, d) return { xs = a or 0, xo = b or 0, ys = c or 0, yo = d or 0, __t = "UDim2" } end,
	fromScale = function(a, b) return { xs = a or 0, xo = 0, ys = b or 0, yo = 0, __t = "UDim2" } end,
	fromOffset = function(a, b) return { xs = 0, xo = a or 0, ys = 0, yo = b or 0, __t = "UDim2" } end,
}
UDim = { new = function(a, b) return { Scale = a, Offset = b } end }
TweenInfo = { new = function(...) return { ... } end }
RaycastParams = { new = function() return {} end }
Random = { new = function(seed)
	local r = { s = (seed or 7) % 2147483648 }
	function r:NextNumber(a, b)
		self.s = (self.s * 1103515245 + 12345) % 2147483648
		local u = self.s / 2147483648
		if a then return a + u * (b - a) end
		return u
	end
	function r:NextInteger(a, b) return a + math.floor(self:NextNumber() * (b - a + 1)) end
	return r
end }
-- Enum items: cached tables (identity comparisons), .Name / .Value
local enumCache = {}
local RP = { Camera = 200, Input = 100, First = 0, Last = 2000, Character = 300 }
Enum = setmetatable({}, { __index = function(_, k)
	enumCache[k] = enumCache[k] or setmetatable({}, { __index = function(t, k2)
		local it = { Name = k2, Value = (k == "RenderPriority" and RP[k2]) or 0, EnumType = k, __t = "EnumItem" }
		setmetatable(it, { __tostring = function() return "Enum." .. k .. "." .. k2 end })
		rawset(t, k2, it)
		return it
	end })
	return enumCache[k]
end })

-- instances ----------------------------------------------------------------------
local ISA = {
	BasePart = { Part = true, WedgePart = true, MeshPart = true, CornerWedgePart = true },
	GuiObject = { Frame = true, TextLabel = true, ImageLabel = true, TextButton = true },
	LayerCollector = { ScreenGui = true },
	Light = { PointLight = true },
}
local SIGNALS = { Changed = true, AncestryChanged = true, DescendantAdded = true, ChildAdded = true, ChildRemoved = true,
	Died = true, CharacterAdded = true, PlayerAdded = true, PlayerRemoving = true, Touched = true, Completed = true, MouseButton1Click = true, Activated = true,
	OnClientEvent = true, PromptTriggered = true, InputBegan = true, InputChanged = true, InputEnded = true, TouchTap = true }
local Inst = {}
ALL_INST = {}
Inst.__index = function(t, k)
	local v = rawget(Inst, k)
	if v then return v end
	local props = rawget(t, "_p")
	if props[k] ~= nil then return props[k] end
	if k == "Parent" then return nil end
	if k == "Position" and props.CFrame then return props.CFrame.p end
	for _, c in ipairs(rawget(t, "_c")) do
		if c.Name == k then return c end
	end
	if SIGNALS[k] then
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
function Inst:FindFirstChild(n, rec)
	for _, c in ipairs(rawget(self, "_c")) do
		if c.Name == n then return c end
	end
	if rec then
		for _, c in ipairs(rawget(self, "_c")) do
			local r = c:FindFirstChild(n, true)
			if r then return r end
		end
	end
	return nil
end
function Inst:WaitForChild(n, timeout)
	local c = self:FindFirstChild(n)
	if c then return c end
	if timeout then return nil end
	error("WaitForChild infinite yield: " .. tostring(n) .. " in " .. tostring(self.Name))
end
function Inst:FindFirstChildOfClass(cn) for _, c in ipairs(rawget(self, "_c")) do if c.ClassName == cn then return c end end return nil end
function Inst:FindFirstChildWhichIsA(cn) for _, c in ipairs(rawget(self, "_c")) do if c:IsA(cn) then return c end end return nil end
function Inst:GetChildren() return table.clone(rawget(self, "_c")) end
function Inst:GetDescendants()
	local out = {}
	local function walk(o) for _, c in ipairs(rawget(o, "_c")) do table.insert(out, c) walk(c) end end
	walk(self)
	return out
end
function Inst:IsA(cn) return self.ClassName == cn or (ISA[cn] ~= nil and ISA[cn][self.ClassName] == true) or cn == "Instance" end
function Inst:IsDescendantOf(o)
	local p = self.Parent
	while p do if p == o then return true end p = p.Parent end
	return false
end
function Inst:Destroy()
	self.Parent = nil
	rawset(self, "_destroyed", true)
	for _, c in ipairs(table.clone(rawget(self, "_c"))) do c:Destroy() end
end
function Inst:ClearAllChildren() for _, c in ipairs(table.clone(rawget(self, "_c"))) do c:Destroy() end end
function Inst:Clone() local o = Instance.new(self.ClassName) for k, v in pairs(rawget(self, "_p")) do if k ~= "Parent" then rawget(o, "_p")[k] = v end end return o end
function Inst:SetAttribute(k, v) rawget(self, "_a")[k] = v end
function Inst:GetAttribute(k) return rawget(self, "_a")[k] end
function Inst:GetPropertyChangedSignal() return signal() end
function Inst:GetPivot()
	if self.ClassName == "Model" then
		local pp = self.PrimaryPart
		if pp then return pp.CFrame end
		return rawget(self, "_pivot") or CFrame.new()
	end
	return self.CFrame or CFrame.new()
end
function Inst:PivotTo(cf)
	if self.ClassName == "Model" then
		local cur = self:GetPivot()
		local delta = cf * cur:Inverse()
		for _, d in ipairs(self:GetDescendants()) do
			if d:IsA("BasePart") and d.CFrame then d.CFrame = delta * d.CFrame end
		end
		rawset(self, "_pivot", cf)
	else
		self.CFrame = cf
	end
end
function Inst:GetBoundingBox() return self:GetPivot(), Vector3.new(4, 4, 4) end
function Inst:GetExtentsSize() return Vector3.new(4, 4, 4) end
function Inst:ScaleTo() end
function Inst:GetScale() return 1 end
function Inst:Play() end
function Inst:Stop() end
function Inst:Emit() end
function Inst:UnequipTools() end
function Inst:EquipTool() end
function Inst:InvokeServer(...) return INVOKE(self.Name, ...) end
function Inst:FireServer() end
Instance = { new = function(cn)
	local o = setmetatable({ _p = { ClassName = cn, Name = cn }, _c = {}, _a = {}, __t = "Instance" }, Inst)
	if ISA.BasePart[cn] then
		rawget(o, "_p").CFrame = CFrame.new()
		rawget(o, "_p").Size = Vector3.new(4, 1, 2)
		rawget(o, "_p").Transparency = 0
	end
	table.insert(ALL_INST, o)
	return o
end }

-- services ----------------------------------------------------------------------
local function svc(cn) local s = Instance.new(cn) s.Name = cn return s end
local Players = svc("Players")
LOCAL_PLAYER = Instance.new("Player")
LOCAL_PLAYER.Name = "Tester"
LOCAL_PLAYER.UserId = 1
LOCAL_PLAYER.Parent = Players
Players.LocalPlayer = LOCAL_PLAYER
function Players:GetPlayers() return { LOCAL_PLAYER } end
local PlayerGui = Instance.new("PlayerGui")
PlayerGui.Name = "PlayerGui"
PlayerGui.Parent = LOCAL_PLAYER
local Backpack = Instance.new("Backpack")
Backpack.Parent = LOCAL_PLAYER

RENDER_BINDS = {}
local RunService = svc("RunService")
RunService.RenderStepped = signal()
RunService.Heartbeat = signal()
RunService.Stepped = signal()
RunService.PreSimulation = signal()
function RunService:BindToRenderStep(name, prio, fn) RENDER_BINDS[name] = { prio = prio, fn = fn } end
function RunService:UnbindFromRenderStep(name) RENDER_BINDS[name] = nil end
function RunService:IsStudio() return false end
function RunService:IsClient() return true end

local UIS = svc("UserInputService")
UIS.MouseBehavior = Enum.MouseBehavior.Default
UIS.MouseIconEnabled = true
UIS.MouseEnabled = true
UIS.TouchEnabled = false
UIS.KeyboardEnabled = true
UIS.GamepadEnabled = false
function UIS:IsKeyDown() return false end
function UIS:IsMouseButtonPressed() return false end
function UIS:GetLastInputType() return Enum.UserInputType.MouseMovement end
function UIS:GetFocusedTextBox() return nil end

local PPS = svc("ProximityPromptService")
PPS.Enabled = true
local TweenService = svc("TweenService")
function TweenService:Create(inst, info, goal)
	return { Play = function()
		-- apply instantly (tests don't depend on tween timing)
		for k, v in pairs(goal) do inst[k] = v end
	end, Cancel = function() end, Completed = signal() }
end
local CAS = svc("ContextActionService")
CAS_BINDS = {}
function CAS:BindActionAtPriority(name, fn) CAS_BINDS[name] = fn end
function CAS:BindAction(name, fn) CAS_BINDS[name] = fn end
function CAS:UnbindAction(name) CAS_BINDS[name] = nil end
local Lighting = svc("Lighting")
local Debris = svc("Debris")
function Debris:AddItem() end
local ReplicatedStorage = svc("ReplicatedStorage")
local Shared = Instance.new("Folder")
Shared.Name = "Shared"
Shared.Parent = ReplicatedStorage
local StarterPlayer = svc("StarterPlayer")
StarterPlayer.CharacterWalkSpeed = 16
StarterPlayer.CharacterJumpPower = 50
StarterPlayer.CharacterJumpHeight = 7.2
local services = { Players = Players, RunService = RunService, UserInputService = UIS, ProximityPromptService = PPS,
	TweenService = TweenService, ContextActionService = CAS, Lighting = Lighting, Debris = Debris,
	ReplicatedStorage = ReplicatedStorage, StarterPlayer = StarterPlayer, SoundService = svc("SoundService"),
	CollectionService = svc("CollectionService") }
game = { PlaceId = 1 }
function game:GetService(n) return assert(services[n], "service " .. n) end
SERVICES = services

workspace = Instance.new("Workspace")
workspace.Name = "Workspace"
local cam = Instance.new("Camera")
cam.CFrame = CFrame.new(0, 10, 10)
cam.FieldOfView = 70
cam.CameraType = Enum.CameraType.Custom
cam.ViewportSize = Vector2.new(1280, 720)
function cam:ViewportPointToRay(x, y)
	-- centre ray only (shots go through the screen centre)
	return { Origin = self.CFrame.Position, Direction = self.CFrame.LookVector }
end
cam.Parent = workspace
workspace.CurrentCamera = cam
RAYCAST = function() return nil end
function workspace:Raycast(o, d, p) return RAYCAST(o, d, p) end
function workspace:GetServerTimeNow() return FAKE_T end
function workspace:BulkMoveTo(parts, cfs) for i, p in ipairs(parts) do p.CFrame = cfs[i] end end

-- frame driver: one rendered frame of dt seconds (render steps by priority, then RenderStepped, Heartbeat, tasks)
function FRAME(dt)
	dt = dt or 1 / 60
	FAKE_T += dt
	runDue()
	local list = {}
	for name, b in pairs(RENDER_BINDS) do table.insert(list, { name = name, prio = b.prio, fn = b.fn }) end
	table.sort(list, function(a, b) return a.prio < b.prio end)
	for _, b in ipairs(list) do
		if RENDER_BINDS[b.name] and RENDER_BINDS[b.name].fn == b.fn then b.fn(dt) end
	end
	RunService.RenderStepped:Fire(dt)
	if ANIMATOR then ANIMATOR(dt) end -- (tests/gundrop: fake Animator, then the joints are solved)
	RunService.PreSimulation:Fire(dt)
	if PHYSICS then PHYSICS(dt) end
	RunService.Heartbeat:Fire(dt)
	runDue()
end
function RUN(seconds, dt)
	dt = dt or 1 / 60
	local n = math.max(1, math.floor(seconds / dt + 0.5))
	for _ = 1, n do FRAME(dt) end
end

-- module loader --------------------------------------------------------------
local cache = {}
function MODULE(parent, name, path)
	local m = Instance.new("ModuleScript")
	m.Name = name
	rawset(m, "_path", path)
	m.Parent = parent
	return m
end
function STUB(parent, name, value)
	local m = Instance.new("ModuleScript")
	m.Name = name
	rawset(m, "_stub", value)
	m.Parent = parent
	return m
end
require = function(m)
	assert(m ~= nil, "require(nil)")
	if cache[m] ~= nil then return cache[m] end
	if rawget(m, "_stub") then cache[m] = rawget(m, "_stub") return cache[m] end
	local src = assert(SOURCES[rawget(m, "_path")], "no source " .. tostring(rawget(m, "_path")))
	local f, err = loadstring(src, "=" .. rawget(m, "_path"))
	assert(f, err)
	setfenv(f, setmetatable({ script = m }, { __index = getfenv(1) }))
	local r = f()
	cache[m] = r
	return r
end
SHARED = Shared
