-- GUI renderer mock (loaded after ../mock.luau, which provides Vector3 / CFrame / Color3 / Random).
-- Replaces the world-renderer Instance with a full GUI Instance tree (parent/children, methods, signals,
-- class defaults) plus Roblox datatypes used by the client UI code. Layout + drawing happen in gui_render.py;
-- this side only builds the tree and dumps it (gui_dump at the end of the bundle).

-------------------------------------------------------------------- datatypes
local V2 = {}
V2.__index = function(t, k)
	if k == "Magnitude" then return math.sqrt(t.X * t.X + t.Y * t.Y) end
	return V2[k]
end
V2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
V2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
V2.__mul = function(a, b)
	if type(a) == "number" then a, b = b, a end
	if type(b) == "number" then return Vector2.new(a.X * b, a.Y * b) end
	return Vector2.new(a.X * b.X, a.Y * b.Y)
end
V2.__div = function(a, b) return Vector2.new(a.X / b, a.Y / b) end
V2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
function V2.Lerp(a, b, t) return Vector2.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t) end
Vector2 = { new = function(x, y) return setmetatable({ X = x or 0, Y = y or 0, __t = "Vector2" }, V2) end }
Vector2.zero = Vector2.new(0, 0)
Vector2.one = Vector2.new(1, 1)

local UD = {}
UD.__index = UD
UD.__add = function(a, b) return UDim.new(a.Scale + b.Scale, a.Offset + b.Offset) end
UDim = { new = function(s, o) return setmetatable({ Scale = s or 0, Offset = o or 0, __t = "UDim" }, UD) end }

local U2 = {}
U2.__index = function(t, k)
	if k == "X" then return UDim.new(t.xs, t.xo) end
	if k == "Y" then return UDim.new(t.ys, t.yo) end
	if k == "Width" then return UDim.new(t.xs, t.xo) end
	if k == "Height" then return UDim.new(t.ys, t.yo) end
	return U2[k]
end
U2.__add = function(a, b) return UDim2.new(a.xs + b.xs, a.xo + b.xo, a.ys + b.ys, a.yo + b.yo) end
U2.__sub = function(a, b) return UDim2.new(a.xs - b.xs, a.xo - b.xo, a.ys - b.ys, a.yo - b.yo) end
U2.__eq = function(a, b) return a.xs == b.xs and a.xo == b.xo and a.ys == b.ys and a.yo == b.yo end
function U2.Lerp(a, b, t)
	return UDim2.new(a.xs + (b.xs - a.xs) * t, a.xo + (b.xo - a.xo) * t, a.ys + (b.ys - a.ys) * t, a.yo + (b.yo - a.yo) * t)
end
UDim2 = {
	new = function(a, b, c, d)
		if type(a) == "table" and a.__t == "UDim" then
			return setmetatable({ xs = a.Scale, xo = a.Offset, ys = b.Scale, yo = b.Offset, __t = "UDim2" }, U2)
		end
		return setmetatable({ xs = a or 0, xo = b or 0, ys = c or 0, yo = d or 0, __t = "UDim2" }, U2)
	end,
}
UDim2.fromScale = function(a, b) return UDim2.new(a, 0, b, 0) end
UDim2.fromOffset = function(a, b) return UDim2.new(0, a, 0, b) end

do
	local Col = getmetatable(Color3.new(0, 0, 0))
	Col.ToHex = function(c)
		return string.format("%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end
	Col.__eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end
end

ColorSequenceKeypoint = { new = function(t, c) return { Time = t, Value = c, __t = "ColorSequenceKeypoint" } end }
ColorSequence = {
	new = function(a, b)
		local kps
		if type(a) == "table" and a.__t == "Color3" then
			kps = { ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(1, b or a) }
		else
			kps = a
			assert(#kps >= 2 and #kps <= 20, "ColorSequence needs 2..20 keypoints, got " .. #kps)
			assert(kps[1].Time == 0 and kps[#kps].Time == 1, "ColorSequence must start at 0 and end at 1")
			for i = 2, #kps do assert(kps[i].Time >= kps[i - 1].Time, "ColorSequence keypoints out of order") end
		end
		return { Keypoints = kps, __t = "ColorSequence" }
	end,
}
NumberSequenceKeypoint = { new = function(t, v, e) return { Time = t, Value = v, Envelope = e or 0, __t = "NumberSequenceKeypoint" } end }
NumberSequence = {
	new = function(a, b)
		local kps
		if type(a) == "number" then
			kps = { NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b or a) }
		else
			kps = a
			assert(#kps >= 2 and #kps <= 20, "NumberSequence needs 2..20 keypoints, got " .. #kps)
			assert(kps[1].Time == 0 and kps[#kps].Time == 1, "NumberSequence must start at 0 and end at 1")
			for i = 2, #kps do assert(kps[i].Time >= kps[i - 1].Time, "NumberSequence keypoints out of order") end
		end
		return { Keypoints = kps, __t = "NumberSequence" }
	end,
}
NumberRange = { new = function(a, b) return { Min = a, Max = b or a, __t = "NumberRange" } end }
Rect = { new = function(a, b, c, d) return { Min = Vector2.new(a, b), Max = Vector2.new(c, d), Width = c - a, Height = d - b, __t = "Rect" } end }
TweenInfo = {
	new = function(t, style, dir, rep, rev, delay)
		return { Time = t or 1, EasingStyle = style, EasingDirection = dir, RepeatCount = rep or 0, Reverses = rev or false, DelayTime = delay or 0, __t = "TweenInfo" }
	end,
}

-- Enum: Enum.X.Y -> userdata-like table with Name / EnumType, compares by identity (cached)
local enumCache = {}
Enum = setmetatable({}, {
	__index = function(_, et)
		local t = enumCache[et]
		if not t then
			t = setmetatable({}, {
				__index = function(tt, name)
					local v = setmetatable({ Name = name, EnumType = et, __t = "EnumItem", Value = 0 }, {
						__tostring = function() return "Enum." .. et .. "." .. name end,
					})
					rawset(tt, name, v)
					return v
				end,
			})
			enumCache[et] = t
		end
		return t
	end,
})

do -- CFrame.Inverse for the monster builder
	local CF = getmetatable(CFrame.new())
	CF.Inverse = CF.Inverse or function(c)
		local x, y, z = Vector3.new(c.x.X, c.y.X, c.z.X), Vector3.new(c.x.Y, c.y.Y, c.z.Y), Vector3.new(c.x.Z, c.y.Z, c.z.Z)
		local p = c.p
		return CFrame.fromMatrix(-(x * p.X + y * p.Y + z * p.Z), x, y, z)
	end
end

-------------------------------------------------------------------- signals
local function newSignal()
	local s = { _fns = {} }
	function s:Connect(fn)
		table.insert(self._fns, fn)
		local c = { Connected = true }
		function c:Disconnect()
			if not self.Connected then return end
			self.Connected = false
			local i = table.find(s._fns, fn)
			if i then table.remove(s._fns, i) end
		end
		return c
	end
	function s:Once(fn) return self:Connect(fn) end
	function s:Wait() return nil end
	function s:Fire(...) for _, f in ipairs(table.clone(self._fns)) do f(...) end end
	return s
end

-------------------------------------------------------------------- instances
local SUPER = {
	Frame = "GuiObject", TextLabel = "GuiObject", TextButton = "GuiButton", ImageLabel = "GuiObject", ImageButton = "GuiButton",
	TextBox = "GuiObject", ScrollingFrame = "GuiObject", ViewportFrame = "GuiObject", CanvasGroup = "GuiObject",
	GuiButton = "GuiObject", GuiObject = "GuiBase2d", ScreenGui = "LayerCollector", LayerCollector = "GuiBase2d", GuiBase2d = "Instance",
	UICorner = "UIComponent", UIStroke = "UIComponent", UIGradient = "UIComponent", UIListLayout = "UIGridStyleLayout",
	UIGridLayout = "UIGridStyleLayout", UIGridStyleLayout = "UILayout", UILayout = "UIComponent", UIPadding = "UIComponent",
	UIScale = "UIComponent", UIAspectRatioConstraint = "UIConstraint", UITextSizeConstraint = "UIConstraint", UISizeConstraint = "UIConstraint",
	UIConstraint = "UIComponent", UIComponent = "Instance", Folder = "Instance", ModuleScript = "LuaSourceContainer",
	LuaSourceContainer = "Instance", WorldModel = "Model", Model = "PVInstance", PVInstance = "Instance", Camera = "Instance",
	Part = "BasePart", WedgePart = "BasePart", MeshPart = "BasePart", BasePart = "PVInstance", -- v15: 3D items in ViewportFrames
	BindableEvent = "Instance", Sound = "Instance", UIFlexItem = "UIComponent", UIShadow = "UIComponent",
}

local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local GUI_BASE = {
	Visible = true, ZIndex = 1, LayoutOrder = 0, Rotation = 0, ClipsDescendants = false, BackgroundTransparency = 0,
	BorderSizePixel = 1, Active = false, Selectable = false,
}
local DEFAULTS = {
	Frame = { BackgroundColor3 = C(163, 162, 165), Size = { 0, 100, 0, 100 } },
	TextLabel = { BackgroundColor3 = C(255, 255, 255), Size = { 0, 200, 0, 50 }, Text = "Label", TextColor3 = C(0, 0, 0), TextSize = 14,
		TextScaled = false, TextWrapped = false, TextTransparency = 0, RichText = false, TextStrokeTransparency = 1 },
	TextButton = { BackgroundColor3 = C(255, 255, 255), Size = { 0, 200, 0, 50 }, Text = "Button", TextColor3 = C(0, 0, 0), TextSize = 14,
		TextScaled = false, TextWrapped = false, TextTransparency = 0, RichText = false, AutoButtonColor = true, TextStrokeTransparency = 1 },
	TextBox = { BackgroundColor3 = C(255, 255, 255), Size = { 0, 200, 0, 50 }, Text = "TextBox", TextColor3 = C(0, 0, 0), TextSize = 14,
		TextScaled = false, TextWrapped = false, TextTransparency = 0, RichText = false, PlaceholderText = "", TextStrokeTransparency = 1 },
	ImageLabel = { BackgroundColor3 = C(255, 255, 255), Size = { 0, 100, 0, 100 }, Image = "", ImageTransparency = 0, ImageColor3 = C(255, 255, 255) },
	ImageButton = { BackgroundColor3 = C(255, 255, 255), Size = { 0, 100, 0, 100 }, Image = "", ImageTransparency = 0, ImageColor3 = C(255, 255, 255) },
	ScrollingFrame = { BackgroundColor3 = C(255, 255, 255), Size = { 0, 100, 0, 100 }, ClipsDescendants = true, ScrollBarThickness = 12,
		CanvasSize = { 0, 0, 2, 0 }, ScrollBarImageTransparency = 0 },
	ViewportFrame = { BackgroundColor3 = C(163, 162, 165), Size = { 0, 100, 0, 100 } },
	CanvasGroup = { BackgroundColor3 = C(163, 162, 165), Size = { 0, 100, 0, 100 }, GroupTransparency = 0 },
	UIStroke = { Thickness = 1, Transparency = 0, Enabled = true, ZIndex = 1 },
	UIShadow = { Transparency = 0, Enabled = true, ZIndex = 0 },
	UICorner = {},
	UIGradient = { Rotation = 0, Enabled = true },
	UIListLayout = {}, UIGridLayout = {}, UIPadding = {}, UIScale = { Scale = 1 },
	UITextSizeConstraint = { MaxTextSize = 100, MinTextSize = 1 }, UIAspectRatioConstraint = { AspectRatio = 1 },
}
local function defaultsFor(cn)
	local p = {}
	if SUPER[cn] == "GuiObject" or SUPER[cn] == "GuiButton" then
		for k, v in pairs(GUI_BASE) do p[k] = v end
		p.Position = UDim2.new(0, 0, 0, 0)
		p.AnchorPoint = Vector2.new(0, 0)
		p.AutomaticSize = Enum.AutomaticSize.None
		p.BorderColor3 = C(27, 42, 53)
	end
	for k, v in pairs(DEFAULTS[cn] or {}) do
		if k == "Size" or k == "CanvasSize" then p[k] = UDim2.new(v[1], v[2], v[3], v[4]) else p[k] = v end
	end
	if cn == "UIStroke" then p.Color = C(0, 0, 0); p.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual; p.LineJoinMode = Enum.LineJoinMode.Round end
	if cn == "UIStroke" then -- v19: released Dec 2025
		p.BorderStrokePosition = Enum.BorderStrokePosition.Outer; p.StrokeSizingMode = Enum.StrokeSizingMode.FixedSize
		p.BorderOffset = UDim.new(0, 0)
	end
	if cn == "UIShadow" then -- v19: released June 2026
		p.Color = C(0, 0, 0); p.BlurRadius = UDim.new(0, 0); p.Offset = UDim2.new(); p.Spread = UDim2.new()
	end
	if cn == "UICorner" then p.CornerRadius = UDim.new(0, 8) end
	if cn == "UIGradient" then
		p.Color = ColorSequence.new(C(255, 255, 255), C(255, 255, 255))
		p.Transparency = NumberSequence.new(0)
		p.Offset = Vector2.new(0, 0)
	end
	if cn == "UIListLayout" then
		p.FillDirection = Enum.FillDirection.Vertical; p.HorizontalAlignment = Enum.HorizontalAlignment.Left
		p.VerticalAlignment = Enum.VerticalAlignment.Top; p.Padding = UDim.new(0, 0); p.SortOrder = Enum.SortOrder.LayoutOrder
		p.Wraps = false
	end
	if cn == "UIGridLayout" then
		p.CellSize = UDim2.new(0, 100, 0, 100); p.CellPadding = UDim2.new(0, 5, 0, 5); p.FillDirection = Enum.FillDirection.Horizontal
		p.HorizontalAlignment = Enum.HorizontalAlignment.Left; p.VerticalAlignment = Enum.VerticalAlignment.Top
		p.SortOrder = Enum.SortOrder.LayoutOrder; p.FillDirectionMaxCells = 0; p.StartCorner = Enum.StartCorner.TopLeft
	end
	if cn == "UIPadding" then
		p.PaddingTop = UDim.new(0, 0); p.PaddingBottom = UDim.new(0, 0); p.PaddingLeft = UDim.new(0, 0); p.PaddingRight = UDim.new(0, 0)
	end
	if cn == "UIAspectRatioConstraint" then p.AspectType = Enum.AspectType.FitWithinMaxSize; p.DominantAxis = Enum.DominantAxis.Width end
	if cn == "TextLabel" or cn == "TextButton" or cn == "TextBox" then
		p.Font = Enum.Font.Legacy; p.TextXAlignment = Enum.TextXAlignment.Center; p.TextYAlignment = Enum.TextYAlignment.Center
	end
	if cn == "ScrollingFrame" then
		p.CanvasPosition = Vector2.new(0, 0); p.AutomaticCanvasSize = Enum.AutomaticSize.None
		p.ScrollBarImageColor3 = C(0, 0, 0); p.ScrollingDirection = Enum.ScrollingDirection.XY
		p.VerticalScrollBarInset = Enum.ScrollBarInset.None
	end
	return p
end

GUI_ALL = {} -- every instance, creation order
local Inst = {}
local METHODS = {}

local function isA(cn, want)
	local c = cn
	while c do
		if c == want then return true end
		c = SUPER[c]
	end
	return want == "Instance"
end

function METHODS.IsA(self, c) return isA(rawget(self, "ClassName"), c) end
function METHODS.GetChildren(self)
	local out = {}
	for _, ch in ipairs(rawget(self, "_children")) do table.insert(out, ch) end
	return out
end
function METHODS.GetDescendants(self)
	local out = {}
	local function rec(o)
		for _, ch in ipairs(rawget(o, "_children")) do table.insert(out, ch); rec(ch) end
	end
	rec(self)
	return out
end
function METHODS.FindFirstChild(self, name, recursive)
	for _, ch in ipairs(rawget(self, "_children")) do
		if rawget(ch, "_props").Name == name then return ch end
	end
	if recursive then
		for _, ch in ipairs(rawget(self, "_children")) do
			local f = METHODS.FindFirstChild(ch, name, true)
			if f then return f end
		end
	end
	return nil
end
function METHODS.WaitForChild(self, name) return METHODS.FindFirstChild(self, name) end
function METHODS.FindFirstChildOfClass(self, cn)
	for _, ch in ipairs(rawget(self, "_children")) do if rawget(ch, "ClassName") == cn then return ch end end
	return nil
end
function METHODS.FindFirstChildWhichIsA(self, cn)
	for _, ch in ipairs(rawget(self, "_children")) do if isA(rawget(ch, "ClassName"), cn) then return ch end end
	return nil
end
function METHODS.FindFirstAncestor(self, name)
	local p = rawget(self, "_parent")
	while p do
		if rawget(p, "_props").Name == name then return p end
		p = rawget(p, "_parent")
	end
	return nil
end
function METHODS.IsDescendantOf(self, other)
	local p = rawget(self, "_parent")
	while p do
		if p == other then return true end
		p = rawget(p, "_parent")
	end
	return false
end
function METHODS.Destroy(self)
	local sig = rawget(self, "_signals").Destroying
	if sig then sig:Fire() end
	self.Parent = nil
	rawset(self, "_destroyed", true)
	for _, ch in ipairs(METHODS.GetChildren(self)) do METHODS.Destroy(ch) end
end
function METHODS.ClearAllChildren(self)
	for _, ch in ipairs(METHODS.GetChildren(self)) do METHODS.Destroy(ch) end
end
function METHODS.GetPropertyChangedSignal(self, prop)
	local key = "Changed:" .. prop
	local sigs = rawget(self, "_signals")
	if not sigs[key] then sigs[key] = newSignal() end
	return sigs[key]
end
function METHODS.SetAttribute(self, k, v) rawget(self, "_attrs")[k] = v end
function METHODS.GetAttribute(self, k) return rawget(self, "_attrs")[k] end
function METHODS.CaptureFocus() end
function METHODS.ReleaseFocus() end
function METHODS.IsFocused() return false end
function METHODS.TweenSize() end
function METHODS.TweenPosition() end
function METHODS.GetFullName(self) return tostring(rawget(self, "_props").Name) end
function METHODS.Clone(self)
	local o = Instance.new(rawget(self, "ClassName"))
	for k, v in pairs(rawget(self, "_props")) do if k ~= "Parent" then rawget(o, "_props")[k] = v end end
	for k, v in pairs(rawget(self, "_attrs")) do rawget(o, "_attrs")[k] = v end
	for _, ch in ipairs(rawget(self, "_children")) do
		local cc = METHODS.Clone(ch)
		cc.Parent = o
	end
	return o
end
function METHODS.PivotTo() end
function METHODS.GetScale(self) return rawget(self, "_scale") or 1 end
function METHODS.ScaleTo(self, s) -- about the origin (= the pivot of every model here)
	local k = s / METHODS.GetScale(self)
	rawset(self, "_scale", s)
	for _, p in ipairs(METHODS.GetDescendants(self)) do
		if p:IsA("BasePart") and p.CFrame then
			p.Size *= k
			local c = p.CFrame
			p.CFrame = CFrame.fromMatrix(c.p * k, c.x, c.y, c.z)
		end
	end
end
function METHODS.GetPivot() return CFrame.new() end
function METHODS.GetBoundingBox(self)
	local lo, hi
	for _, p in ipairs(METHODS.GetDescendants(self)) do
		if p:IsA("BasePart") and p.CFrame and p.Size then
			local cf, s = p.CFrame, p.Size
			local function e(a) return math.abs(cf.x[a]) * s.X / 2 + math.abs(cf.y[a]) * s.Y / 2 + math.abs(cf.z[a]) * s.Z / 2 end
			local h = Vector3.new(e("X"), e("Y"), e("Z"))
			local a, b = cf.p - h, cf.p + h
			lo = if lo then Vector3.new(math.min(lo.X, a.X), math.min(lo.Y, a.Y), math.min(lo.Z, a.Z)) else a
			hi = if hi then Vector3.new(math.max(hi.X, b.X), math.max(hi.Y, b.Y), math.max(hi.Z, b.Z)) else b
		end
	end
	if not lo then return CFrame.new(), Vector3.new(4, 4, 4) end
	return CFrame.new((lo + hi) / 2), hi - lo
end

local SIGNAL_NAMES = {
	Activated = true, MouseEnter = true, MouseLeave = true, MouseButton1Down = true, MouseButton1Up = true, MouseButton1Click = true,
	InputBegan = true, InputEnded = true, InputChanged = true, FocusLost = true, Focused = true, Destroying = true, Changed = true,
	ChildAdded = true, ChildRemoved = true, AncestryChanged = true, Event = true, TouchTap = true, SelectionGained = true, SelectionLost = true,
}

Inst.__index = function(t, k)
	local m = METHODS[k]
	if m then return m end
	if k == "Parent" then return rawget(t, "_parent") end
	if SIGNAL_NAMES[k] then
		local sigs = rawget(t, "_signals")
		if not sigs[k] then sigs[k] = newSignal() end
		return sigs[k]
	end
	if k == "AbsoluteSize" or k == "AbsolutePosition" or k == "TextBounds" or k == "AbsoluteCanvasSize" or k == "AbsoluteWindowSize" then
		return rawget(t, "_abs") and rawget(t, "_abs")[k] or Vector2.new(0, 0) -- _abs: a test's own layout
	end
	local v = rawget(t, "_props")[k]
	if v ~= nil then return v end
	if k == "Position" and rawget(t, "_props").CFrame then return rawget(t, "_props").CFrame.p end
	-- child lookup by name (script.Parent.Foo)
	local ch = METHODS.FindFirstChild(t, k)
	if ch then return ch end
	return nil
end
Inst.__newindex = function(t, k, v)
	if k == "Parent" then
		local old = rawget(t, "_parent")
		if old then
			local kids = rawget(old, "_children")
			for i, ch in ipairs(kids) do if ch == t then table.remove(kids, i) break end end
		end
		rawset(t, "_parent", v)
		if v then table.insert(rawget(v, "_children"), t) end
		return
	end
	if k == "Size" and isA(rawget(t, "ClassName"), "BasePart") then
		assert(type(v) == "table" and v.__t == "Vector3" and v.X > 0 and v.Y > 0 and v.Z > 0, "bad part size")
	elseif k == "Size" and rawget(t, "ClassName") == "ParticleEmitter" then
		rawget(t, "_props").Size = v
		return
	elseif k == "Position" and type(v) == "table" and v.__t == "Vector3" and not isA(rawget(t, "ClassName"), "GuiObject") then
		rawget(t, "_props").Position = v -- Attachment (gun models in the shop)
		return
	elseif k == "Size" or k == "Position" or k == "CanvasSize" or k == "CellSize" or k == "CellPadding" then
		assert(type(v) == "table" and v.__t == "UDim2", "bad UDim2 for " .. k .. " on " .. rawget(t, "ClassName"))
	end
	if k == "CornerRadius" or k == "Padding" or string.sub(k, 1, 7) == "Padding" then
		assert(type(v) == "table" and v.__t == "UDim", "bad UDim for " .. k)
	end
	if (k == "BackgroundColor3" or k == "TextColor3" or k == "Color" and rawget(t, "ClassName") == "UIStroke") then
		assert(type(v) == "table" and v.__t == "Color3", "bad Color3 for " .. k)
	end
	if k == "Color" and rawget(t, "ClassName") == "UIGradient" then
		assert(type(v) == "table" and v.__t == "ColorSequence", "UIGradient.Color must be a ColorSequence")
	end
	if k == "Transparency" and rawget(t, "ClassName") == "UIGradient" then
		assert(type(v) == "table" and v.__t == "NumberSequence", "UIGradient.Transparency must be a NumberSequence")
	end
	if k == "CFrame" then assert(type(v) == "table" and v.__t == "CFrame" and v.p.X == v.p.X, "bad CFrame on " .. rawget(t, "ClassName")) end
	if (k == "ZIndex" or k == "LayoutOrder") then
		assert(type(v) == "number", "bad number for " .. k)
	end
	rawget(t, "_props")[k] = v
	local sig = rawget(t, "_signals")["Changed:" .. k]
	if sig then sig:Fire() end
end
Inst.__tostring = function(t) return tostring(rawget(t, "_props").Name) end

local nextId = 0
Instance = {
	new = function(cn, parent)
		nextId += 1
		local props = defaultsFor(cn)
		props.Name = cn
		local o = setmetatable({ ClassName = cn, _props = props, _children = {}, _signals = {}, _attrs = {}, _id = nextId, __t = "Instance" }, Inst)
		table.insert(GUI_ALL, o)
		if parent then o.Parent = parent end
		return o
	end,
}

local realtypeof = typeof
typeof = function(v)
	if type(v) == "table" then
		local t = rawget(v, "__t")
		if t then return t end
	end
	return realtypeof(v)
end

-------------------------------------------------------------------- services / globals
local TweenService = {}
TWEEN_LOG = {}
function TweenService:Create(obj, info, props)
	local tw = { Completed = newSignal(), PlaybackState = Enum.PlaybackState.Begin }
	function tw:Play()
		-- looping tweens keep their start state in a still frame; one-shot tweens snap to the end state
		if info and (info.RepeatCount or 0) ~= 0 then
			table.insert(TWEEN_LOG, { obj = obj, props = props, loop = true })
			return
		end
		for k, v in pairs(props) do obj[k] = v end
		self.Completed:Fire(Enum.PlaybackState.Completed)
	end
	function tw:Cancel() end
	function tw:Pause() end
	function tw:Destroy() end
	return tw
end
function TweenService:GetValue(a) return a end

local RunService = { Heartbeat = newSignal(), RenderStepped = newSignal(), Stepped = newSignal(), PreRender = newSignal() }
function RunService:IsStudio() return false end
function RunService:IsClient() return true end
function RunService:IsServer() return false end
function RunService:BindToRenderStep() end
function RunService:UnbindFromRenderStep() end

local MarketplaceService = {
	PromptProductPurchaseFinished = newSignal(), PromptGamePassPurchaseFinished = newSignal(), PromptPurchaseFinished = newSignal(),
	ProcessReceipt = nil,
}
PROMPTS = {}
function MarketplaceService:PromptProductPurchase(plr, id) table.insert(PROMPTS, "product:" .. tostring(id)) end
function MarketplaceService:PromptGamePassPurchase(plr, id) table.insert(PROMPTS, "pass:" .. tostring(id)) end
function MarketplaceService:UserOwnsGamePassAsync() return false end

local LocalPlayer = Instance.new("Folder")
LocalPlayer.Name = "Player1"
rawget(LocalPlayer, "_props").UserId = 1
rawget(LocalPlayer, "_props").DisplayName = "Player1"
local PlayerGui = Instance.new("Folder")
PlayerGui.Name = "PlayerGui"
PlayerGui.Parent = LocalPlayer
local Players = { LocalPlayer = LocalPlayer, PlayerAdded = newSignal(), PlayerRemoving = newSignal() }
function Players:GetPlayers() return { LocalPlayer } end

local UserInputService = { MouseEnabled = true, TouchEnabled = false, KeyboardEnabled = true, GamepadEnabled = false,
	InputBegan = newSignal(), InputEnded = newSignal(), InputChanged = newSignal(), LastInputTypeChanged = newSignal() }
function UserInputService:GetMouseLocation() return Vector2.new(0, 0) end
function UserInputService:GetLastInputType() return Enum.UserInputType.MouseMovement end

local TextService = {}
-- width estimate tuned to the renderer font (Montserrat ExtraBold ~ FredokaOne widths)
local CW = { [" "] = 0.28, ["."] = 0.3, [","] = 0.3, ["!"] = 0.32, ["/"] = 0.42, ["%"] = 0.85, ["$"] = 0.66, ["+"] = 0.62, ["&"] = 0.75, [":"] = 0.3,
	i = 0.3, l = 0.3, I = 0.33, j = 0.3, t = 0.42, f = 0.4, r = 0.43, m = 0.95, w = 0.85, M = 0.9, W = 1.05 }
function TextService:GetTextSize(text, size)
	local w = 0
	for ch in string.gmatch(tostring(text), ".") do
		local c = CW[ch]
		if not c then
			if ch:match("%u") then c = 0.72 elseif ch:match("%d") then c = 0.64 else c = 0.6 end
		end
		w += c
	end
	return Vector2.new(w * size, size)
end

local GuiService = { MenuOpened = newSignal(), MenuClosed = newSignal(), TopbarInset = Rect.new(0, 0, 0, 0) }
function GuiService:GetGuiInset() return Vector2.new(0, 58), Vector2.new(0, 0) end

-- module tree: ReplicatedStorage/Shared/<mod>, Client/<mod>, Client/UI/<mod>
local ReplicatedStorage = Instance.new("Folder")
ReplicatedStorage.Name = "ReplicatedStorage"
local Shared = Instance.new("Folder")
Shared.Name = "Shared"
Shared.Parent = ReplicatedStorage
CLIENT = Instance.new("Folder")
CLIENT.Name = "Client"
CLIENT_UI = Instance.new("Folder")
CLIENT_UI.Name = "UI"
CLIENT_UI.Parent = CLIENT

local SoundService = {}
local Lighting = {}
local Debris = { AddItem = function() end }
local ContentProvider = { PreloadAsync = function() end }
local HttpService = { JSONEncode = function() return "{}" end, GenerateGUID = function() return "guid" end }

local SERVICES = {
	TweenService = TweenService, RunService = RunService, MarketplaceService = MarketplaceService, Players = Players,
	UserInputService = UserInputService, TextService = TextService, GuiService = GuiService, ReplicatedStorage = ReplicatedStorage,
	SoundService = SoundService, Lighting = Lighting, Debris = Debris, ContentProvider = ContentProvider, HttpService = HttpService,
	CollectionService = { AddTag = function() end, HasTag = function() return false end, GetTagged = function() return {} end },
	StarterGui = { SetCore = function() end, SetCoreGuiEnabled = function() end },
}
game = {}
function game:GetService(name)
	local s = SERVICES[name]
	assert(s, "mock: unknown service " .. tostring(name))
	return s
end
CAMERA = { ViewportSize = Vector2.new(1280, 720), FieldOfView = 70, CFrame = CFrame.new() }
workspace = { CurrentCamera = CAMERA, GetPropertyChangedSignal = function() return newSignal() end }
Workspace = workspace

-- task: spawn runs now; defer queued (flushed by the scene); delay ignored; wait returns immediately
DEFERRED = {}
task = {
	spawn = function(f, ...) if type(f) == "function" then f(...) end end,
	defer = function(f, ...) local a = { ... } table.insert(DEFERRED, function() f(table.unpack(a)) end) end,
	delay = function() end,
	wait = function() return 0 end,
	cancel = function() end,
}
wait = function() return 0 end
delay = function() end
spawn = function(f) f() end
tick = os.clock

-------------------------------------------------------------------- module loader
-- MODSRC[path] = source; module instances carry _path. require(moduleInstance) compiles once with `script`.
MODSRC = MODSRC or {}
local loaded = {}
function makeModule(parent, name, path)
	local m = Instance.new("ModuleScript")
	m.Name = name
	rawset(m, "_path", path)
	m.Parent = parent
	return m
end
local realRequire = require
require = function(m)
	if type(m) == "table" and rawget(m, "_stub") ~= nil then return rawget(m, "_stub") end
	assert(type(m) == "table" and rawget(m, "_path"), "mock require: not a module instance: " .. tostring(m))
	local path = rawget(m, "_path")
	if loaded[path] ~= nil then return loaded[path] end
	local src = MODSRC[path]
	assert(src, "mock require: no source for " .. path)
	local fn, err = loadstring("return function(script)\n" .. src .. "\nend", "=" .. path)
	assert(fn, err)
	-- a custom env disables Luau's builtin fastcalls so the mocked typeof() is used
	local G = getfenv(1)
	setfenv(fn, setmetatable({}, { __index = G, __newindex = G }))
	local res = fn()(m)
	loaded[path] = res
	return res
end
function stubModule(parent, name, value)
	local m = Instance.new("ModuleScript")
	m.Name = name
	rawset(m, "_stub", value)
	m.Parent = parent
	return m
end
SHARED_FOLDER = Shared
NEW_SIGNAL = newSignal

-------------------------------------------------------------------- dump
local function esc(s) return (string.gsub(tostring(s), '[%c"\\]', function(c)
	if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" elseif c == "\n" then return "\\n" end
	return string.format("\\u%04x", string.byte(c))
end)) end
local function ser(v)
	local tv = type(v)
	if tv == "number" then
		if v ~= v then return "0" end
		if v == math.huge then return "1e300" end
		if v == -math.huge then return "-1e300" end
		return string.format("%.6g", v)
	end
	if tv == "boolean" then return tostring(v) end
	if tv == "string" then return '"' .. esc(v) .. '"' end
	if tv == "table" then
		local t = rawget(v, "__t")
		if t == "UDim2" then return string.format('{"t":"UDim2","v":[%s,%s,%s,%s]}', ser(v.xs), ser(v.xo), ser(v.ys), ser(v.yo)) end
		if t == "UDim" then return string.format('{"t":"UDim","v":[%s,%s]}', ser(v.Scale), ser(v.Offset)) end
		if t == "Vector2" then return string.format('{"t":"V2","v":[%s,%s]}', ser(v.X), ser(v.Y)) end
		if t == "Vector3" then return string.format('{"t":"V3","v":[%s,%s,%s]}', ser(v.X), ser(v.Y), ser(v.Z)) end
		if t == "CFrame" then
			local n = {}
			for _, c in ipairs({ v.p, v.x, v.y, v.z }) do table.insert(n, ser(c.X) .. "," .. ser(c.Y) .. "," .. ser(c.Z)) end
			return '{"t":"CF","v":[' .. table.concat(n, ",") .. "]}"
		end
		if t == "Color3" then return string.format('{"t":"C3","v":[%s,%s,%s]}', ser(v.R), ser(v.G), ser(v.B)) end
		if t == "EnumItem" then return '"' .. v.Name .. '"' end
		if t == "ColorSequence" then
			local parts = {}
			for _, k in ipairs(v.Keypoints) do table.insert(parts, string.format("[%s,%s,%s,%s]", ser(k.Time), ser(k.Value.R), ser(k.Value.G), ser(k.Value.B))) end
			return '{"t":"CS","v":[' .. table.concat(parts, ",") .. "]}"
		end
		if t == "NumberSequence" then
			local parts = {}
			for _, k in ipairs(v.Keypoints) do table.insert(parts, string.format("[%s,%s]", ser(k.Time), ser(k.Value))) end
			return '{"t":"NS","v":[' .. table.concat(parts, ",") .. "]}"
		end
		if t == "Instance" then return string.format('{"t":"I","v":%d}', rawget(v, "_id")) end
		return "null"
	end
	return "null"
end
function gui_dump(root, extra)
	print("#BEGIN")
	local function rec(o, pid)
		local parts = {}
		for k, v in pairs(rawget(o, "_props")) do
			if type(v) ~= "function" then
				local s = ser(v)
				if s ~= "null" then table.insert(parts, '"' .. k .. '":' .. s) end
			end
		end
		print(string.format('{"id":%d,"pid":%d,"cls":"%s","p":{%s}}', rawget(o, "_id"), pid, rawget(o, "ClassName"), table.concat(parts, ",")))
		for _, ch in ipairs(rawget(o, "_children")) do rec(ch, rawget(o, "_id")) end
	end
	rec(root, 0)
	if extra then print("#EXTRA " .. extra) end
	print("#END")
end
