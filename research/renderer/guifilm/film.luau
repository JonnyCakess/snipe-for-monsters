-- film driver: real TweenService on the harness clock, tree changes printed per frame
QUIET = false
local V = Vector2.new
CAMERA.ViewportSize = V(VW or 1280, VH or 720)
do local CF = getmetatable(CFrame.new()) CF.ToObjectSpace = function(a, b) return a:Inverse() * b end CF.ToWorldSpace = function(a, b) return a * b end end
TWEENS = {}
local function outBounce(x) local n, d = 7.5625, 2.75
	if x < 1 / d then return n * x * x elseif x < 2 / d then x -= 1.5 / d return n * x * x + 0.75 elseif x < 2.5 / d then x -= 2.25 / d return n * x * x + 0.9375 end x -= 2.625 / d return n * x * x + 0.984375 end
local IN = {
	Linear = function(x) return x end, Quad = function(x) return x * x end, Cubic = function(x) return x ^ 3 end, Quart = function(x) return x ^ 4 end, Quint = function(x) return x ^ 5 end,
	Sine = function(x) return 1 - math.cos(x * math.pi / 2) end, Exponential = function(x) return if x <= 0 then 0 else 2 ^ (10 * x - 10) end, Circular = function(x) return 1 - math.sqrt(1 - x * x) end,
	Back = function(x) local s = 1.70158 return x * x * ((s + 1) * x - s) end,
	Elastic = function(x) if x <= 0 or x >= 1 then return x end local p = 0.3 return -(2 ^ (10 * (x - 1))) * math.sin((x - 1 - p / 4) * 2 * math.pi / p) end,
	Bounce = function(x) return 1 - outBounce(1 - x) end,
}
local function ease(style, dir, x)
	local f = IN[if style then style.Name else "Quad"] or error("ease " .. tostring(style))
	local d = if dir then dir.Name else "Out"
	if d == "In" then return f(x) elseif d == "Out" then return 1 - f(1 - x) end
	return if x < 0.5 then f(2 * x) / 2 else 1 - f(2 - 2 * x) / 2
end
local function lerp(a, b, k)
	if type(a) == "number" then return a + (b - a) * k end
	if type(a) == "boolean" then return if k >= 1 then b else a end
	if type(a) == "table" and a.__t == "UDim" then return UDim.new(a.Scale + (b.Scale - a.Scale) * k, a.Offset + (b.Offset - a.Offset) * k) end
	return a:Lerp(b, k)
end
local TS = game:GetService("TweenService")
function TS:GetValue(x, s, d) return ease(s, d, x) end
local live = {}
function TS:Create(obj, info, props)
	local tw = { Completed = NEW_SIGNAL(), PlaybackState = Enum.PlaybackState.Begin, Instance = obj }
	for k, v in pairs(props) do assert(obj[k] ~= nil, "tween: no property " .. k .. " on " .. obj.ClassName) assert(typeof(obj[k]) == typeof(v), "tween type " .. k) end
	function tw:Play()
		for i = #live, 1, -1 do -- the newest tween of a property wins
			local o = live[i]
			if o.obj == obj then for k in pairs(props) do o.to[k] = nil end if next(o.to) == nil then table.remove(live, i) o.tw.PlaybackState = Enum.PlaybackState.Cancelled o.tw.Completed:Fire(Enum.PlaybackState.Cancelled) end end
		end
		local from = {} for k in pairs(props) do from[k] = obj[k] end
		table.insert(live, { tw = self, obj = obj, from = from, to = table.clone(props), info = info, t0 = NOW + (info.DelayTime or 0), n = 0 })
		self.PlaybackState = Enum.PlaybackState.Playing
	end
	function tw:Cancel() for i, o in ipairs(live) do if o.tw == self then table.remove(live, i) self.PlaybackState = Enum.PlaybackState.Cancelled self.Completed:Fire(Enum.PlaybackState.Cancelled) return end end end
	function tw:Pause() self:Cancel() end
	function tw:Destroy() self:Cancel() end
	return tw
end
function STEP_TWEENS()
	for _, o in ipairs(table.clone(live)) do
		if table.find(live, o) and NOW >= o.t0 then
			local x = math.clamp((NOW - o.t0) / math.max(1e-4, o.info.Time), 0, 1)
			local k = if x >= 1 then 1 else ease(o.info.EasingStyle, o.info.EasingDirection, x)
			for p, v in pairs(o.to) do o.obj[p] = if x >= 1 then v else lerp(o.from[p], v, k) end
			if x >= 1 then
				local rep = o.info.RepeatCount or 0
				if o.info.Reverses and not o.back then o.back = true o.from, o.to = o.to, o.from o.t0 = NOW
				elseif rep ~= 0 and (rep < 0 or o.n < rep) then o.n += 1 o.t0 = NOW if o.back then o.back = false o.from, o.to = o.to, o.from end
				else local i = table.find(live, o) if i then table.remove(live, i) end o.tw.PlaybackState = Enum.PlaybackState.Completed o.tw.Completed:Fire(Enum.PlaybackState.Completed) end
			end
		end
	end
end
function LIVE_TWEENS() return #live, live end

-- layout with scrolling canvases (for AbsoluteSize / AbsolutePosition)
local function comp(o, cn) for _, c in ipairs(rawget(o, "_children")) do if rawget(c, "ClassName") == cn then return c end end return nil end
local lay
local function sizeOf(o, w, h, S) local s = rawget(o, "_props").Size local sc = comp(o, "UIScale") local k = if sc then sc.Scale else 1 return (s.xs * w + s.xo * S) * k, (s.ys * h + s.yo * S) * k, S * k end
function lay(o, x, y, w, h, S)
	local ab = { AbsolutePosition = V(x, y), AbsoluteSize = V(w, h), AbsoluteCanvasSize = V(w, h), AbsoluteWindowSize = V(w, h) }
	rawset(o, "_abs", ab)
	if o.ClassName == "ViewportFrame" then return end
	local pad = comp(o, "UIPadding")
	local pt, pb = 0, 0
	if pad then
		local l, t = pad.PaddingLeft.Offset * S, pad.PaddingTop.Offset * S
		pt, pb = t, (if comp(o, "UIListLayout") and comp(o, "UIListLayout").FillDirection.Name == "Horizontal" then pad.PaddingRight.Offset else pad.PaddingBottom.Offset) * S
		x, y, w, h = x + l, y + t, w - l - pad.PaddingRight.Offset * S, h - t - pad.PaddingBottom.Offset * S
	end
	local list = comp(o, "UIListLayout")
	local kids = {}
	for _, c in ipairs(rawget(o, "_children")) do if rawget(c, "_props").Size and c:IsA("GuiObject") then table.insert(kids, c) end end
	local scroll = o.ClassName == "ScrollingFrame"
	if list then
		table.sort(kids, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		local hor = list.FillDirection.Name == "Horizontal"
		local gap, tot, sz = list.Padding.Offset * S, -list.Padding.Offset * S, {}
		for i, c in ipairs(kids) do if c.Visible then local cw, ch, cs = sizeOf(c, w, h, S) sz[i] = { cw, ch, cs } tot += gap + (if hor then cw else ch) end end
		if scroll then
			local need = tot + pt + pb + (if hor then pad and pad.PaddingLeft.Offset * S or 0 else 0)
			ab.AbsoluteCanvasSize = if hor then V(math.max(need, ab.AbsoluteSize.X), ab.AbsoluteSize.Y) else V(ab.AbsoluteSize.X, math.max(need, ab.AbsoluteSize.Y))
		end
		local al = (if hor then list.HorizontalAlignment else list.VerticalAlignment).Name
		local at = if al == "Center" then ((if hor then w else h) - tot) / 2 elseif al == "Right" or al == "Bottom" then (if hor then w else h) - tot else 0
		if scroll then at = -(if hor then o.CanvasPosition.X else o.CanvasPosition.Y) end
		for i, c in ipairs(kids) do if sz[i] then
			local cx = if hor then x + at elseif list.HorizontalAlignment.Name == "Center" then x + (w - sz[i][1]) / 2 else x
			lay(c, cx, if hor then (if list.VerticalAlignment.Name == "Center" then y + (h - sz[i][2]) / 2 else y) else y + at, sz[i][1], sz[i][2], sz[i][3])
			at += gap + (if hor then sz[i][1] else sz[i][2]) end end
		return
	end
	for _, c in ipairs(kids) do
		local cw, ch, cs = sizeOf(c, w, h, S) local p, a = c.Position, c.AnchorPoint
		lay(c, x + p.xs * w + p.xo * S - a.X * cw, y + p.ys * h + p.yo * S - a.Y * ch, cw, ch, cs)
	end
end
function LAYOUT()
	local v = CAMERA.ViewportSize
	for _, g in ipairs(ME.PlayerGui:GetChildren()) do if g.ClassName == "ScreenGui" then if g.Enabled == nil then g.Enabled = true end
		local old = rawget(g, "_abs")
		rawset(g, "_abs", { AbsolutePosition = V(0, 0), AbsoluteSize = v })
		if not old or old.AbsoluteSize.X ~= v.X then local sig = rawget(g, "_signals")["Changed:AbsoluteSize"] if sig then sig:Fire() end end
		for _, c in ipairs(g:GetChildren()) do if c:IsA("GuiObject") then local w, h, s = sizeOf(c, v.X, v.Y, 1) local p, a = c.Position, c.AnchorPoint lay(c, p.xs * v.X + p.xo - a.X * w, p.ys * v.Y + p.yo - a.Y * h, w, h, s) end end
	end end
end

-- change log
local DIRTY, MOVED, KNOWN = {}, {}, {}
local probe = getmetatable(Instance.new("Folder"))
local ni = probe.__newindex
NEW_COUNT, SET_COUNT = 0, 0
probe.__newindex = function(t, k, v)
	ni(t, k, v)
	SET_COUNT += 1
	if k == "Parent" then if not MOVED[t] then MOVED[t] = true table.insert(MOVED, t) end
	else local d = DIRTY[t] if not d then d = {} DIRTY[t] = d end d[k] = true end
end
do local new = Instance.new Instance.new = function(...) NEW_COUNT += 1 return new(...) end end
local function esc(s) return (string.gsub(tostring(s), '[%c"\\]', function(c) if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" end return string.format("\\u%04x", string.byte(c)) end)) end
local function num(v) if v ~= v then return "0" elseif v == math.huge then return "1e30" elseif v == -math.huge then return "-1e30" end return string.format("%.7g", v) end
local function ser(v)
	local tv = type(v)
	if tv == "number" then return num(v) elseif tv == "boolean" then return tostring(v) elseif tv == "string" then return '"' .. esc(v) .. '"' elseif tv ~= "table" then return nil end
	local t, p = rawget(v, "__t"), {}
	if t == "UDim2" then return string.format('{"t":"UDim2","v":[%s,%s,%s,%s]}', num(v.xs), num(v.xo), num(v.ys), num(v.yo))
	elseif t == "UDim" then return string.format('{"t":"UDim","v":[%s,%s]}', num(v.Scale), num(v.Offset))
	elseif t == "Vector2" then return string.format('{"t":"V2","v":[%s,%s]}', num(v.X), num(v.Y))
	elseif t == "Vector3" then return string.format('{"t":"V3","v":[%s,%s,%s]}', num(v.X), num(v.Y), num(v.Z))
	elseif t == "CFrame" then for _, c in ipairs({ v.p, v.x, v.y, v.z }) do table.insert(p, num(c.X) .. "," .. num(c.Y) .. "," .. num(c.Z)) end return '{"t":"CF","v":[' .. table.concat(p, ",") .. "]}"
	elseif t == "Color3" then return string.format('{"t":"C3","v":[%s,%s,%s]}', num(v.R), num(v.G), num(v.B))
	elseif t == "EnumItem" then return '"' .. v.Name .. '"'
	elseif t == "ColorSequence" then for _, k in ipairs(v.Keypoints) do table.insert(p, string.format("[%s,%s,%s,%s]", num(k.Time), num(k.Value.R), num(k.Value.G), num(k.Value.B))) end return '{"t":"CS","v":[' .. table.concat(p, ",") .. "]}"
	elseif t == "NumberSequence" then for _, k in ipairs(v.Keypoints) do table.insert(p, string.format("[%s,%s]", num(k.Time), num(k.Value))) end return '{"t":"NS","v":[' .. table.concat(p, ",") .. "]}" end
	return nil
end
local function props(o, only) local l = {} for k, v in pairs(rawget(o, "_props")) do if not only or only[k] then local s = ser(v) if s then table.insert(l, '"' .. k .. '":' .. s) end end end return "{" .. table.concat(l, ",") .. "}" end
local function id(o) return rawget(o, "_id") end
local function full(o, pid)
	KNOWN[o] = true
	print("N\t" .. id(o) .. "\t" .. pid .. "\t" .. o.ClassName .. "\t" .. props(o))
	for _, c in ipairs(rawget(o, "_children")) do full(c, id(o)) end
end
local function forget(o) KNOWN[o] = nil for _, c in ipairs(rawget(o, "_children")) do forget(c) end end
function DUMP(tag)
	if not KNOWN[ME.PlayerGui] then full(ME.PlayerGui, 0) end
	for _, o in ipairs(MOVED) do
		local p = rawget(o, "_parent")
		if p and KNOWN[p] then
			if KNOWN[o] then print("D\t" .. id(o)) forget(o) end
			full(o, id(p))
		elseif KNOWN[o] then print("D\t" .. id(o)) forget(o) end
	end
	for o, d in pairs(DIRTY) do if KNOWN[o] then print("C\t" .. id(o) .. "\t" .. props(o, d)) end end
	table.clear(MOVED) table.clear(DIRTY)
	print("F\t" .. (tag or "") .. "\t" .. string.format("%.4f\t%.1f\t%.1f\t%d", NOW, CUR.X, CUR.Y, CURDOWN and 1 or 0))
end

-- input
CUR, CURDOWN = V(640, 420), false
local curFrom, curTo, curT, curD = CUR, CUR, 0, 1
local over = nil
function ABS(o) local a = rawget(o, "_abs") return a.AbsolutePosition + a.AbsoluteSize * 0.5 end
function FIND(...) local o = ME.PlayerGui for _, n in ipairs({ ... }) do o = o and o:FindFirstChild(n, true) end return o end
function MOVE(p, d) curFrom, curTo, curT, curD = CUR, p, 0, d or 0.35 end
function HOVER(o) if over == o then return end if over then over.MouseLeave:Fire() end over = o if o then o.MouseEnter:Fire() end end
local M1 = { UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown, Position = Vector3.new() }
function DOWN(o) CURDOWN = true M1.Position = Vector3.new(CUR.X, CUR.Y, 0) o.InputBegan:Fire(M1) o.MouseButton1Down:Fire() UIS.InputBegan:Fire(M1, true) end
function UP(o) CURDOWN = false UIS.InputEnded:Fire(M1, true) o.InputEnded:Fire(M1) o.MouseButton1Up:Fire() o.Activated:Fire(M1, 1) end
STEP_DT = 1 / 60
FILMING, EVERY = false, 2
local n = 0
function TICK(tag)
	STEP_TWEENS()
	if curT < curD then curT = math.min(curD, curT + STEP_DT) local k = curT / curD k = k * k * (3 - 2 * k) CUR = curFrom:Lerp(curTo, k) end
	FRAME(STEP_DT)
	if EACH then EACH() end
	n += 1
	if FILMING and n % EVERY == 0 then DUMP(tag) end
end
function WAIT(s) for _ = 1, math.max(1, math.floor(s / STEP_DT + 0.5)) do TICK() end end
function CLICK(o, d, hold) -- move there, hover, press, let go
	LAYOUT()
	assert(o, "nothing to click")
	MOVE(ABS(o), d or 0.35) WAIT((d or 0.35) - 0.05) HOVER(o) WAIT(0.13) DOWN(o) WAIT(hold or 0.09) UP(o)
end
print("#READY")
