local UI = CLIENT_UI
local S3, Kit, PanelRobux = require(UI:FindFirstChild("Shop3D")), require(UI:FindFirstChild("PanelKit")), require(UI:FindFirstChild("PanelRobux"))
local PanelAnimals = require(UI:FindFirstChild("PanelAnimals"))
local Config, Fx = require(SHARED_FOLDER:FindFirstChild("Config")), require(CLIENT:FindFirstChild("FxTier"))
local RS = game:GetService("RunService").RenderStepped
local P, F = 0, 0
local function check(c, w) if c then P += 1 else F += 1 print("FAIL: " .. w) end end
local function fire(n) for _ = 1, n or 1 do RS:Fire(1 / 60) end end
local function parts(m) local t = {} for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then table.insert(t, d) end end return t end
local warns = {}
warn = function(...) table.insert(warns, table.concat({ ... }, " ")) end

-- 1. every item has its own model inside the budget
local sold = {}
for _, p in ipairs(Config.Products) do table.insert(sold, p) end
for _, p in ipairs(Config.Gamepasses) do table.insert(sold, p) end
for _, p in ipairs(sold) do
	local k = S3.KeyFor(p)
	check(k ~= "Gift", p.key .. " has its own model")
	check(p.egg ~= nil or k == p.key, p.key .. " model is " .. k)
end
for k in pairs(S3.Builders) do
	local m = S3.Build(k)
	local vis, studs = 0, 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			if d.Transparency < 0.99 then vis += 1 end
			if d.TopSurface == Enum.SurfaceType.Studs or d.Name == "Stud" then studs += 1 end
			check(d.Anchored and not d.CanCollide, k .. " parts are inert")
		else
			check(d.ClassName == "Model" or d.ClassName == "Folder", k .. " contains only parts: " .. d.ClassName)
		end
	end
	check(vis >= 7 and vis <= S3.Budget(k) and studs >= 1, ("%s: %d parts, %d studded"):format(k, vis, studs))
end
check(S3.KeyFor({ key = "VIP" }) == "Gift" and S3.KeyFor({ key = "Money5", section = "Money" }) == "Money4" and S3.KeyFor({ key = "Mega3", egg = "Scaled" }) == "Scaled", "unknown items still get a model")

-- 2. stage: a scroll window 0..400, one view inside and one far below
local screen = Instance.new("ScreenGui") screen.Enabled = true
local win = Instance.new("Frame") win.Parent = screen
local scroll = Instance.new("ScrollingFrame") scroll.Parent = win
rawset(scroll, "_abs", { AbsolutePosition = Vector2.new(0, 0), AbsoluteSize = Vector2.new(600, 400) })
local base = #RS._fns
local function mount(key, y, o)
	o = o or {}
	o.Parent, o.Key, o.Scroll = scroll, key, scroll
	local h = S3.Mount(o)
	rawset(h.view, "_abs", { AbsolutePosition = Vector2.new(0, y), AbsoluteSize = Vector2.new(170, 120) })
	return h
end
local function place(h, y) rawget(h.view, "_abs").AbsolutePosition = Vector2.new(0, y) end
local hover = Instance.new("Frame") hover.Parent = scroll
local a, b = mount("Money1", 10, { Hover = hover }), mount("Range1", 900)
check(#RS._fns == base + 1, "one shared connection")
fire(3)
check(a.ready and not b.ready, "only what is near the window is built")
local cf = a.cam.CFrame fire(4) check(a.cam.CFrame ~= cf, "visible item moves")
place(b, 500) fire(2) check(b.ready, "built just before it scrolls in")
cf = b.cam.CFrame fire(20) check(b.cam.CFrame == cf, "off screen: no motion")
place(b, 390) fire(4) check(b.cam.CFrame ~= cf, "on screen again: moves")
win.Visible = false fire(16) cf = a.cam.CFrame fire(20) check(a.cam.CFrame == cf, "hidden window: no motion")
win.Visible = true fire(16)
Fx.Set("OFF") fire(2) cf = a.cam.CFrame hover.MouseEnter:Fire() fire(20) check(a.cam.CFrame == cf, "effects OFF: still")
hover.MouseLeave:Fire() a.goal, a.spin, a.hopT = 0, 0, 9
Fx.Set("LITE") fire(2) cf = a.cam.CFrame fire(20) check(a.cam.CFrame == cf, "effects LITE: small items still")
hover.MouseEnter:Fire() fire(10) check(a.spin > 0.5, "touch spins it") hover.MouseLeave:Fire() fire(200) check(a.spin == 0 and a.goal == 0, "spin ends on a full turn")
Fx.Set("FULL")
hover.MouseEnter:Fire() local top = 0 for _ = 1, 600 do fire() top = math.max(top, a.spin) end
check(top > 12, "keeps turning while hovered: " .. top) hover.MouseLeave:Fire() fire(400) check(a.goal == 0, "and stops afterwards")
-- every model stays inside its picture through a whole spin
local T = math.tan(math.rad(13))
for k in pairs(S3.Builders) do
	local hv = Instance.new("Frame") hv.Parent = scroll
	local h = mount(k, 10, { Hover = hv })
	local worst, fill = 0, 0
	for i = 1, 160 do
		if i == 40 then h.Kick() end
		fire()
		if h.ready and i % 4 == 0 then
			local c, hi = h.cam.CFrame, 0
			for _, p in ipairs(parts(h.view)) do
				for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
					local v = p.CFrame * Vector3.new(sx * p.Size.X / 2, sy * p.Size.Y / 2, sz * p.Size.Z / 2) - c.p
					local z = -v:Dot(c.z)
					hi = math.max(hi, math.abs(v:Dot(c.x)) / (z * T * 170 / 120), math.abs(v:Dot(c.y)) / (z * T))
				end end end
			end
			worst, fill = math.max(worst, hi), if i < 40 then math.max(fill, hi) else fill
		end
	end
	check(worst < 1.12, ("%s leaves its picture: %.2f"):format(k, worst))
	check(fill > 0.8, ("%s is too small: %.2f"):format(k, fill))
	h.view:Destroy()
end
-- eggs: eyes blink, cracks pulse, stars circle
local e = mount("Scaled", 10) fire(3)
local eye, shut, cracks, orb = nil, false, {}, nil
for _, p in ipairs(parts(e.view)) do if p.Name == "Eye" then eye = p elseif p.Name == "Orbit" then orb = p end end
local crack for _, p in ipairs(parts(e.view)) do if p.Name == "Crack" then crack = p end end
local c0, o0, changed = crack.Color, orb.CFrame, false
for _ = 1, 400 do fire() if eye.Transparency > 0.5 then shut = true end if crack.Color ~= c0 then changed = true end end
check(shut and changed and orb.CFrame ~= o0, "Monster Egg is alive")
-- a broken builder keeps the 2D art, the others go on
S3.Clear()
local keep = S3.Builders.Money2
S3.Builders.Money2 = function(m) Instance.new("Part").Parent = m error("boom") end
local arts = 0
local function art() arts += 1 local f = Instance.new("Frame") f.Name = "Art2D" f.Parent = scroll return f end
local x, y2 = mount("Money2", 10, { Fallback = art }), mount("Lucky1", 10, { Fallback = art })
fire(6)
check(not x.ready and arts >= 1 and scroll:FindFirstChild("Art2D") ~= nil, "error: 2D art stays")
check(y2.ready and y2.art == nil and a.ready, "other items unaffected")
check(#warns == 1 and string.find(warns[1], "boom") ~= nil, "warned once")
S3.Builders.Money2 = keep S3.Clear() table.clear(warns)
screen:Destroy() fire(1)
check(#RS._fns == base and S3._Stats().items == 0, "everything closed: loop gone")

-- 3. the real shop panel
for i, p in ipairs(Config.Products) do p.id = 1000 + i end
for i, p in ipairs(Config.Gamepasses) do p.id = 2000 + i end
local sp = function(s) return 5 * Config.SpeciesPerBiome + s end
local snap = { paidRandom = true, diceSet = { 2, 2, 1 }, range = 1e5, unlocked = 6, cash = 1e9, income = 1, productAmounts = {}, diceUp = { [2] = 3 }, passes = {}, luckyCharges = 2, eggs = { Scaled = 2, Rainbow = 1 },
	eggSlots = { "Scaled", false, false }, codes = {}, cap = 5, pen = { { id = 1, s = sp(2), z = 3, m = 1 }, false }, bag = {} }
SNAP = snap
local api = setmetatable({}, { __index = function() return function() end end })
local function open(build, w, h)
	local sc = Instance.new("ScreenGui") sc.Enabled = true
	local c = { name = "Shop", w = w, h = h, cw = w - 24, ch = h - 80, live = {}, firstBuild = true, alive = true }
	c.win = Kit.Window(sc, { title = "Shop", header = "purple", w = w, h = h, onClose = function() end })
	local sl = build(c.win.Content, snap, c, api)
	rawset(sl, "_abs", { AbsolutePosition = Vector2.new(0, 0), AbsoluteSize = Vector2.new(w, h) })
	return sc, sl
end
local worstMs, art2d = 0, 0
local sc, sl = open(PanelRobux.Shop, 740, 540)
for _ = 1, 40 do local t = os.clock() fire() worstMs = math.max(worstMs, (os.clock() - t) * 1000) end
local seen, n = {}, 0
for _, d in ipairs(sc:GetDescendants()) do
	local k = d:IsA("ViewportFrame") and d:GetAttribute("Item")
	if k then seen[k] = true n += 1 check(#parts(d) > 0 and d.CurrentCamera ~= nil, k .. " drawn in the shop") end
	if d.Name == "Icon" and d.ClassName == "Frame" and #d:GetChildren() > 3 then art2d += 1 end
end
for _, p in ipairs(sold) do check(seen[S3.KeyFor(p)], p.key .. " is 3D in the shop") end
check(n == #sold - 3 + 1 + 6, "viewports " .. n) -- 3 egg buttons share pictures; + banner + 6 section badges
check(art2d == 0, "no flat icon left: " .. art2d)
-- buying is unchanged
for _, d in ipairs(sc:GetDescendants()) do if d.Name == "Btn" then d.Activated:Fire() end end
table.sort(PROMPTS)
local want = {}
for _, p in ipairs(Config.Products) do table.insert(want, "product:" .. p.id) end
for _, p in ipairs(Config.Gamepasses) do table.insert(want, "pass:" .. p.id) end
table.sort(want)
check(table.concat(PROMPTS, ",") == table.concat(want, ","), "every price button prompts its own product")
sc:Destroy() fire()

local function live() local c = 0 for _, o in ipairs(GUI_ALL) do if not rawget(o, "_destroyed") then c += 1 end end return c end
local function cycles(count) for i = 1, count do local s = open(if i % 5 == 0 then PanelAnimals.Animals else PanelRobux.Shop, 740, 540) if i % 3 ~= 0 then fire(6) end s:Destroy() fire(2) end end
cycles(5)
fire(60) -- (the shared spring driver of Theme lets go of RenderStepped when nothing moves any more)
local before, conns = live(), #RS._fns
cycles(50)
fire(60)
check(live() == before, ("50 open/close: %d instances before, %d after"):format(before, live()))
check(#RS._fns == conns and conns == base, ("connections %d -> %d"):format(conns, #RS._fns))
check(S3._Stats().items == 0 and not S3._Stats().running, "nothing runs while closed")
local ani = open(PanelAnimals.Animals, 330, 500) fire(8)
local minis = 0 for _, d in ipairs(ani:GetDescendants()) do if d:IsA("ViewportFrame") and d:GetAttribute("Item") then minis += 1 end end
check(minis == 3, "egg rows are 3D: " .. minis) check(not S3._Stats().running, "still pictures: loop off once built")
ani:Destroy()
for _, w in ipairs(warns) do print("WARN " .. w) end
check(#warns == 0, "no warnings")
print(("shop 3D test: %d passed, %d failed (slowest build frame here %.1f ms)"):format(P, F, worstMs))
if F > 0 then error("failed") end
