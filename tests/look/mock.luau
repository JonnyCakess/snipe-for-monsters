-- tiny engine mock: instances with signals, only what Grade / LookTune / Atmosphere touch
local T0 = 0
os = setmetatable({ clock = function() return T0 end }, { __index = os })
function ADVANCE(dt) T0 += dt end
local realType = type
typeof = function(v) local t = realType(v) if t == "table" and rawget(v, "__t") then return v.__t end return t end
local function signal()
	local fns = {}
	return { __t = "RBXScriptSignal", Connect = function(_, f) table.insert(fns, f) return { Disconnect = function() local i = table.find(fns, f) if i then table.remove(fns, i) end end } end,
		Fire = function(_, ...) for _, f in ipairs(table.clone(fns)) do f(...) end end, Count = function() return #fns end }
end
SIGNAL = signal
Color3 = {}
local CM = {}
CM.__index = CM
function CM.ToHSV(c)
	local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	local d, h = mx - mn, 0
	if d > 0 then h = if mx == c.R then ((c.G - c.B) / d) % 6 elseif mx == c.G then (c.B - c.R) / d + 2 else (c.R - c.G) / d + 4 end
	return h / 6, if mx > 0 then d / mx else 0, mx
end
function CM.Lerp(a, b, t) return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end
function Color3.new(r, g, b) return setmetatable({ __t = "Color3", R = r or 0, G = g or 0, B = b or 0 }, CM) end
function Color3.fromHSV(h, s, v)
	local function f(n) local k = (n + h * 6) % 6 return v - v * s * math.max(0, math.min(k, 4 - k, 1)) end
	return Color3.new(f(5), f(3), f(1))
end
function Color3.fromRGB(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end
function Color3.fromHex(h) return Color3.new(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255) end
Vector2 = { new = function(x, y) return { __t = "Vector2", X = x, Y = y } end }
Vector3 = { new = function(x, y, z) return { __t = "Vector3", X = x, Y = y, Z = z } end }
UDim2 = { new = function(a, b, c, d) return { a or 0, b or 0, c or 0, d or 0 } end, fromOffset = function(x, y) return { 0, x, 0, y } end, fromScale = function(x, y) return { x, 0, y, 0 } end }
CFrame = { new = function(x, y, z) return { Position = Vector3.new(x, y, z) } end }
Enum = setmetatable({}, { __index = function(t, k) local e = setmetatable({}, { __index = function(s, n) local v = k .. "." .. n rawset(s, n, v) return v end }) rawset(t, k, e) return e end })
local EV = { Heartbeat = 1, ChildAdded = 1, DescendantAdded = 1, InputBegan = 1, InputChanged = 1, InputEnded = 1, Activated = 1 }
local M = {}
WRITES = {}
function NEW(class, name)
	local p = { ClassName = class, Name = name or class, AbsolutePosition = Vector2.new(0, 0), AbsoluteSize = Vector2.new(200, 14) }
	local o = { __t = "Instance", _p = p, _c = {}, _e = {}, _a = {} }
	return setmetatable(o, { __index = function(_, k)
		if M[k] then return M[k] end
		if EV[k] then o._e[k] = o._e[k] or signal() return o._e[k] end
		if p[k] ~= nil then return p[k] end
		for _, c in ipairs(o._c) do if c.Name == k then return c end end
		return nil
	end, __newindex = function(_, k, v)
		if LOCKED[k] and class == "Lighting" then error(k .. " can not be written by scripts") end
		if k == "Parent" then
			local old = p.Parent
			if old then table.remove(old._c, table.find(old._c, o)) end
			p.Parent = v
			if v then table.insert(v._c, o) v.ChildAdded:Fire(o) end
			return
		end
		WRITES[k] = (WRITES[k] or 0) + 1
		p[k] = v
	end })
end
LOCKED = { LightingStyle = true, PrioritizeLightingQuality = true, Technology = true }
function M.IsA(s, c) return s.ClassName == c or (c == "PostEffect" and s.ClassName:find("Effect") ~= nil) end
function M.GetChildren(s) return table.clone(s._c) end
function M.GetDescendants(s) local r = {} local function w(x) for _, c in ipairs(x._c) do table.insert(r, c) w(c) end end w(s) return r end
function M.FindFirstChild(s, n) for _, c in ipairs(s._c) do if c.Name == n then return c end end return nil end
M.WaitForChild = M.FindFirstChild
function M.FindFirstChildOfClass(s, n) for _, c in ipairs(s._c) do if c.ClassName == n then return c end end return nil end
function M.Destroy(s) s.Parent = nil end
function M.SetAttribute(s, k, v) s._a[k] = v s:GetAttributeChangedSignal(k):Fire() end
function M.GetAttribute(s, k) return s._a[k] end
function M.GetAttributeChangedSignal(s, k) s._e["@" .. k] = s._e["@" .. k] or signal() return s._e["@" .. k] end
Instance = { new = function(c) return NEW(c) end }
task = { defer = function(f, ...) f(...) end, spawn = function(f) end, wait = function() end }
warn = function(...) print("WARN", ...) WARNED = true end
Lighting = NEW("Lighting")
Lighting._p.LightingStyle = "Realistic" Lighting._p.PrioritizeLightingQuality = true
M.GetSunDirection = function() return Vector3.new(0, 1, 0) end
workspace = NEW("Workspace") workspace._p.CurrentCamera = { CFrame = CFrame.new(0, 10, 50) }
do local t = NEW("Terrain") t.Parent = workspace end
SVC = { Lighting = Lighting, RunService = NEW("RunService"), Players = NEW("Players"), UserInputService = NEW("UserInputService"), ReplicatedStorage = NEW("ReplicatedStorage") }
LP = NEW("Player") LP.Parent = SVC.Players SVC.Players._p.LocalPlayer = LP
do local g = NEW("PlayerGui") g.Parent = LP local s = NEW("Folder", "Shared") s.Parent = SVC.ReplicatedStorage end
game = { GetService = function(_, n) return SVC[n] or error("service " .. n) end }
Client = NEW("Folder", "Client")
local LOADERS, LOADED = {}, {}
function MODULE(parent, name, f) local m = NEW("ModuleScript", name) m.Parent = parent LOADERS[m] = f return m end
function require(m) if LOADED[m] == nil then LOADED[m] = LOADERS[m](m) end return LOADED[m] end
